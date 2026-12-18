import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/store_settings_provider.dart';
import 'package:pos_mobile_app/services/printer/printer_device.dart';
import 'package:pos_mobile_app/services/printer/printer_service.dart';
import 'package:pos_mobile_app/services/printer/receipt_print_service.dart';

class _FakeTransport implements PrinterTransport {
  PrinterDevice? sentDevice;
  Uint8List? sentBytes;
  Object? sendError;

  @override
  Future<List<PrinterDevice>> discoverBluetooth() async => const [];

  @override
  Future<List<PrinterDevice>> discoverUsb() async => const [];

  @override
  Future<void> sendBluetooth(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    sentDevice = device;
    sentBytes = bytes;
  }

  @override
  Future<void> sendUsb(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    sentDevice = device;
    sentBytes = bytes;
  }
}

const _btDevice = PrinterDevice(
  name: 'EPPOS EP58M',
  address: '66:02:BD:06:18:7B',
  type: PrinterConnectionType.bluetooth,
);

void main() {
  late AppDatabase db;
  late _FakeTransport transport;
  late ReceiptPrintService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    transport = _FakeTransport();
    service = ReceiptPrintService(
      db: db,
      printerService: PrinterService(transport: transport),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> seedTransaction() async {
    final barangId = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Kopi Susu',
        kategori: 'Minuman',
        harga: 15000,
        stok: const Value(10),
      ),
    );
    return db.simpanTransaksi(
      totalHarga: 33300,
      subtotal: 30000,
      pajak: 3300,
      persentasePajak: 11,
      metodePembayaran: 'tunai',
      nominalBayar: 50000,
      kembalian: 16700,
      namaKasir: 'Budi',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(barangId),
          namaBarang: const Value('Kopi Susu'),
          kuantitas: const Value(2),
          hargaSatuan: const Value(15000),
          subtotal: const Value(30000),
        ),
      ],
    );
  }

  test('mencetak dari snapshot transaksi + pengaturan toko + printer terpilih',
      () async {
    final trxId = await seedTransaction();
    final store = StoreSettings(
      namaToko: 'Toko Uji',
      alamat: 'Jl. Uji 1',
      telepon: '08123',
      pesanFooter: 'Terima kasih',
      ukuranKertas: '80mm',
      tampilkanNamaKasir: true,
    );

    await service.printTransaction(
      transactionId: trxId,
      printer: _btDevice,
      store: store,
    );

    expect(transport.sentDevice, _btDevice);
    final printed = latin1.decode(transport.sentBytes!);
    expect(printed, contains('TOKO UJI'));
    expect(printed, contains('#TRX-0001'));
    expect(printed, contains('Kasir: Budi'));
    expect(printed, contains('Kopi Susu'));
    expect(printed, contains('2 x Rp 15.000'));
    expect(printed, contains('Pajak (11%)'));
    expect(printed, contains('Tunai'));
    expect(printed, contains('Kembalian'));
    expect(printed, contains('-' * 48)); // 80mm
  });

  test('reprint tetap memakai snapshot walau barang diubah dan dihapus',
      () async {
    final trxId = await seedTransaction();
    final barang = await db.select(db.barang).getSingle();
    await (db.update(db.barang)..where((b) => b.id.equals(barang.id))).write(
      const BarangCompanion(nama: Value('Nama Baru'), harga: Value(99999)),
    );
    final updated = await db.select(db.barang).getSingle();
    await db.deleteBarang(updated);

    await service.printTransaction(
      transactionId: trxId,
      printer: _btDevice,
      store: StoreSettings(namaToko: 'Toko Uji'),
    );

    final printed = latin1.decode(transport.sentBytes!);
    expect(printed, contains('Kopi Susu'));
    expect(printed, contains('2 x Rp 15.000'));
    expect(printed, isNot(contains('Nama Baru')));
    expect(printed, isNot(contains('99.999')));
  });

  test('gagal jelas jika belum ada printer dipilih', () async {
    final trxId = await seedTransaction();

    await expectLater(
      service.printTransaction(
        transactionId: trxId,
        printer: null,
        store: StoreSettings(),
      ),
      throwsA(isA<PrinterException>().having(
        (e) => e.message,
        'message',
        contains('Belum ada printer dipilih'),
      )),
    );
    expect(transport.sentBytes, isNull);
  });

  test('gagal jelas jika transaksi tidak ditemukan', () async {
    await expectLater(
      service.printTransaction(
        transactionId: 404,
        printer: _btDevice,
        store: StoreSettings(),
      ),
      throwsA(isA<PrinterException>().having(
        (e) => e.message,
        'message',
        'Data transaksi tidak ditemukan.',
      )),
    );
    expect(transport.sentBytes, isNull);
  });
}
