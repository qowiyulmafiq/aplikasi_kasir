import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/printer_service_provider.dart';
import 'package:pos_mobile_app/screens/history/history_screen.dart';
import 'package:pos_mobile_app/services/printer/printer_device.dart';
import 'package:pos_mobile_app/services/printer/printer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransport implements PrinterTransport {
  PrinterDevice? sentDevice;
  final List<Uint8List> sentPayloads = [];
  Object? sendError;

  @override
  Future<List<PrinterDevice>> discoverBluetooth() async => const [];

  @override
  Future<List<PrinterDevice>> discoverUsb() async => const [];

  @override
  Future<void> sendBluetooth(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    sentDevice = device;
    sentPayloads.add(bytes);
  }

  @override
  Future<void> sendUsb(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    sentDevice = device;
    sentPayloads.add(bytes);
  }
}

void main() {
  late AppDatabase db;
  late _FakeTransport transport;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    transport = _FakeTransport();
    SharedPreferences.setMockInitialValues({
      'printerType': 'usb',
      'printerAddress': '/dev/bus/usb/001/002',
      'printerName': 'USB Thermal Printer',
      'printerVendorId': 0x0416,
      'printerProductId': 0x5011,
      'namaToko': 'Toko Riwayat',
      'alamat': 'Jl. Lama 2',
      'telepon': '08999',
      'pesanFooter': 'Lama',
      'ukuranKertas': '80mm',
      'tampilkanNamaKasir': true,
    });
  });

  Future<void> finishTest(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  Future<int> seedOldTransaction() async {
    final barangId = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Teh Tarik',
        kategori: 'Minuman',
        harga: 12000,
        stok: const Value(10),
      ),
    );
    return db.simpanTransaksi(
      totalHarga: 24000,
      subtotal: 24000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'qris',
      nominalBayar: 24000,
      kembalian: 0,
      namaKasir: 'Siti',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(barangId),
          namaBarang: const Value('Teh Tarik'),
          kuantitas: const Value(2),
          hargaSatuan: const Value(12000),
          subtotal: const Value(24000),
        ),
      ],
    );
  }

  testWidgets(
      'riwayat Cetak Struk mencetak snapshot walau produk sudah diubah/dihapus',
      (tester) async {
    final trxId = await seedOldTransaction();

    // Ubah lalu hapus barang sumber; snapshot transaksi harus tetap utuh.
    await (db.update(db.barang)..where((b) => b.id.equals(1))).write(
      const BarangCompanion(nama: Value('Nama Baru')),
    );
    final barang = await db.select(db.barang).getSingle();
    await db.deleteBarang(barang);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerServiceProvider.overrideWithValue(
          PrinterService(transport: transport),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#TRX-0001'), findsOneWidget);
    await tester.tap(find.text('#TRX-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Teh Tarik'), findsOneWidget);
    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();

    expect(
        transport.sentDevice,
        const PrinterDevice(
          name: 'USB Thermal Printer',
          address: '/dev/bus/usb/001/002',
          type: PrinterConnectionType.usb,
          vendorId: 0x0416,
          productId: 0x5011,
        ));
    expect(transport.sentPayloads, hasLength(1));
    final printed = latin1.decode(transport.sentPayloads.single);
    expect(printed, contains('TOKO RIWAYAT'));
    expect(printed, contains('#TRX-0001'));
    expect(printed, contains('Kasir: Siti'));
    expect(printed, contains('Teh Tarik'));
    expect(printed, contains('2 x Rp 12.000'));
    expect(printed, contains('QRIS'));
    expect(printed, contains('-' * 48));
    expect(printed, isNot(contains('Nama Baru')));
    expect(find.text('Struk berhasil dicetak.'), findsOneWidget);
    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(trxId, 1);

    await finishTest(tester);
  });

  testWidgets('riwayat Cetak Struk tanpa printer menampilkan error jelas',
      (tester) async {
    await seedOldTransaction();
    SharedPreferences.setMockInitialValues({
      'namaToko': 'Toko Riwayat',
      'ukuranKertas': '58mm',
    });

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerServiceProvider.overrideWithValue(
          PrinterService(transport: transport),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('#TRX-0001'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();

    expect(transport.sentPayloads, isEmpty);
    expect(find.textContaining('Belum ada printer dipilih'), findsOneWidget);

    await finishTest(tester);
  });
}
