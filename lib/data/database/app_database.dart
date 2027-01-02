import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

// Menghubungkan ke file hasil generate
part 'app_database.g.dart';

class Barang extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nama => text().withLength(min: 1, max: 255)();
  TextColumn get kategori => text()();
  IntColumn get harga => integer()();
  IntColumn get hargaModal => integer().nullable()();
  TextColumn get gambarPath => text().nullable()();
  IntColumn get stok => integer().withDefault(const Constant(0))();
  IntColumn get stokMinimal => integer().withDefault(const Constant(5))();
  BoolColumn get kelolaStok => boolean().withDefault(const Constant(true))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get syncId => text().nullable()();
}

class Transaksi extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get totalHarga => integer()();
  DateTimeColumn get tanggalTransaksi =>
      dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  // Snapshot data struk. Nullable agar transaksi lama (sebelum schema v5) tetap bisa dibaca.
  IntColumn get subtotal => integer().nullable()();
  IntColumn get diskon => integer().nullable()();
  IntColumn get pajak => integer().nullable()();
  RealColumn get persentasePajak => real().nullable()();
  TextColumn get metodePembayaran => text().nullable()();
  IntColumn get nominalBayar => integer().nullable()();
  IntColumn get kembalian => integer().nullable()();
  TextColumn get namaKasir => text().nullable()();
  TextColumn get catatan => text().nullable()();

  // Status transaksi (schema v6): 'selesai' | 'dibatalkan'
  TextColumn get status => text().withDefault(const Constant('selesai'))();
  DateTimeColumn get dibatalkanPada => dateTime().nullable()();

  // Metadata sinkronisasi cloud (schema v7).
  TextColumn get syncId => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

class DetailTransaksi extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get idTransaksi => integer().references(Transaksi, #id)();

  // Sengaja tanpa FK ke Barang: riwayat & cetak ulang struk tetap utuh walau barang dihapus.
  IntColumn get idBarang => integer()();
  TextColumn get namaBarang => text().nullable()();
  IntColumn get kuantitas => integer()();
  IntColumn get hargaSatuan => integer()();
  IntColumn get hargaModal => integer().nullable()();
  IntColumn get subtotal => integer()();
}

class Kategori extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nama => text().withLength(min: 1, max: 100)();
  TextColumn get syncId => text().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

class DeletedBarang extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get barangId => integer()();
  TextColumn get syncId => text().nullable()();
  DateTimeColumn get deletedAt => dateTime().withDefault(currentDateAndTime)();
}

class DeletedKategori extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get kategoriId => integer()();
  TextColumn get syncId => text().nullable()();
  DateTimeColumn get deletedAt => dateTime().withDefault(currentDateAndTime)();
}

class PendingStockDeltas extends Table {
  TextColumn get barangSyncId => text()();
  IntColumn get delta => integer()();
  TextColumn get deltaId => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {barangSyncId};
}

/// Profil / identitas toko yang tersimpan di database lokal & tersinkron ke D1.
/// `ukuranKertas` sengaja tidak disimpan di sini agar tetap per perangkat.
class StoreProfiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get namaToko => text()();
  TextColumn get alamat => text().withDefault(const Constant(''))();
  TextColumn get telepon => text().withDefault(const Constant(''))();
  TextColumn get pesanFooter => text().withDefault(const Constant(''))();
  BoolColumn get tampilkanNamaKasir =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class InsufficientStockException implements Exception {
  final String namaBarang;
  final int stokTersedia;
  final int diminta;

  const InsufficientStockException({
    required this.namaBarang,
    required this.stokTersedia,
    required this.diminta,
  });

  String get message =>
      'Stok "$namaBarang" tidak mencukupi (tersisa $stokTersedia, diminta $diminta).';

  @override
  String toString() => message;
}

@DriftDatabase(tables: [
  Barang,
  Transaksi,
  DetailTransaksi,
  Kategori,
  DeletedBarang,
  DeletedKategori,
  PendingStockDeltas,
  StoreProfiles,
])
class AppDatabase extends _$AppDatabase {
  static const int currentSchemaVersion = 10;
  static const String databaseFileName = 'pos_offline.sqlite';
  static final Random _secureRandom = Random.secure();

  /// Menghasilkan UUID v4 RFC 4122 tanpa dependency eksternal.
  static String generateSyncId() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => currentSchemaVersion;

  static Future<File> resolveDatabaseFile({Directory? directory}) async {
    final dbFolder = directory ?? await getApplicationDocumentsDirectory();
    return File(p.join(dbFolder.path, databaseFileName));
  }

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.addColumn(barang, barang.stok);
          await m.addColumn(barang, barang.stokMinimal);
          await m.addColumn(barang, barang.kelolaStok);
        }
        if (from < 3) {
          await m.createTable(kategori);
        }
        if (from < 4) {
          await m.createTable(deletedBarang);
        }
        if (from < 5) {
          await m.addColumn(transaksi, transaksi.subtotal);
          await m.addColumn(transaksi, transaksi.pajak);
          await m.addColumn(transaksi, transaksi.persentasePajak);
          await m.addColumn(transaksi, transaksi.metodePembayaran);
          await m.addColumn(transaksi, transaksi.nominalBayar);
          await m.addColumn(transaksi, transaksi.kembalian);
          await m.addColumn(transaksi, transaksi.namaKasir);
          // Recreate tabel untuk menambah kolom namaBarang sekaligus melepas FK idBarang -> Barang.
          // newColumns wajib diisi: tanpa itu Drift menyalin nama_barang dari tabel lama
          // (SQLite mengembalikan string literal 'nama_barang', bukan NULL).
          // ignore: experimental_member_use
          await m.alterTable(TableMigration(
            detailTransaksi,
            newColumns: [
              detailTransaksi.namaBarang,
              detailTransaksi.hargaModal,
            ],
          ));
        }
        if (from < 6) {
          await m.addColumn(transaksi, transaksi.status);
          await m.addColumn(transaksi, transaksi.dibatalkanPada);
        }
        if (from < 7) {
          await m.addColumn(barang, barang.syncId);
          await m.addColumn(transaksi, transaksi.syncId);
          await m.addColumn(transaksi, transaksi.updatedAt);
          await m.addColumn(kategori, kategori.syncId);
          await m.addColumn(kategori, kategori.updatedAt);
          await m.addColumn(deletedBarang, deletedBarang.syncId);
        }
        if (from < 8) {
          await m.createTable(deletedKategori);
          await m.createTable(pendingStockDeltas);
        }
        if (from < 9) {
          await m.addColumn(barang, barang.hargaModal);
          await m.addColumn(transaksi, transaksi.diskon);
          await m.addColumn(transaksi, transaksi.catatan);
          // Untuk migrasi dari v4 ke bawah, alterTable di blok from < 5 sudah membuat kolom harga_modal.
          if (from >= 5) {
            await m.addColumn(detailTransaksi, detailTransaksi.hargaModal);
          }
        }
        if (from < 10) {
          await m.createTable(storeProfiles);
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        // Initial seed default categories if empty
        final listKategori = await select(kategori).get();
        if (listKategori.isEmpty) {
          final now = DateTime.now().toUtc();
          final defaultCategories = ['Umum', 'Sembako', 'Makanan', 'Minuman', 'Lainnya'];
          for (final cat in defaultCategories) {
            await into(kategori).insert(
              KategoriCompanion.insert(
                nama: cat,
                syncId: Value(generateSyncId()),
                updatedAt: Value(now),
              ),
            );
          }
        }
        await _ensureSyncMetadataInitialized();
      },
    );
  }

  /// Memastikan seluruh baris lama (dari v6 atau restore backup) memiliki
  /// `sync_id` & `updated_at` valid, serta membuat unique index `sync_id`.
  Future<void> _ensureSyncMetadataInitialized() async {
    final now = DateTime.now().toUtc();

    final barangTanpaSync = await (select(barang)
          ..where((b) => b.syncId.isNull() | b.syncId.equals('')))
        .get();
    for (final row in barangTanpaSync) {
      await (update(barang)..where((b) => b.id.equals(row.id))).write(
        BarangCompanion(syncId: Value(generateSyncId())),
      );
    }

    final kategoriTanpaMeta = await (select(kategori)
          ..where((k) =>
              k.syncId.isNull() | k.syncId.equals('') | k.updatedAt.isNull()))
        .get();
    for (final row in kategoriTanpaMeta) {
      await (update(kategori)..where((k) => k.id.equals(row.id))).write(
        KategoriCompanion(
          syncId: (row.syncId == null || row.syncId!.isEmpty)
              ? Value(generateSyncId())
              : const Value.absent(),
          updatedAt: row.updatedAt == null ? Value(now) : const Value.absent(),
        ),
      );
    }

    final trxTanpaMeta = await (select(transaksi)
          ..where((t) =>
              t.syncId.isNull() | t.syncId.equals('') | t.updatedAt.isNull()))
        .get();
    for (final row in trxTanpaMeta) {
      await (update(transaksi)..where((t) => t.id.equals(row.id))).write(
        TransaksiCompanion(
          syncId: (row.syncId == null || row.syncId!.isEmpty)
              ? Value(generateSyncId())
              : const Value.absent(),
          updatedAt: row.updatedAt == null
              ? Value(row.dibatalkanPada ?? row.tanggalTransaksi)
              : const Value.absent(),
        ),
      );
    }

    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_barang_sync_id ON barang (sync_id)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_kategori_sync_id ON kategori (sync_id)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_transaksi_sync_id ON transaksi (sync_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_transaksi_tanggal ON transaksi (tanggal_transaksi DESC)',
    );
  }

  // Listen Perubahan Kategori
  Stream<List<KategoriData>> watchAllKategori() {
    return select(kategori).watch();
  }

  Future<List<KategoriData>> getAllKategori() {
    return select(kategori).get();
  }

  Future<int> insertKategori(KategoriCompanion companion) {
    final now = DateTime.now().toUtc();
    final withMeta = companion.copyWith(
      syncId: (!companion.syncId.present ||
              (companion.syncId.value ?? '').isEmpty)
          ? Value(generateSyncId())
          : companion.syncId,
      updatedAt: !companion.updatedAt.present || companion.updatedAt.value == null
          ? Value(now)
          : companion.updatedAt,
    );
    return into(kategori).insert(withMeta);
  }

  Future<bool> updateKategori(KategoriData data) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      final existing = await (select(kategori)
            ..where((k) => k.id.equals(data.id)))
          .getSingleOrNull();
      final cleanNama = data.nama.trim();

      if (existing != null && existing.nama != cleanNama && cleanNama.isNotEmpty) {
        await (update(barang)..where((b) => b.kategori.equals(existing.nama)))
            .write(
          BarangCompanion(
            kategori: Value(cleanNama),
            isSynced: const Value(false),
            updatedAt: Value(now),
          ),
        );
      }

      final normalized = data.copyWith(
        nama: cleanNama.isEmpty ? data.nama : cleanNama,
        syncId: Value(
          (data.syncId == null || data.syncId!.isEmpty)
              ? generateSyncId()
              : data.syncId,
        ),
        updatedAt: Value(now),
      );
      return update(kategori).replace(normalized);
    });
  }

  Future<void> deleteKategori(int idKategori, String namaKategori) async {
    await transaction(() async {
      final existing = await (select(kategori)
            ..where((k) => k.id.equals(idKategori)))
          .getSingleOrNull();
      await (update(barang)..where((b) => b.kategori.equals(namaKategori)))
          .write(
        BarangCompanion(
          kategori: const Value('Umum'),
          isSynced: const Value(false),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      await (delete(kategori)..where((k) => k.id.equals(idKategori))).go();
      if (existing != null) {
        await into(deletedKategori).insert(
          DeletedKategoriCompanion.insert(
            kategoriId: idKategori,
            syncId: Value(existing.syncId),
          ),
        );
      }
    });
  }

  // Listen Perubahan Barang
  Stream<List<BarangData>> watchAllBarang() {
    return select(barang).watch();
  }

  Future<List<BarangData>> getAllBarang() {
    return select(barang).get();
  }

  // Menambah barang baru
  Future<int> insertBarang(BarangCompanion barangCompanion) {
    final now = DateTime.now().toUtc();
    final withMeta = barangCompanion.copyWith(
      syncId: (!barangCompanion.syncId.present ||
              (barangCompanion.syncId.value ?? '').isEmpty)
          ? Value(generateSyncId())
          : barangCompanion.syncId,
      updatedAt: !barangCompanion.updatedAt.present
          ? Value(now)
          : barangCompanion.updatedAt,
    );
    return into(barang).insert(withMeta);
  }

  // Menambah banyak barang sekaligus (Batch Insert secara atomis) sekaligus
  // mendaftarkan kategori baru yang belum ada di tabel kategori.
  Future<void> batchInsertBarang(List<BarangCompanion> items) async {
    if (items.isEmpty) return;
    await transaction(() async {
      final now = DateTime.now().toUtc();
      final existingKat = await select(kategori).get();
      final knownKat = <String>{
        for (final k in existingKat) k.nama.toLowerCase().trim(),
      };

      for (final item in items) {
        if (!item.kategori.present) continue;
        final catName = item.kategori.value.trim();
        if (catName.isEmpty) continue;
        final key = catName.toLowerCase();
        if (!knownKat.contains(key)) {
          await into(kategori).insert(
            KategoriCompanion.insert(
              nama: catName.length > 100 ? catName.substring(0, 100) : catName,
              syncId: Value(generateSyncId()),
              updatedAt: Value(now),
            ),
          );
          knownKat.add(key);
        }
      }

      final normalized = items
          .map(
            (item) => item.copyWith(
              syncId: (!item.syncId.present || (item.syncId.value ?? '').isEmpty)
                  ? Value(generateSyncId())
                  : item.syncId,
              updatedAt:
                  !item.updatedAt.present ? Value(now) : item.updatedAt,
            ),
          )
          .toList();
      await batch((b) {
        b.insertAll(barang, normalized);
      });
    });
  }

  /// Mencatat perubahan stok bersih (delta) untuk sinkronisasi multi-perangkat
  /// agar penyesuaian stok tidak saling menimpa (LWW) saat offline bersamaan.
  Future<void> _recordStockDelta(
    String? barangSyncId,
    int deltaChange,
    DateTime now,
  ) async {
    final cleanSyncId = barangSyncId?.trim() ?? '';
    if (cleanSyncId.isEmpty || deltaChange == 0) return;

    final existing = await (select(pendingStockDeltas)
          ..where((d) => d.barangSyncId.equals(cleanSyncId)))
        .getSingleOrNull();
    final nextDelta = (existing?.delta ?? 0) + deltaChange;
    if (nextDelta == 0) {
      await (delete(pendingStockDeltas)
            ..where((d) => d.barangSyncId.equals(cleanSyncId)))
          .go();
      return;
    }

    await into(pendingStockDeltas).insertOnConflictUpdate(
      PendingStockDeltasCompanion.insert(
        barangSyncId: cleanSyncId,
        delta: nextDelta,
        deltaId: generateSyncId(),
        updatedAt: Value(now),
      ),
    );
  }

  // Mengubah data barang (otomatis tandai isSynced=false, catat delta stok, & perbarui updatedAt).
  Future<bool> updateBarang(BarangData barangData) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      final existing = await (select(barang)
            ..where((b) => b.id.equals(barangData.id)))
          .getSingleOrNull();
      final syncId = (barangData.syncId == null || barangData.syncId!.isEmpty)
          ? (existing?.syncId ?? generateSyncId())
          : barangData.syncId!;

      if (existing != null && barangData.kelolaStok) {
        final stockDiff = barangData.stok - existing.stok;
        if (stockDiff != 0) {
          await _recordStockDelta(syncId, stockDiff, now);
        }
      }

      final normalized = barangData.copyWith(
        syncId: Value(syncId),
        isSynced: false,
        updatedAt: now,
      );
      return update(barang).replace(normalized);
    });
  }

  /// Menyesuaikan stok barang secara cepat (restock / koreksi) secara atomis
  /// dan mencatat delta stok untuk sinkronisasi multi-perangkat.
  Future<int?> quickAdjustStock(int barangId, int delta) {
    if (delta == 0) return Future.value(null);
    return transaction(() async {
      final existing = await (select(barang)
            ..where((b) => b.id.equals(barangId)))
          .getSingleOrNull();
      if (existing == null || !existing.kelolaStok) return null;

      final now = DateTime.now().toUtc();
      final nextStok = existing.stok + delta;
      final syncId = (existing.syncId == null || existing.syncId!.isEmpty)
          ? generateSyncId()
          : existing.syncId!;

      await (update(barang)..where((b) => b.id.equals(barangId))).write(
        BarangCompanion(
          stok: Value(nextStok),
          syncId: Value(syncId),
          isSynced: const Value(false),
          updatedAt: Value(now),
        ),
      );
      await _recordStockDelta(syncId, delta, now);
      return nextStok;
    });
  }

  // Menghapus barang. Detail transaksi lama tidak ikut dihapus agar riwayat/struk tetap utuh.
  Future<void> deleteBarang(BarangData barangData) async {
    await transaction(() async {
      await (delete(barang)..where((b) => b.id.equals(barangData.id))).go();
      if (barangData.syncId != null && barangData.syncId!.isNotEmpty) {
        await (delete(pendingStockDeltas)
              ..where((d) => d.barangSyncId.equals(barangData.syncId!)))
            .go();
      }
      await into(deletedBarang).insert(
        DeletedBarangCompanion.insert(
          barangId: barangData.id,
          syncId: Value(barangData.syncId),
        ),
      );
    });
  }

  // --- Cloudflare D1 Sync Helpers ---

  Future<List<BarangData>> getUnsyncedBarang() {
    return (select(barang)..where((b) => b.isSynced.equals(false))).get();
  }

  Future<List<TransaksiData>> getUnsyncedTransaksi() {
    return (select(transaksi)..where((t) => t.isSynced.equals(false))).get();
  }

  Future<List<DeletedBarangData>> getDeletedBarangEntries() {
    return select(deletedBarang).get();
  }

  Future<List<DeletedKategoriData>> getDeletedKategoriEntries() {
    return select(deletedKategori).get();
  }

  Future<Map<String, PendingStockDelta>> getPendingStockDeltas() async {
    final rows = await select(pendingStockDeltas).get();
    return {for (final r in rows) r.barangSyncId: r};
  }

  /// Menghapus outbox delta stok hanya jika `deltaId` cocok dengan ACK server,
  /// sehingga transaksi baru yang terjadi saat HTTP push berjalan tidak hilang.
  Future<void> clearPendingStockDeltas(
    Map<String, String> ackedDeltaIdsByBarangSyncId,
  ) async {
    if (ackedDeltaIdsByBarangSyncId.isEmpty) return;
    await transaction(() async {
      for (final entry in ackedDeltaIdsByBarangSyncId.entries) {
        await (delete(pendingStockDeltas)
              ..where((d) =>
                  d.barangSyncId.equals(entry.key) &
                  d.deltaId.equals(entry.value)))
            .go();
      }
    });
  }

  Future<void> markBarangAsSyncedBySyncIds(List<String> syncIds) async {
    if (syncIds.isEmpty) return;
    await (update(barang)..where((b) => b.syncId.isIn(syncIds)))
        .write(const BarangCompanion(isSynced: Value(true)));
  }

  Future<void> markTransaksiAsSyncedBySyncIds(List<String> syncIds) async {
    if (syncIds.isEmpty) return;
    await (update(transaksi)..where((t) => t.syncId.isIn(syncIds)))
        .write(const TransaksiCompanion(isSynced: Value(true)));
  }

  Future<void> clearDeletedBarangBySyncIds(List<String> syncIds) async {
    if (syncIds.isEmpty) return;
    await (delete(deletedBarang)..where((d) => d.syncId.isIn(syncIds))).go();
  }

  Future<void> clearDeletedKategoriBySyncIds(List<String> syncIds) async {
    if (syncIds.isEmpty) return;
    await (delete(deletedKategori)..where((d) => d.syncId.isIn(syncIds))).go();
  }

  /// Mengatur ulang status `isSynced = false` pada semua data lokal
  /// (dipakai saat pengguna berpindah ke Worker URL atau Store ID baru).
  Future<void> resetAllSyncFlags() async {
    await transaction(() async {
      await update(barang).write(const BarangCompanion(isSynced: Value(false)));
      await update(transaksi)
          .write(const TransaksiCompanion(isSynced: Value(false)));
      await update(storeProfiles)
          .write(const StoreProfilesCompanion(isSynced: Value(false)));
      await delete(pendingStockDeltas).go();
    });
  }

  /// Membaca profil toko lokal (baris tunggal `id = 1`), null bila belum pernah disimpan.
  Future<StoreProfile?> getStoreProfile() {
    return (select(storeProfiles)..where((s) => s.id.equals(1)))
        .getSingleOrNull();
  }

  /// Memantau perubahan profil toko lokal secara reaktif (termasuk dari sync/restore).
  Stream<StoreProfile?> watchStoreProfile() {
    return (select(storeProfiles)..where((s) => s.id.equals(1)))
        .watchSingleOrNull();
  }

  /// Menyimpan atau memperbarui profil toko lokal.
  Future<void> upsertStoreProfile({
    required String namaToko,
    required String alamat,
    required String telepon,
    required String pesanFooter,
    required bool tampilkanNamaKasir,
    DateTime? updatedAt,
    bool isSynced = false,
  }) async {
    await into(storeProfiles).insertOnConflictUpdate(
      StoreProfilesCompanion(
        id: const Value(1),
        namaToko: Value(namaToko),
        alamat: Value(alamat),
        telepon: Value(telepon),
        pesanFooter: Value(pesanFooter),
        tampilkanNamaKasir: Value(tampilkanNamaKasir),
        isSynced: Value(isSynced),
        updatedAt: Value((updatedAt ?? DateTime.now()).toUtc()),
      ),
    );
  }

  Future<void> markStoreProfileAsSynced() async {
    await (update(storeProfiles)..where((s) => s.id.equals(1)))
        .write(const StoreProfilesCompanion(isSynced: Value(true)));
  }

  /// Menerapkan hasil pull delta dari Cloudflare D1 secara atomis.
  /// - Mempertahankan `gambarPath` lokal pada barang yang sudah ada.
  /// - Mencocokkan kategori bawaan berdasarkan nama untuk mencegah duplikat.
  /// - Transaksi yang sudah `dibatalkan` tidak pernah kembali ke `selesai`.
  /// - Profil toko memakai Last-Write-Wins berdasarkan `updatedAt`.
  Future<
      ({
        int kategoriApplied,
        int barangApplied,
        int barangDeleted,
        int transaksiApplied,
        bool storeProfileApplied,
      })> applyCloudflarePull({
    required List<CloudflarePulledKategori> pulledKategori,
    required List<CloudflarePulledBarang> pulledBarang,
    required List<CloudflarePulledTransaksi> pulledTransaksi,
    CloudflarePulledStoreProfile? pulledStoreProfile,
  }) async {
    return transaction(() async {
      var kategoriApplied = 0;
      var barangApplied = 0;
      var barangDeleted = 0;
      var transaksiApplied = 0;
      var storeProfileApplied = false;

      // 1. Terapkan Kategori
      final existingKategori = await select(kategori).get();
      final katBySyncId = <String, KategoriData>{
        for (final k in existingKategori)
          if (k.syncId != null && k.syncId!.isNotEmpty) k.syncId!: k,
      };
      final katByName = <String, KategoriData>{
        for (final k in existingKategori) k.nama.toLowerCase().trim(): k,
      };

      for (final remote in pulledKategori) {
        if (remote.deletedAt != null) {
          final target = katBySyncId[remote.syncId];
          if (target != null && target.nama.toLowerCase().trim() != 'umum') {
            await (update(barang)..where((b) => b.kategori.equals(target.nama)))
                .write(
              BarangCompanion(
                kategori: const Value('Umum'),
                updatedAt: Value(remote.updatedAt.toUtc()),
              ),
            );
            await (delete(kategori)..where((k) => k.id.equals(target.id))).go();
            katBySyncId.remove(remote.syncId);
            katByName.remove(target.nama.toLowerCase().trim());
            kategoriApplied++;
          }
          continue;
        }
        final cleanName = remote.nama.trim();
        if (cleanName.isEmpty) continue;

        final bySync = katBySyncId[remote.syncId];
        final byName = katByName[cleanName.toLowerCase()];
        final target = bySync ?? byName;

        if (target != null) {
          final localUpdated = target.updatedAt?.toUtc();
          final shouldAdoptSyncId = target.syncId != remote.syncId;
          final remoteNewerOrEqual =
              localUpdated == null || !remote.updatedAt.isBefore(localUpdated);

          if (shouldAdoptSyncId || remoteNewerOrEqual) {
            await (update(kategori)..where((k) => k.id.equals(target.id)))
                .write(
              KategoriCompanion(
                syncId: Value(remote.syncId),
                nama: remoteNewerOrEqual ? Value(cleanName) : const Value.absent(),
                updatedAt: remoteNewerOrEqual
                    ? Value(remote.updatedAt.toUtc())
                    : const Value.absent(),
              ),
            );
            final updated = target.copyWith(
              syncId: Value(remote.syncId),
              nama: remoteNewerOrEqual ? cleanName : target.nama,
              updatedAt: Value(
                remoteNewerOrEqual
                    ? remote.updatedAt.toUtc()
                    : target.updatedAt,
              ),
            );
            katBySyncId[remote.syncId] = updated;
            katByName[updated.nama.toLowerCase().trim()] = updated;
            kategoriApplied++;
          }
        } else {
          final id = await into(kategori).insert(
            KategoriCompanion.insert(
              nama: cleanName,
              syncId: Value(remote.syncId),
              updatedAt: Value(remote.updatedAt.toUtc()),
            ),
          );
          final created = KategoriData(
            id: id,
            nama: cleanName,
            syncId: remote.syncId,
            updatedAt: remote.updatedAt.toUtc(),
          );
          katBySyncId[remote.syncId] = created;
          katByName[cleanName.toLowerCase()] = created;
          kategoriApplied++;
        }
      }

      // 2. Terapkan Barang (pertahankan pending stock delta lokal bila ada)
      final existingBarang = await select(barang).get();
      final barangBySyncId = <String, BarangData>{
        for (final b in existingBarang)
          if (b.syncId != null && b.syncId!.isNotEmpty) b.syncId!: b,
      };
      final pendingDeltas = await getPendingStockDeltas();

      for (final remote in pulledBarang) {
        final existing = barangBySyncId[remote.syncId];

        if (remote.deletedAt != null) {
          if (existing != null &&
              (existing.isSynced ||
                  !remote.updatedAt.isBefore(existing.updatedAt.toUtc()))) {
            await (delete(barang)..where((b) => b.id.equals(existing.id))).go();
            await (delete(pendingStockDeltas)
                  ..where((d) => d.barangSyncId.equals(remote.syncId)))
                .go();
            barangBySyncId.remove(remote.syncId);
            barangDeleted++;
          }
          continue;
        }

        // Pastikan kategori produk tersedia di tabel kategori lokal.
        final catName = remote.kategori.trim();
        if (catName.isNotEmpty && !katByName.containsKey(catName.toLowerCase())) {
          final catId = await into(kategori).insert(
            KategoriCompanion.insert(
              nama: catName,
              syncId: Value(generateSyncId()),
              updatedAt: Value(remote.updatedAt.toUtc()),
            ),
          );
          final createdCat = KategoriData(
            id: catId,
            nama: catName,
            updatedAt: remote.updatedAt.toUtc(),
          );
          katByName[catName.toLowerCase()] = createdCat;
        }

        if (existing != null) {
          final pendingDelta = pendingDeltas[remote.syncId]?.delta ?? 0;
          final mergedStock = remote.stok + pendingDelta;
          if (!existing.isSynced &&
              existing.updatedAt.toUtc().isAfter(remote.updatedAt.toUtc())) {
            // Metadata lokal lebih baru, namun tetap sejajarkan stok bila ada delta tertunda.
            if (pendingDelta != 0 && existing.stok != mergedStock) {
              await (update(barang)..where((b) => b.id.equals(existing.id)))
                  .write(BarangCompanion(stok: Value(mergedStock)));
            }
            continue;
          }
          await (update(barang)..where((b) => b.id.equals(existing.id))).write(
            BarangCompanion(
              nama: Value(remote.nama),
              kategori: Value(remote.kategori),
              harga: Value(remote.harga),
              hargaModal: remote.hargaModal != null
                  ? Value(remote.hargaModal)
                  : const Value.absent(),
              stok: Value(mergedStock),
              stokMinimal: Value(remote.stokMinimal),
              kelolaStok: Value(remote.kelolaStok),
              updatedAt: Value(remote.updatedAt.toUtc()),
              isSynced: Value(pendingDelta == 0),
            ),
          );
          barangBySyncId[remote.syncId] = existing.copyWith(
            nama: remote.nama,
            kategori: remote.kategori,
            harga: remote.harga,
            hargaModal: remote.hargaModal != null
                ? Value(remote.hargaModal)
                : Value(existing.hargaModal),
            stok: mergedStock,
            stokMinimal: remote.stokMinimal,
            kelolaStok: remote.kelolaStok,
            updatedAt: remote.updatedAt.toUtc(),
            isSynced: pendingDelta == 0,
          );
          barangApplied++;
        } else {
          final newId = await into(barang).insert(
            BarangCompanion.insert(
              nama: remote.nama,
              kategori: remote.kategori,
              harga: remote.harga,
              hargaModal: Value(remote.hargaModal),
              stok: Value(remote.stok),
              stokMinimal: Value(remote.stokMinimal),
              kelolaStok: Value(remote.kelolaStok),
              isSynced: const Value(true),
              createdAt: Value(remote.createdAt.toUtc()),
              updatedAt: Value(remote.updatedAt.toUtc()),
              syncId: Value(remote.syncId),
            ),
          );
          final inserted = await (select(barang)
                ..where((b) => b.id.equals(newId)))
              .getSingle();
          barangBySyncId[remote.syncId] = inserted;
          barangApplied++;
        }
      }

      // 3. Terapkan Transaksi + DetailTransaksi
      final existingTrx = await select(transaksi).get();
      final trxBySyncId = <String, TransaksiData>{
        for (final t in existingTrx)
          if (t.syncId != null && t.syncId!.isNotEmpty) t.syncId!: t,
      };

      for (final remote in pulledTransaksi) {
        final existing = trxBySyncId[remote.syncId];
        if (existing != null) {
          final shouldCancel =
              remote.status == 'dibatalkan' && existing.status != 'dibatalkan';
          if (shouldCancel || !existing.isSynced) {
            await (update(transaksi)..where((t) => t.id.equals(existing.id)))
                .write(
              TransaksiCompanion(
                status: shouldCancel
                    ? const Value('dibatalkan')
                    : const Value.absent(),
                dibatalkanPada: shouldCancel
                    ? Value(remote.dibatalkanPada?.toUtc() ??
                        remote.updatedAt.toUtc())
                    : const Value.absent(),
                updatedAt: shouldCancel
                    ? Value(remote.updatedAt.toUtc())
                    : const Value.absent(),
                isSynced: const Value(true),
              ),
            );
            if (shouldCancel) transaksiApplied++;
          }
          continue;
        }

        final newTrxId = await into(transaksi).insert(
          TransaksiCompanion.insert(
            totalHarga: remote.totalHarga,
            tanggalTransaksi: Value(remote.tanggalTransaksi.toUtc()),
            isSynced: const Value(true),
            subtotal: Value(remote.subtotal),
            diskon: Value(remote.diskon),
            pajak: Value(remote.pajak),
            persentasePajak: Value(remote.persentasePajak),
            metodePembayaran: Value(remote.metodePembayaran),
            nominalBayar: Value(remote.nominalBayar),
            kembalian: Value(remote.kembalian),
            namaKasir: Value(remote.namaKasir),
            catatan: Value(remote.catatan),
            status: Value(
              remote.status == 'dibatalkan' ? 'dibatalkan' : 'selesai',
            ),
            dibatalkanPada: Value(remote.dibatalkanPada?.toUtc()),
            syncId: Value(remote.syncId),
            updatedAt: Value(remote.updatedAt.toUtc()),
          ),
        );

        for (final d in remote.details) {
          final linkedBarang =
              d.barangSyncId != null ? barangBySyncId[d.barangSyncId!] : null;
          await into(detailTransaksi).insert(
            DetailTransaksiCompanion.insert(
              idTransaksi: newTrxId,
              idBarang: linkedBarang?.id ?? d.idBarangLokal ?? 0,
              namaBarang: Value(d.namaBarang),
              kuantitas: d.kuantitas,
              hargaSatuan: d.hargaSatuan,
              hargaModal: Value(d.hargaModal),
              subtotal: d.subtotal,
            ),
          );
        }
        transaksiApplied++;
      }

      // 4. Terapkan Profil Toko (Last-Write-Wins, tanpa menyentuh ukuranKertas per perangkat)
      if (pulledStoreProfile != null) {
        final existingStore = await getStoreProfile();
        final shouldApplyStore = existingStore == null ||
            existingStore.isSynced ||
            !existingStore.updatedAt
                .toUtc()
                .isAfter(pulledStoreProfile.updatedAt.toUtc());
        if (shouldApplyStore) {
          await upsertStoreProfile(
            namaToko: pulledStoreProfile.namaToko,
            alamat: pulledStoreProfile.alamat,
            telepon: pulledStoreProfile.telepon,
            pesanFooter: pulledStoreProfile.pesanFooter,
            tampilkanNamaKasir: pulledStoreProfile.tampilkanNamaKasir,
            updatedAt: pulledStoreProfile.updatedAt,
            isSynced: true,
          );
          storeProfileApplied = true;
        }
      }

      return (
        kategoriApplied: kategoriApplied,
        barangApplied: barangApplied,
        barangDeleted: barangDeleted,
        transaksiApplied: transaksiApplied,
        storeProfileApplied: storeProfileApplied,
      );
    });
  }

  // Mendengarkan riwayat transaksi secara kronologis terbaru (bukan urutan ID lokal).
  Stream<List<TransaksiData>> watchAllTransaksi() {
    return (select(transaksi)
          ..orderBy([
            (t) => OrderingTerm.desc(t.tanggalTransaksi),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  // Menyimpan struk transaksi lengkap (Header + Detail + snapshot pembayaran)
  // dan kurangi stok otomatis untuk produk dengan `kelolaStok == true`.
  // Mengembalikan ID transaksi yang baru dibuat.
  Future<int> simpanTransaksi({
    required int totalHarga,
    required List<DetailTransaksiCompanion> rincianKeranjang,
    int? subtotal,
    int? diskon,
    int? pajak,
    double? persentasePajak,
    String? metodePembayaran,
    int? nominalBayar,
    int? kembalian,
    String? namaKasir,
    String? catatan,
    bool kurangiStok = true,
    bool cekStokTersedia = false,
  }) async {
    return transaction(() async {
      final now = DateTime.now().toUtc();

      // Validasi stok atomis sebelum menulis transaksi jika aturan stok ketat aktif.
      if (cekStokTersedia && kurangiStok) {
        final dimintaPerBarang = <int, int>{};
        for (final item in rincianKeranjang) {
          final idBarangTarget = item.idBarang.value;
          dimintaPerBarang[idBarangTarget] =
              (dimintaPerBarang[idBarangTarget] ?? 0) + item.kuantitas.value;
        }
        for (final entry in dimintaPerBarang.entries) {
          final targetBarang = await (select(barang)
                ..where((b) => b.id.equals(entry.key)))
              .getSingleOrNull();
          if (targetBarang != null &&
              targetBarang.kelolaStok &&
              targetBarang.stok < entry.value) {
            throw InsufficientStockException(
              namaBarang: targetBarang.nama,
              stokTersedia: targetBarang.stok,
              diminta: entry.value,
            );
          }
        }
      }

      // 1. Simpan header ke tabel Transaksi dan ambil ID barunya
      final idTransaksiBaru = await into(transaksi).insert(
        TransaksiCompanion.insert(
          totalHarga: totalHarga,
          subtotal: Value(subtotal),
          diskon: Value(diskon),
          pajak: Value(pajak),
          persentasePajak: Value(persentasePajak),
          metodePembayaran: Value(metodePembayaran),
          nominalBayar: Value(nominalBayar),
          kembalian: Value(kembalian),
          namaKasir: Value(namaKasir),
          catatan: Value(catatan),
          syncId: Value(generateSyncId()),
          updatedAt: Value(now),
        ),
      );

      // 2. Simpan setiap item di keranjang ke DetailTransaksi
      for (var item in rincianKeranjang) {
        await into(detailTransaksi).insert(
          item.copyWith(idTransaksi: Value(idTransaksiBaru)),
        );

        if (!kurangiStok) continue;

        // 3. Potong stok barang secara otomatis (hanya bila kelolaStok aktif)
        final idBarangTarget = item.idBarang.value;
        final kuantitasBeli = item.kuantitas.value;

        final targetBarang = await (select(barang)..where((b) => b.id.equals(idBarangTarget))).getSingleOrNull();
        if (targetBarang != null && targetBarang.kelolaStok) {
          final sisaStokBaru = targetBarang.stok - kuantitasBeli;
          await (update(barang)..where((b) => b.id.equals(idBarangTarget)))
              .write(
            BarangCompanion(
              stok: Value(sisaStokBaru),
              isSynced: const Value(false),
              updatedAt: Value(now),
            ),
          );
          await _recordStockDelta(targetBarang.syncId, -kuantitasBeli, now);
        }
      }
      return idTransaksiBaru;
    });
  }

  // Mengambil satu transaksi berdasarkan ID (untuk cetak ulang dari snapshot).
  Future<TransaksiData?> getTransaksiById(int id) {
    return (select(transaksi)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  // Mengambil detail transaksi. Nama memakai snapshot `namaBarang`; jika null
  // (transaksi lama), fallback ke tabel Barang lewat left join.
  Future<List<DetailTransaksiWithBarang>> getDetailTransaksi(int idTransaksi) async {
    final query = select(detailTransaksi).join([
      leftOuterJoin(barang, barang.id.equalsExp(detailTransaksi.idBarang)),
    ])..where(detailTransaksi.idTransaksi.equals(idTransaksi));

    final result = await query.get();

    return result.map((row) {
      return DetailTransaksiWithBarang(
        row.readTable(detailTransaksi),
        row.readTableOrNull(barang),
      );
    }).toList();
  }

  // Mengambil detail untuk sekumpulan ID transaksi sekaligus (chunked 500 agar aman
  // dari batas SQLITE_MAX_VARIABLE_NUMBER saat ekspor periode panjang).
  Future<Map<int, List<DetailTransaksiWithBarang>>>
      getDetailTransaksiByTransaksiIds(List<int> transaksiIds) async {
    if (transaksiIds.isEmpty) return {};

    final Map<int, List<DetailTransaksiWithBarang>> grouped = {};
    const chunkSize = 500;
    for (var i = 0; i < transaksiIds.length; i += chunkSize) {
      final chunk = transaksiIds.sublist(
        i,
        i + chunkSize > transaksiIds.length ? transaksiIds.length : i + chunkSize,
      );
      final query = select(detailTransaksi).join([
        leftOuterJoin(barang, barang.id.equalsExp(detailTransaksi.idBarang)),
      ])
        ..where(detailTransaksi.idTransaksi.isIn(chunk))
        ..orderBy([OrderingTerm.asc(detailTransaksi.id)]);

      final rows = await query.get();
      for (final row in rows) {
        final detail = row.readTable(detailTransaksi);
        grouped.putIfAbsent(detail.idTransaksi, () => []).add(
              DetailTransaksiWithBarang(
                detail,
                row.readTableOrNull(barang),
              ),
            );
      }
    }
    return grouped;
  }

  // Membatalkan transaksi tanpa menghapus riwayat, dengan opsi restock otomatis.
  Future<bool> batalkanTransaksi(int idTransaksi,
      {bool kembalikanStok = true}) async {
    return transaction(() async {
      final trx = await (select(transaksi)
            ..where((t) => t.id.equals(idTransaksi)))
          .getSingleOrNull();
      if (trx == null || trx.status == 'dibatalkan') {
        return false;
      }

      final now = DateTime.now().toUtc();
      if (kembalikanStok) {
        final rincian = await (select(detailTransaksi)
              ..where((t) => t.idTransaksi.equals(idTransaksi)))
            .get();
        for (final item in rincian) {
          final targetBarang = await (select(barang)
                ..where((b) => b.id.equals(item.idBarang)))
              .getSingleOrNull();
          if (targetBarang != null && targetBarang.kelolaStok) {
            await (update(barang)..where((b) => b.id.equals(item.idBarang)))
                .write(
              BarangCompanion(
                stok: Value(targetBarang.stok + item.kuantitas),
                isSynced: const Value(false),
                updatedAt: Value(now),
              ),
            );
            await _recordStockDelta(targetBarang.syncId, item.kuantitas, now);
          }
        }
      }

      await (update(transaksi)..where((t) => t.id.equals(idTransaksi))).write(
        TransaksiCompanion(
          status: const Value('dibatalkan'),
          dibatalkanPada: Value(now),
          updatedAt: Value(now),
          isSynced: const Value(false),
        ),
      );
      return true;
    });
  }

  // Menghapus transaksi beserta detailnya dan mengembalikan stok barang
  Future<void> deleteTransaksi(int idTransaksi, {bool kembalikanStok = true}) async {
    await transaction(() async {
      final now = DateTime.now().toUtc();
      if (kembalikanStok) {
        final rincian = await (select(detailTransaksi)..where((t) => t.idTransaksi.equals(idTransaksi))).get();
        for (var item in rincian) {
          final targetBarang = await (select(barang)..where((b) => b.id.equals(item.idBarang))).getSingleOrNull();
          if (targetBarang != null && targetBarang.kelolaStok) {
            await (update(barang)..where((b) => b.id.equals(item.idBarang)))
                .write(
              BarangCompanion(
                stok: Value(targetBarang.stok + item.kuantitas),
                isSynced: const Value(false),
                updatedAt: Value(now),
              ),
            );
            await _recordStockDelta(targetBarang.syncId, item.kuantitas, now);
          }
        }
      }
      await (delete(detailTransaksi)..where((t) => t.idTransaksi.equals(idTransaksi))).go();
      await (delete(transaksi)..where((t) => t.id.equals(idTransaksi))).go();
    });
  }

  /// Membuat salinan database tunggal yang konsisten & ter-checkpoint melalui
  /// SQLite `VACUUM INTO` (aman walau WAL sedang aktif).
  Future<void> exportBackupToFile(String destinationPath) async {
    final target = File(destinationPath);
    if (await target.exists()) {
      await target.delete();
    }
    final escaped = destinationPath.replaceAll("'", "''");
    await customStatement("VACUUM INTO '$escaped'");
  }

  /// Menghitung ringkasan isi database aktif untuk pratinjau Backup.
  Future<({int barangCount, int transaksiCount, int kategoriCount})>
      getDatabaseCounts() async {
    final barangRow =
        await customSelect('SELECT COUNT(*) AS c FROM barang').getSingle();
    final trxRow =
        await customSelect('SELECT COUNT(*) AS c FROM transaksi').getSingle();
    final katRow =
        await customSelect('SELECT COUNT(*) AS c FROM kategori').getSingle();
    return (
      barangCount: barangRow.read<int>('c'),
      transaksiCount: trxRow.read<int>('c'),
      kategoriCount: katRow.read<int>('c'),
    );
  }
}

class DetailTransaksiWithBarang {
  final DetailTransaksiData detail;
  final BarangData? barang;

  DetailTransaksiWithBarang(this.detail, this.barang);

  String get nama => detail.namaBarang ?? barang?.nama ?? '(Barang dihapus)';
}

class CloudflarePulledKategori {
  final String syncId;
  final String nama;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const CloudflarePulledKategori({
    required this.syncId,
    required this.nama,
    required this.updatedAt,
    this.deletedAt,
  });
}

class CloudflarePulledBarang {
  final String syncId;
  final String nama;
  final String kategori;
  final int harga;
  final int? hargaModal;
  final int stok;
  final int stokMinimal;
  final bool kelolaStok;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const CloudflarePulledBarang({
    required this.syncId,
    required this.nama,
    required this.kategori,
    required this.harga,
    this.hargaModal,
    required this.stok,
    required this.stokMinimal,
    required this.kelolaStok,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
}

class CloudflarePulledDetailTransaksi {
  final String? barangSyncId;
  final int? idBarangLokal;
  final String namaBarang;
  final int kuantitas;
  final int hargaSatuan;
  final int? hargaModal;
  final int subtotal;

  const CloudflarePulledDetailTransaksi({
    this.barangSyncId,
    this.idBarangLokal,
    required this.namaBarang,
    required this.kuantitas,
    required this.hargaSatuan,
    this.hargaModal,
    required this.subtotal,
  });
}

class CloudflarePulledTransaksi {
  final String syncId;
  final int? localId;
  final int totalHarga;
  final int? subtotal;
  final int? diskon;
  final int? pajak;
  final double? persentasePajak;
  final String? metodePembayaran;
  final int? nominalBayar;
  final int? kembalian;
  final String? namaKasir;
  final String? catatan;
  final String status;
  final DateTime tanggalTransaksi;
  final DateTime? dibatalkanPada;
  final DateTime updatedAt;
  final List<CloudflarePulledDetailTransaksi> details;

  const CloudflarePulledTransaksi({
    required this.syncId,
    this.localId,
    required this.totalHarga,
    this.subtotal,
    this.diskon,
    this.pajak,
    this.persentasePajak,
    this.metodePembayaran,
    this.nominalBayar,
    this.kembalian,
    this.namaKasir,
    this.catatan,
    required this.status,
    required this.tanggalTransaksi,
    this.dibatalkanPada,
    required this.updatedAt,
    required this.details,
  });
}

class CloudflarePulledStoreProfile {
  final String namaToko;
  final String alamat;
  final String telepon;
  final String pesanFooter;
  final bool tampilkanNamaKasir;
  final DateTime updatedAt;

  const CloudflarePulledStoreProfile({
    required this.namaToko,
    required this.alamat,
    required this.telepon,
    required this.pesanFooter,
    required this.tampilkanNamaKasir,
    required this.updatedAt,
  });
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    // Mendapatkan lokasi folder penyimpanan lokal di perangkat
    final file = await AppDatabase.resolveDatabaseFile();
    return NativeDatabase.createInBackground(file);
  });
}
