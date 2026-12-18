import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/cart_provider.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/printer_service_provider.dart';
import 'package:pos_mobile_app/screens/pos/widgets/cart_bottom_sheet.dart';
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

const _btDevice = PrinterDevice(
  name: 'EPPOS EP58M',
  address: '66:02:BD:06:18:7B',
  type: PrinterConnectionType.bluetooth,
);

BarangData _barang() => BarangData(
      id: 1,
      nama: 'Kopi Susu',
      kategori: 'Minuman',
      harga: 15000,
      stok: 10,
      stokMinimal: 5,
      kelolaStok: true,
      isSynced: true,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  late AppDatabase db;
  late _FakeTransport transport;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    transport = _FakeTransport();
  });

  Future<void> finishTest(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  void setPrefs({bool autoPrint = false, bool withPrinter = true}) {
    SharedPreferences.setMockInitialValues({
      if (withPrinter) ...{
        'printerType': 'bluetooth',
        'printerAddress': _btDevice.address,
        'printerName': _btDevice.name,
      },
      'autoPrintReceipt': autoPrint,
      'namaToko': 'Toko Uji',
      'alamat': 'Jl. Uji 1',
      'telepon': '08123',
      'pesanFooter': 'Terima kasih',
      'ukuranKertas': '58mm',
      'tampilkanNamaKasir': true,
    });
  }

  Future<ProviderContainer> pumpCheckoutHarness(WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerServiceProvider.overrideWithValue(
          PrinterService(transport: transport),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(cartProvider.notifier).addItem(_barang());

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => CartBottomSheet.show(context),
                  child: const Text('Buka Keranjang'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka Keranjang'));
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> completeCashCheckout(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('quickAmount_Uang pas')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Selesaikan Transaksi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets(
      'checkout auto-print mencetak snapshot transaksi ke printer terpilih',
      (tester) async {
    setPrefs(autoPrint: true);
    await pumpCheckoutHarness(tester);
    await completeCashCheckout(tester);

    expect(find.text('Transaksi Berhasil!'), findsOneWidget);
    expect(transport.sentDevice, _btDevice);
    expect(transport.sentPayloads, hasLength(1));
    final printed = latin1.decode(transport.sentPayloads.single);
    expect(printed, contains('TOKO UJI'));
    expect(printed, contains('#TRX-0001'));
    expect(printed, contains('Kopi Susu'));
    expect(printed, contains('1 x Rp 15.000'));
    expect(printed, contains('TOTAL'));
    expect(printed, contains('15.000'));
    expect(find.text('Struk berhasil dicetak.'), findsOneWidget);

    // Cetak Struk di dialog sukses memakai snapshot yang sama.
    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(transport.sentPayloads, hasLength(2));
    expect(latin1.decode(transport.sentPayloads.last), contains('#TRX-0001'));

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Transaksi Berhasil!'), findsNothing);

    await finishTest(tester);
  });

  testWidgets(
      'auto-print off: dialog muncul tanpa mencetak, tombol Cetak Struk mencetak',
      (tester) async {
    setPrefs(autoPrint: false);
    await pumpCheckoutHarness(tester);
    await completeCashCheckout(tester);

    expect(find.text('Transaksi Berhasil!'), findsOneWidget);
    expect(transport.sentPayloads, isEmpty);

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(transport.sentPayloads, hasLength(1));
    expect(latin1.decode(transport.sentPayloads.single), contains('Kopi Susu'));
    expect(find.text('Struk berhasil dicetak.'), findsOneWidget);

    await finishTest(tester);
  });

  testWidgets('tanpa printer: feedback error jelas dan tidak mengirim byte',
      (tester) async {
    setPrefs(autoPrint: true, withPrinter: false);
    await pumpCheckoutHarness(tester);
    await completeCashCheckout(tester);

    expect(find.text('Transaksi Berhasil!'), findsOneWidget);
    expect(transport.sentPayloads, isEmpty);
    expect(find.textContaining('Belum ada printer dipilih'), findsOneWidget);

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(transport.sentPayloads, isEmpty);
    expect(find.textContaining('Belum ada printer dipilih'), findsOneWidget);

    await finishTest(tester);
  });

  testWidgets('error printer ditampilkan di dialog sukses', (tester) async {
    setPrefs(autoPrint: true);
    transport.sendError =
        const PrinterException('Gagal mengirim data ke printer Bluetooth.');
    await pumpCheckoutHarness(tester);
    await completeCashCheckout(tester);

    expect(find.text('Transaksi Berhasil!'), findsOneWidget);
    expect(
        find.text('Gagal mengirim data ke printer Bluetooth.'), findsOneWidget);

    await finishTest(tester);
  });
}
