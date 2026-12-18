import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/providers/printer_settings_provider.dart';
import 'package:pos_mobile_app/services/printer/printer_device.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('selectPrinter menyimpan Bluetooth ke SharedPreferences lalu dimuat ulang',
      () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(printerSettingsNotifierProvider), isNull);

    const device = PrinterDevice(
      name: 'EPPOS EP58M',
      address: '66:02:BD:06:18:7B',
      type: PrinterConnectionType.bluetooth,
    );
    await container
        .read(printerSettingsNotifierProvider.notifier)
        .selectPrinter(device);
    expect(container.read(printerSettingsNotifierProvider), device);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('printerType'), 'bluetooth');
    expect(prefs.getString('printerAddress'), '66:02:BD:06:18:7B');
    expect(prefs.getString('printerName'), 'EPPOS EP58M');
    expect(prefs.getInt('printerVendorId'), isNull);
    expect(prefs.getInt('printerProductId'), isNull);

    // Container baru (mis. setelah aplikasi dibuka ulang) membaca printer tersimpan.
    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    expect(reloaded.read(printerSettingsNotifierProvider), isNull);
    await pumpEventQueue();
    expect(reloaded.read(printerSettingsNotifierProvider), device);
  });

  test('selectPrinter USB menyimpan vendor/product id dan clearPrinter menghapus',
      () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(printerSettingsNotifierProvider.notifier);

    const device = PrinterDevice(
      name: 'USB Thermal Printer',
      address: '/dev/bus/usb/001/002',
      type: PrinterConnectionType.usb,
      vendorId: 0x0416,
      productId: 0x5011,
    );
    await notifier.selectPrinter(device);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('printerType'), 'usb');
    expect(prefs.getString('printerAddress'), '/dev/bus/usb/001/002');
    expect(prefs.getString('printerName'), 'USB Thermal Printer');
    expect(prefs.getInt('printerVendorId'), 0x0416);
    expect(prefs.getInt('printerProductId'), 0x5011);

    await notifier.clearPrinter();
    expect(container.read(printerSettingsNotifierProvider), isNull);
    expect(prefs.getString('printerType'), isNull);
    expect(prefs.getString('printerAddress'), isNull);
    expect(prefs.getString('printerName'), isNull);
    expect(prefs.getInt('printerVendorId'), isNull);
    expect(prefs.getInt('printerProductId'), isNull);
  });

  test('memuat printer USB tersimpan beserta vendor/product id', () async {
    SharedPreferences.setMockInitialValues({
      'printerType': 'usb',
      'printerAddress': '/dev/bus/usb/001/003',
      'printerName': 'USB Printer',
      'printerVendorId': 0x0483,
      'printerProductId': 0x5740,
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(printerSettingsNotifierProvider);
    await pumpEventQueue();

    final loaded = container.read(printerSettingsNotifierProvider);
    expect(loaded, isNotNull);
    expect(loaded!.type, PrinterConnectionType.usb);
    expect(loaded.address, '/dev/bus/usb/001/003');
    expect(loaded.vendorId, 0x0483);
    expect(loaded.productId, 0x5740);
  });
}
