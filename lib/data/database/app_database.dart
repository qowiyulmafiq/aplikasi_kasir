import 'dart:io';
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
  TextColumn get gambarPath => text().nullable()();
  IntColumn get stok => integer().withDefault(const Constant(0))();
  IntColumn get stokMinimal => integer().withDefault(const Constant(5))();
  BoolColumn get kelolaStok => boolean().withDefault(const Constant(true))();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Transaksi extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get totalHarga => integer()();
  DateTimeColumn get tanggalTransaksi =>
      dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  // Snapshot data struk. Nullable agar transaksi lama (sebelum schema v5) tetap bisa dibaca.
  IntColumn get subtotal => integer().nullable()();
  IntColumn get pajak => integer().nullable()();
  RealColumn get persentasePajak => real().nullable()();
  TextColumn get metodePembayaran => text().nullable()();
  IntColumn get nominalBayar => integer().nullable()();
  IntColumn get kembalian => integer().nullable()();
  TextColumn get namaKasir => text().nullable()();

  // Status transaksi (schema v6): 'selesai' | 'dibatalkan'
  TextColumn get status => text().withDefault(const Constant('selesai'))();
  DateTimeColumn get dibatalkanPada => dateTime().nullable()();
}

class DetailTransaksi extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get idTransaksi => integer().references(Transaksi, #id)();

  // Sengaja tanpa FK ke Barang: riwayat & cetak ulang struk tetap utuh walau barang dihapus.
  IntColumn get idBarang => integer()();
  TextColumn get namaBarang => text().nullable()();
  IntColumn get kuantitas => integer()();
  IntColumn get hargaSatuan => integer()();
  IntColumn get subtotal => integer()();
}

class Kategori extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get nama => text().withLength(min: 1, max: 100)();
}

class DeletedBarang extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get barangId => integer()();
  DateTimeColumn get deletedAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Barang, Transaksi, DetailTransaksi, Kategori, DeletedBarang])
class AppDatabase extends _$AppDatabase {
  static const int currentSchemaVersion = 6;
  static const String databaseFileName = 'pos_offline.sqlite';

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
            newColumns: [detailTransaksi.namaBarang],
          ));
        }
        if (from < 6) {
          await m.addColumn(transaksi, transaksi.status);
          await m.addColumn(transaksi, transaksi.dibatalkanPada);
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
        // Initial seed default categories if empty
        final listKategori = await select(kategori).get();
        if (listKategori.isEmpty) {
          final defaultCategories = ['Umum', 'Sembako', 'Makanan', 'Minuman', 'Lainnya'];
          for (final cat in defaultCategories) {
            await into(kategori).insert(KategoriCompanion.insert(nama: cat));
          }
        }
      },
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
    return into(kategori).insert(companion);
  }

  Future<bool> updateKategori(KategoriData data) {
    return update(kategori).replace(data);
  }

  Future<void> deleteKategori(int idKategori, String namaKategori) async {
    await transaction(() async {
      await (update(barang)..where((b) => b.kategori.equals(namaKategori)))
          .write(const BarangCompanion(kategori: Value('Umum')));
      await (delete(kategori)..where((k) => k.id.equals(idKategori))).go();
    });
  }

  // Listen Perubahan Barang
  Stream<List<BarangData>> watchAllBarang() {
    return select(barang).watch();
  }

  // Menambah barang baru
  Future<int> insertBarang(BarangCompanion barangCompanion) {
    return into(barang).insert(barangCompanion);
  }

  // Menambah banyak barang sekaligus (Batch Insert secara atomis)
  Future<void> batchInsertBarang(List<BarangCompanion> items) async {
    await batch((b) {
      b.insertAll(barang, items);
    });
  }

  // Mengubah data barang
  Future<bool> updateBarang(BarangData barangData) {
    return update(barang).replace(barangData);
  }

  // Menghapus barang. Detail transaksi lama tidak ikut dihapus agar riwayat/struk tetap utuh.
  Future<void> deleteBarang(BarangData barangData) async {
    await transaction(() async {
      await (delete(barang)..where((b) => b.id.equals(barangData.id))).go();
      await into(deletedBarang).insert(DeletedBarangCompanion.insert(barangId: barangData.id));
    });
  }

  // Google Sheets Sync Helpers
  Future<List<int>> getDeletedBarangIds() async {
    final list = await select(deletedBarang).get();
    return list.map((e) => e.barangId).toList();
  }

  Future<void> clearDeletedBarang(List<int> barangIds) async {
    if (barangIds.isEmpty) return;
    await (delete(deletedBarang)..where((d) => d.barangId.isIn(barangIds))).go();
  }

  Future<List<BarangData>> getUnsyncedBarang() {
    return (select(barang)..where((b) => b.isSynced.equals(false))).get();
  }

  Future<void> markBarangAsSynced(List<int> ids) async {
    if (ids.isEmpty) return;
    await (update(barang)..where((b) => b.id.isIn(ids)))
        .write(const BarangCompanion(isSynced: Value(true)));
  }

  Future<void> upsertBarangFromSync(List<BarangCompanion> items) async {
    await transaction(() async {
      final existingCategories = (await select(kategori).get()).map((k) => k.nama.toLowerCase()).toSet();
      
      final existingList = await select(barang).get();
      final Map<int, BarangData> idMap = {for (final b in existingList) b.id: b};
      final Map<String, BarangData> nameMap = {for (final b in existingList) b.nama.toLowerCase().trim(): b};

      for (final companion in items) {
        final categoryName = companion.kategori.value.trim();
        if (categoryName.isNotEmpty && !existingCategories.contains(categoryName.toLowerCase())) {
          await into(kategori).insert(KategoriCompanion.insert(nama: categoryName));
          existingCategories.add(categoryName.toLowerCase());
        }

        BarangData? existing;
        if (companion.id.present && companion.id.value > 0) {
          existing = idMap[companion.id.value];
        }
        existing ??= nameMap[companion.nama.value.toLowerCase().trim()];

        final targetItem = existing;
        if (targetItem != null) {
          await (update(barang)..where((b) => b.id.equals(targetItem.id))).write(
            companion.copyWith(
              id: Value(targetItem.id),
              isSynced: const Value(true),
              updatedAt: Value(DateTime.now()),
            ),
          );
        } else {
          final insertedId = await into(barang).insert(
            companion.copyWith(
              isSynced: const Value(true),
              createdAt: Value(DateTime.now()),
              updatedAt: Value(DateTime.now()),
            ),
          );
          final newRecord = await (select(barang)..where((b) => b.id.equals(insertedId))).getSingle();
          idMap[newRecord.id] = newRecord;
          nameMap[newRecord.nama.toLowerCase().trim()] = newRecord;
        }
      }
    });
  }

  // Mendengarkan riwayat transaksi
  Stream<List<TransaksiData>> watchAllTransaksi() {
    return select(transaksi).watch();
  }

  // Menyimpan struk transaksi lengkap (Header + Detail + snapshot pembayaran)
  // dan kurangi stok otomatis. Mengembalikan ID transaksi yang baru dibuat.
  Future<int> simpanTransaksi({
    required int totalHarga,
    required List<DetailTransaksiCompanion> rincianKeranjang,
    int? subtotal,
    int? pajak,
    double? persentasePajak,
    String? metodePembayaran,
    int? nominalBayar,
    int? kembalian,
    String? namaKasir,
  }) async {
    return transaction(() async {
      // 1. Simpan header ke tabel Transaksi dan ambil ID barunya
      final idTransaksiBaru = await into(transaksi).insert(
        TransaksiCompanion.insert(
          totalHarga: totalHarga,
          subtotal: Value(subtotal),
          pajak: Value(pajak),
          persentasePajak: Value(persentasePajak),
          metodePembayaran: Value(metodePembayaran),
          nominalBayar: Value(nominalBayar),
          kembalian: Value(kembalian),
          namaKasir: Value(namaKasir),
        ),
      );

      // 2. Simpan setiap item di keranjang ke DetailTransaksi
      for (var item in rincianKeranjang) {
        await into(detailTransaksi).insert(
          item.copyWith(idTransaksi: Value(idTransaksiBaru)),
        );

        // 3. Potong stok barang secara otomatis
        final idBarangTarget = item.idBarang.value;
        final kuantitasBeli = item.kuantitas.value;

        final targetBarang = await (select(barang)..where((b) => b.id.equals(idBarangTarget))).getSingleOrNull();
        if (targetBarang != null) {
          final sisaStokBaru = targetBarang.stok - kuantitasBeli;
          await (update(barang)..where((b) => b.id.equals(idBarangTarget)))
              .write(BarangCompanion(stok: Value(sisaStokBaru)));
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

      if (kembalikanStok) {
        final rincian = await (select(detailTransaksi)
              ..where((t) => t.idTransaksi.equals(idTransaksi)))
            .get();
        for (final item in rincian) {
          final targetBarang = await (select(barang)
                ..where((b) => b.id.equals(item.idBarang)))
              .getSingleOrNull();
          if (targetBarang != null) {
            await (update(barang)..where((b) => b.id.equals(item.idBarang)))
                .write(BarangCompanion(
                    stok: Value(targetBarang.stok + item.kuantitas)));
          }
        }
      }

      await (update(transaksi)..where((t) => t.id.equals(idTransaksi))).write(
        TransaksiCompanion(
          status: const Value('dibatalkan'),
          dibatalkanPada: Value(DateTime.now()),
        ),
      );
      return true;
    });
  }

  // Menghapus transaksi beserta detailnya dan mengembalikan stok barang
  Future<void> deleteTransaksi(int idTransaksi, {bool kembalikanStok = true}) async {
    await transaction(() async {
      if (kembalikanStok) {
        final rincian = await (select(detailTransaksi)..where((t) => t.idTransaksi.equals(idTransaksi))).get();
        for (var item in rincian) {
          final targetBarang = await (select(barang)..where((b) => b.id.equals(item.idBarang))).getSingleOrNull();
          if (targetBarang != null) {
            await (update(barang)..where((b) => b.id.equals(item.idBarang)))
                .write(BarangCompanion(stok: Value(targetBarang.stok + item.kuantitas)));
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

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    // Mendapatkan lokasi folder penyimpanan lokal di perangkat
    final file = await AppDatabase.resolveDatabaseFile();
    return NativeDatabase.createInBackground(file);
  });
}
