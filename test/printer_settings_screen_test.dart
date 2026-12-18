import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/providers/printer_service_provider.dart';
import 'package:pos_mobile_app/screens/profile/printer_settings_screen.dart';
import 'package:pos_mobile_app/services/printer/printer_device.dart';
import 'package:pos_mobile_app/services/printer/printer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTransport implements PrinterTransport {
  List<PrinterDevice> bluetoothDevices;
  List<PrinterDevice> usbDevices;
  Object? sendError;
  PrinterDevice? printedDevice;
  Uint8List? printedBytes;
  int bluetoothScans = 0;
  int usbScans = 0;

  _FakeTransport({
    this.bluetoothDevices = const [],
    this.usbDevices = const [],
  });

  @override
  Future<List<PrinterDevice>> discoverBluetooth() async {
    bluetoothScans++;
    return bluetoothDevices;
  }

  @override
  Future<List<PrinterDevice>> discoverUsb() async {
    usbScans++;
    return usbDevices;
  }

  @override
  Future<void> sendBluetooth(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    printedDevice = device;
    printedBytes = bytes;
  }

  @override
  Future<void> sendUsb(PrinterDevice device, Uint8List bytes) async {
    if (sendError != null) throw sendError!;
    printedDevice = device;
    printedBytes = bytes;
  }
}

const _btDevice = PrinterDevice(
  name: 'EPPOS EP58M',
  address: '66:02:BD:06:18:7B',
  type: PrinterConnectionType.bluetooth,
);

const _usbDevice = PrinterDevice(
  name: 'USB Thermal Printer',
  address: '/dev/bus/usb/001/002',
  type: PrinterConnectionType.usb,
  vendorId: 0x0416,
  productId: 0x5011,
);

Widget _wrap(_FakeTransport transport) {
  final service = PrinterService(transport: transport);
  return ProviderScope(
    overrides: [printerServiceProvider.overrideWithValue(service)],
    child: const MaterialApp(home: PrinterSettingsScreen()),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('pilih printer Bluetooth lalu Tes Cetak mengirim byte struk',
      (tester) async {
    final transport = _FakeTransport(bluetoothDevices: const [_btDevice]);
    await tester.pumpWidget(_wrap(transport));
    await tester.pumpAndSettle();

    expect(find.textContaining('Belum ada printer dipilih'), findsOneWidget);

    await tester.tap(find.text('Cari Printer Bluetooth'));
    await tester.pumpAndSettle();
    expect(transport.bluetoothScans, 1);
    expect(find.text('EPPOS EP58M'), findsOneWidget);

    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    expect(find.text('Tes Cetak'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('printerAddress'), '66:02:BD:06:18:7B');

    await tester.tap(find.text('Tes Cetak'));
    await tester.pumpAndSettle();

    expect(transport.printedDevice, _btDevice);
    final printed = latin1.decode(transport.printedBytes!);
    expect(printed, contains('TES CETAK BERHASIL'));
    expect(printed, contains('TOKO KOPI BERKAH'));
    expect(find.text('Perintah cetak tes berhasil dikirim ke printer.'),
        findsOneWidget);
  });

  testWidgets('printer USB bisa dipilih dan error cetak ditampilkan',
      (tester) async {
    final transport = _FakeTransport(usbDevices: const [_usbDevice]);
    await tester.pumpWidget(_wrap(transport));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cari Printer USB'));
    await tester.pumpAndSettle();
    expect(transport.usbScans, 1);
    expect(find.text('USB Thermal Printer'), findsOneWidget);
    expect(find.text('USB • 0416:5011'), findsOneWidget);

    await tester.ensureVisible(find.text('Pilih'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    transport.sendError =
        const PrinterException('Gagal mengirim data ke printer USB.');
    await tester.ensureVisible(find.text('Tes Cetak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tes Cetak'));
    await tester.pumpAndSettle();

    expect(transport.printedDevice, isNull);
    expect(find.text('Gagal mengirim data ke printer USB.'), findsOneWidget);
    expect(find.text('Tes Cetak'), findsOneWidget);
  });
}
