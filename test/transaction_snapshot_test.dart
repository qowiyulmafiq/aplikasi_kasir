import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pos_mobile_app/data/database/app_database.dart';
// sqlite3 adalah dependency transitif drift; dipakai khusus test untuk membuat DB versi lama.
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late AppDatabase db;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> tambahBarang({String nama = 'Kopi Susu', int stok = 10}) {
    return db.insertBarang(
      BarangCompanion.insert(
        nama: nama,
        kategori: 'Minuman',
        harga: 15000,
        stok: Value(stok),
      ),
    );
  }

  DetailTransaksiCompanion itemKopi(int barangId, {String? namaBarang}) {
    return DetailTransaksiCompanion(
      idBarang: Value(barangId),
      namaBarang: Value(namaBarang),
      kuantitas: const Value(2),
      hargaSatuan: const Value(15000),
      subtotal: const Value(30000),
    );
  }

  test('simpanTransaksi menyimpan snapshot struk dan mengembalikan ID', () async {
    final barangId = await tambahBarang();

    final id = await db.simpanTransaksi(
      totalHarga: 33300,
      subtotal: 30000,
      pajak: 3300,
      persentasePajak: 11,
      metodePembayaran: 'tunai',
      nominalBayar: 50000,
      kembalian: 16700,
      namaKasir: 'Budi',
      rincianKeranjang: [itemKopi(barangId, namaBarang: 'Kopi Susu')],
    );

    final trx = await db.select(db.transaksi).getSingle();
    expect(trx.id, id);
    expect(trx.totalHarga, 33300);
    expect(trx.subtotal, 30000);
    expect(trx.pajak, 3300);
    expect(trx.persentasePajak, 11);
    expect(trx.metodePembayaran, 'tunai');
    expect(trx.nominalBayar, 50000);
    expect(trx.kembalian, 16700);
    expect(trx.namaKasir, 'Budi');
    expect(trx.isSynced, isFalse);

    final barang =
        await (db.select(db.barang)..where((b) => b.id.equals(barangId)))
            .getSingle();
    expect(barang.stok, 8);

    final detail = await db.getDetailTransaksi(id);
    expect(detail, hasLength(1));
    expect(detail.single.detail.idTransaksi, id);
    expect(detail.single.nama, 'Kopi Susu');
  });

  test('reprint tetap utuh setelah barang diubah dan dihapus', () async {
    final barangId = await tambahBarang();
    final id = await db.simpanTransaksi(
      totalHarga: 30000,
      subtotal: 30000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'qris',
      nominalBayar: 30000,
      kembalian: 0,
      namaKasir: 'Budi',
      rincianKeranjang: [itemKopi(barangId, namaBarang: 'Kopi Susu')],
    );

    await (db.update(db.barang)..where((b) => b.id.equals(barangId))).write(
      const BarangCompanion(nama: Value('Nama Baru')),
    );

    final barang =
        await (db.select(db.barang)..where((b) => b.id.equals(barangId)))
            .getSingle();
    await db.deleteBarang(barang);

    final detail = await db.getDetailTransaksi(id);
    expect(detail, hasLength(1));
    expect(detail.single.nama, 'Kopi Susu');
    expect(detail.single.detail.hargaSatuan, 15000);
    expect(detail.single.detail.subtotal, 30000);
    expect(detail.single.barang, isNull);
  });

  test('transaksi lama tanpa snapshot memakai fallback nama barang', () async {
    final barangId = await tambahBarang();
    final trxId = await db.into(db.transaksi).insert(
          TransaksiCompanion.insert(totalHarga: 30000),
        );
    await db.into(db.detailTransaksi).insert(
          DetailTransaksiCompanion(
            idTransaksi: Value(trxId),
            idBarang: Value(barangId),
            kuantitas: const Value(2),
            hargaSatuan: const Value(15000),
            subtotal: const Value(30000),
          ),
        );

    var detail = await db.getDetailTransaksi(trxId);
    expect(detail.single.nama, 'Kopi Susu');

    final barang =
        await (db.select(db.barang)..where((b) => b.id.equals(barangId)))
            .getSingle();
    await db.deleteBarang(barang);

    detail = await db.getDetailTransaksi(trxId);
    expect(detail.single.nama, '(Barang dihapus)');
  });

  test('migrasi schema v4 -> v5 mempertahankan data lama', () async {
    final dir = await Directory.systemTemp.createTemp('pos_migration_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'pos_v4.sqlite'));

    // Bentuk database versi 4 (sebelum snapshot struk).
    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga INTEGER NOT NULL,
        gambar_path TEXT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        stok_minimal INTEGER NOT NULL DEFAULT 5,
        kelola_stok INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      CREATE TABLE transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        total_harga INTEGER NOT NULL,
        tanggal_transaksi INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        is_synced INTEGER NOT NULL DEFAULT 0
      );
      CREATE TABLE detail_transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL REFERENCES transaksi (id),
        id_barang INTEGER NOT NULL REFERENCES barang (id),
        kuantitas INTEGER NOT NULL,
        harga_satuan INTEGER NOT NULL,
        subtotal INTEGER NOT NULL
      );
      CREATE TABLE kategori (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL
      );
      CREATE TABLE deleted_barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        barang_id INTEGER NOT NULL,
        deleted_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      INSERT INTO barang (id, nama, kategori, harga, stok) VALUES (1, 'Teh Manis', 'Minuman', 5000, 10);
      INSERT INTO transaksi (id, total_harga) VALUES (7, 10000);
      INSERT INTO detail_transaksi (id_transaksi, id_barang, kuantitas, harga_satuan, subtotal)
        VALUES (7, 1, 2, 5000, 10000);
      PRAGMA user_version = 4;
    ''');
    raw.dispose();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final old = await migrated.select(migrated.transaksi).getSingle();
    expect(old.id, 7);
    expect(old.totalHarga, 10000);
    expect(old.subtotal, isNull);
    expect(old.metodePembayaran, isNull);

    final oldDetail = await migrated.getDetailTransaksi(7);
    expect(oldDetail.single.detail.namaBarang, isNull);
    expect(oldDetail.single.nama, 'Teh Manis');

    // Barang boleh dihapus tanpa menghapus detail transaksi lama (FK sudah lepas).
    final barangLama =
        await (migrated.select(migrated.barang)..where((b) => b.id.equals(1)))
            .getSingle();
    await migrated.deleteBarang(barangLama);
    expect(await migrated.getDetailTransaksi(7), hasLength(1));

    // Kolom baru bisa dipakai untuk transaksi baru setelah migrasi.
    final newId = await migrated.simpanTransaksi(
      totalHarga: 5500,
      subtotal: 5000,
      pajak: 500,
      persentasePajak: 10,
      metodePembayaran: 'tunai',
      nominalBayar: 10000,
      kembalian: 4500,
      namaKasir: 'Budi',
      rincianKeranjang: [
        const DetailTransaksiCompanion(
          idBarang: Value(99),
          namaBarang: Value('Produk Baru'),
          kuantitas: Value(1),
          hargaSatuan: Value(5000),
          subtotal: Value(5000),
        ),
      ],
    );
    final saved =
        await (migrated.select(migrated.transaksi)..where((t) => t.id.equals(newId)))
            .getSingle();
    expect(saved.metodePembayaran, 'tunai');
    expect(saved.subtotal, 5000);
    expect(saved.status, 'selesai');
    expect(saved.dibatalkanPada, isNull);
  });

  test('migrasi schema v5 -> v6 mempertahankan data lama dan set status selesai',
      () async {
    final dir = await Directory.systemTemp.createTemp('pos_v5_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'legacy_v5.sqlite'));

    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga INTEGER NOT NULL,
        gambar_path TEXT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        stok_minimal INTEGER NOT NULL DEFAULT 5,
        kelola_stok INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      CREATE TABLE transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        total_harga INTEGER NOT NULL,
        tanggal_transaksi INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        is_synced INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NULL,
        pajak INTEGER NULL,
        persentase_pajak REAL NULL,
        metode_pembayaran TEXT NULL,
        nominal_bayar INTEGER NULL,
        kembalian INTEGER NULL,
        nama_kasir TEXT NULL
      );
      CREATE TABLE detail_transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL REFERENCES transaksi(id),
        id_barang INTEGER NOT NULL,
        nama_barang TEXT NULL,
        kuantitas INTEGER NOT NULL,
        harga_satuan INTEGER NOT NULL,
        subtotal INTEGER NOT NULL
      );
      CREATE TABLE kategori (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL
      );
      CREATE TABLE deleted_barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        barang_id INTEGER NOT NULL,
        deleted_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      INSERT INTO barang (id, nama, kategori, harga, stok) VALUES (1, 'Kopi', 'Minuman', 12000, 8);
      INSERT INTO transaksi (id, total_harga, subtotal, metode_pembayaran, nominal_bayar, kembalian, nama_kasir)
        VALUES (3, 24000, 24000, 'tunai', 30000, 6000, 'Budi');
      INSERT INTO detail_transaksi (id_transaksi, id_barang, nama_barang, kuantitas, harga_satuan, subtotal)
        VALUES (3, 1, 'Kopi', 2, 12000, 24000);
      PRAGMA user_version = 5;
    ''');
    raw.dispose();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final trx = await migrated.getTransaksiById(3);
    expect(trx, isNotNull);
    expect(trx!.status, 'selesai');
    expect(trx.dibatalkanPada, isNull);

    // Batalkan transaksi dengan restock: status berubah, stok +2, riwayat tetap ada.
    final cancelled = await migrated.batalkanTransaksi(3, kembalikanStok: true);
    expect(cancelled, isTrue);

    final afterCancel = await migrated.getTransaksiById(3);
    expect(afterCancel!.status, 'dibatalkan');
    expect(afterCancel.dibatalkanPada, isNotNull);
    expect(await migrated.getDetailTransaksi(3), hasLength(1));

    final barangAfter = await (migrated.select(migrated.barang)
          ..where((b) => b.id.equals(1)))
        .getSingle();
    expect(barangAfter.stok, 10);

    // Pembatalan kedua tidak boleh restock ulang.
    final cancelledAgain =
        await migrated.batalkanTransaksi(3, kembalikanStok: true);
    expect(cancelledAgain, isFalse);
    final barangAgain = await (migrated.select(migrated.barang)
          ..where((b) => b.id.equals(1)))
        .getSingle();
    expect(barangAgain.stok, 10);
  });

  test('migrasi schema v6 -> v7 melakukan backfill syncId, updatedAt, dan outbox delete',
      () async {
    final dir = await Directory.systemTemp.createTemp('pos_v6_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File(p.join(dir.path, 'legacy_v6.sqlite'));

    final raw = sqlite.sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga INTEGER NOT NULL,
        gambar_path TEXT NULL,
        stok INTEGER NOT NULL DEFAULT 0,
        stok_minimal INTEGER NOT NULL DEFAULT 5,
        kelola_stok INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        updated_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      CREATE TABLE transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        total_harga INTEGER NOT NULL,
        tanggal_transaksi INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP)),
        is_synced INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NULL,
        pajak INTEGER NULL,
        persentase_pajak REAL NULL,
        metode_pembayaran TEXT NULL,
        nominal_bayar INTEGER NULL,
        kembalian INTEGER NULL,
        nama_kasir TEXT NULL,
        status TEXT NOT NULL DEFAULT 'selesai',
        dibatalkan_pada INTEGER NULL
      );
      CREATE TABLE detail_transaksi (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL REFERENCES transaksi(id),
        id_barang INTEGER NOT NULL,
        nama_barang TEXT NULL,
        kuantitas INTEGER NOT NULL,
        harga_satuan INTEGER NOT NULL,
        subtotal INTEGER NOT NULL
      );
      CREATE TABLE kategori (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL
      );
      CREATE TABLE deleted_barang (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        barang_id INTEGER NOT NULL,
        deleted_at INTEGER NOT NULL DEFAULT (strftime('%s', CURRENT_TIMESTAMP))
      );
      INSERT INTO kategori (id, nama) VALUES (1, 'Minuman');
      INSERT INTO barang (id, nama, kategori, harga, stok, is_synced)
        VALUES (1, 'Matcha', 'Minuman', 18000, 10, 1);
      INSERT INTO transaksi (id, total_harga, is_synced, status)
        VALUES (5, 36000, 1, 'selesai');
      INSERT INTO detail_transaksi (id_transaksi, id_barang, nama_barang, kuantitas, harga_satuan, subtotal)
        VALUES (5, 1, 'Matcha', 2, 18000, 36000);
      PRAGMA user_version = 6;
    ''');
    raw.dispose();

    final migrated = AppDatabase(NativeDatabase(file));
    addTearDown(migrated.close);

    final uuidPattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );

    final kat = await migrated.getAllKategori();
    expect(kat.single.syncId, matches(uuidPattern));
    expect(kat.single.updatedAt, isNotNull);

    final barangLama =
        await (migrated.select(migrated.barang)..where((b) => b.id.equals(1)))
            .getSingle();
    expect(barangLama.syncId, matches(uuidPattern));
    expect(barangLama.isSynced, isTrue);

    final trxLama = await migrated.getTransaksiById(5);
    expect(trxLama!.syncId, matches(uuidPattern));
    expect(trxLama.updatedAt, isNotNull);

    // Edit barang otomatis menandai isSynced = false.
    await migrated.updateBarang(barangLama.copyWith(harga: 20000));
    final barangUpdated =
        await (migrated.select(migrated.barang)..where((b) => b.id.equals(1)))
            .getSingle();
    expect(barangUpdated.isSynced, isFalse);
    expect(barangUpdated.syncId, barangLama.syncId);

    // Batalkan transaksi menandai transaksi & barang (restock) sebagai unsynced.
    await migrated.markBarangAsSyncedBySyncIds([barangLama.syncId!]);
    final okCancel = await migrated.batalkanTransaksi(5, kembalikanStok: true);
    expect(okCancel, isTrue);
    final trxAfterCancel = await migrated.getTransaksiById(5);
    expect(trxAfterCancel!.isSynced, isFalse);
    final barangAfterRestock =
        await (migrated.select(migrated.barang)..where((b) => b.id.equals(1)))
            .getSingle();
    expect(barangAfterRestock.stok, 12);
    expect(barangAfterRestock.isSynced, isFalse);

    // Hapus barang mencatat syncId pada tabel deleted_barang.
    await migrated.deleteBarang(barangAfterRestock);
    final deleted = await migrated.getDeletedBarangEntries();
    expect(deleted, hasLength(1));
    expect(deleted.single.syncId, barangLama.syncId);
  });
}
