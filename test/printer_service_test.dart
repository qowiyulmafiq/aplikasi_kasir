import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/services/printer/printer_device.dart';
import 'package:pos_mobile_app/services/printer/printer_service.dart';

class _FakeTransport implements PrinterTransport {
  List<PrinterDevice> bluetooth = const [];
  List<PrinterDevice> usb = const [];
  PrinterDevice? sentDevice;
  Uint8List? sentBytes;
  Object? sendError;

  @override
  Future<List<PrinterDevice>> discoverBluetooth() async => bluetooth;

  @override
  Future<List<PrinterDevice>> discoverUsb() async => usb;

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

void main() {
  test('discover meneruskan daftar perangkat dari transport', () async {
    const bt = PrinterDevice(
      name: 'EPPOS EP58M',
      address: '66:02:BD:06:18:7B',
      type: PrinterConnectionType.bluetooth,
    );
    const usb = PrinterDevice(
      name: 'USB Printer',
      address: '/dev/bus/usb/001/002',
      type: PrinterConnectionType.usb,
      vendorId: 0x0416,
      productId: 0x5011,
    );
    final transport = _FakeTransport()
      ..bluetooth = const [bt]
      ..usb = const [usb];
    final service = PrinterService(transport: transport);

    expect(await service.discoverBluetooth(), [bt]);
    expect(await service.discoverUsb(), [usb]);
  });

  test('printBytes mengirim byte ke Bluetooth dan USB sesuai tipe', () async {
    final transport = _FakeTransport();
    final service = PrinterService(transport: transport);
    const bt = PrinterDevice(
      name: 'EPPOS EP58M',
      address: '66:02:BD:06:18:7B',
      type: PrinterConnectionType.bluetooth,
    );
    const usb = PrinterDevice(
      name: 'USB Printer',
      address: '/dev/bus/usb/001/002',
      type: PrinterConnectionType.usb,
    );

    await service.printBytes(bt, [0x1B, 0x40, 0x41]);
    expect(transport.sentDevice, bt);
    expect(transport.sentBytes, Uint8List.fromList([0x1B, 0x40, 0x41]));

    await service.printBytes(usb, Uint8List.fromList([0x42]));
    expect(transport.sentDevice, usb);
    expect(transport.sentBytes, Uint8List.fromList([0x42]));
  });

  test('error PrinterException dari transport diteruskan ke pemanggil', () async {
    final transport = _FakeTransport()
      ..sendError = const PrinterException('Printer tidak merespons.');
    final service = PrinterService(transport: transport);
    const bt = PrinterDevice(
      name: 'EPPOS EP58M',
      address: '66:02:BD:06:18:7B',
      type: PrinterConnectionType.bluetooth,
    );

    await expectLater(
      service.printBytes(bt, [1, 2, 3]),
      throwsA(isA<PrinterException>().having(
        (e) => e.message,
        'message',
        'Printer tidak merespons.',
      )),
    );
  });

  group('PlatformPrinterTransport Bluetooth', () {
    const device = PrinterDevice(
      name: 'EPPOS EP58M',
      address: '66:02:BD:06:18:7B',
      type: PrinterConnectionType.bluetooth,
    );

    PlatformPrinterTransport buildTransport(
      _FakeBluetoothClient client, {
      Duration timeout = const Duration(milliseconds: 50),
    }) {
      return PlatformPrinterTransport(
        bluetoothClient: client,
        connectTimeout: timeout,
        writeTimeout: timeout,
        disconnectTimeout: timeout,
        reconnectDelay: Duration.zero,
      );
    }

    test('menolak dengan pesan izin jelas jika izin Bluetooth belum ada',
        () async {
      final client = _FakeBluetoothClient()..permission = false;
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('Izin Bluetooth diperlukan'),
        )),
      );
      expect(client.connectCalls, 0);
      expect(client.writeCalls, 0);
    });

    test('menolak dengan pesan jelas jika Bluetooth mati', () async {
      final client = _FakeBluetoothClient()..enabled = false;
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('Bluetooth mati'),
        )),
      );
      expect(client.connectCalls, 0);
    });

    test('connect false menghasilkan pesan koneksi, tanpa write', () async {
      final client = _FakeBluetoothClient()..connectResult = false;
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('Gagal terhubung'),
        )),
      );
      expect(client.connectCalls, 1);
      expect(client.writeCalls, 0);
    });

    test('connect yang menggantung berakhir timeout dan disconnect', () async {
      final client = _FakeBluetoothClient()
        ..connectCompleter = Completer<bool>();
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('timeout'),
        )),
      );
      expect(client.writeCalls, 0);
      expect(client.disconnectCalls, greaterThanOrEqualTo(1));
    });

    test('write yang menggantung berakhir timeout dan disconnect', () async {
      final client = _FakeBluetoothClient()
        ..writeCompleter = Completer<bool>();
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('timeout'),
        )),
      );
      expect(client.connectCalls, 1);
      expect(client.disconnectCalls, greaterThanOrEqualTo(1));
    });

    test('write false: disconnect, reconnect sekali, lalu kirim ulang',
        () async {
      final client = _FakeBluetoothClient()
        ..writeResults.addAll([false, true]);
      final transport = buildTransport(client);

      await transport.sendBluetooth(
        device,
        Uint8List.fromList([0x1B, 0x40]),
      );

      expect(client.connectCalls, 2);
      expect(client.writeCalls, 2);
      expect(client.disconnectCalls, 1);
      expect(client.writes, [
        [0x1B, 0x40],
        [0x1B, 0x40],
      ]);
    });

    test('write tetap false setelah reconnect menghasilkan pesan jelas',
        () async {
      final client = _FakeBluetoothClient()
        ..writeResults.addAll([false, false]);
      final transport = buildTransport(client);

      await expectLater(
        transport.sendBluetooth(device, Uint8List.fromList([1])),
        throwsA(isA<PrinterException>().having(
          (e) => e.message,
          'message',
          contains('Gagal mengirim data'),
        )),
      );
      expect(client.connectCalls, 2);
      expect(client.writeCalls, 2);
    });

    test('koneksi yang sama dipakai ulang dan operasi diserialisasi',
        () async {
      final client = _FakeBluetoothClient();
      final gate = Completer<bool>();
      client.writeCompleter = gate;
      final transport = buildTransport(client);

      final first = transport.sendBluetooth(device, Uint8List.fromList([1]));
      await Future<void>.delayed(Duration.zero);
      final second = transport.sendBluetooth(device, Uint8List.fromList([2]));
      await Future<void>.delayed(Duration.zero);

      // Tugas kedua belum boleh mulai sebelum tugas pertama selesai.
      expect(client.connectCalls, 1);
      expect(client.writeCalls, 1);
      expect(client.writes, [
        [1],
      ]);

      client.writeCompleter = null;
      gate.complete(true);
      await Future.wait([first, second]);

      expect(client.connectCalls, 1);
      expect(client.writeCalls, 2);
      expect(client.writes, [
        [1],
        [2],
      ]);
    });
  });

  test('writeBytes mengirim List<int> biasa, bukan Uint8List, lewat codec',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('test/printer_plugin_writebytes');
    Object? received;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call.arguments;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final payload = Uint8List.fromList(
      [0x1B, 0x40, 0x54, 0x45, 0x53, 0x54, 0x0A, 0x0A],
    );

    // Kontrol: Uint8List dikodekan sebagai typed data (Android byte[]), yang
    // membuat `call.arguments as? List<Int>` di plugin 1.2.5 bernilai null.
    await channel.invokeMethod<bool>('writebytes', payload);
    expect(received, isA<Uint8List>());

    // Klien produksi harus mengirim List<int> biasa (Android ArrayList).
    received = null;
    final client = PluginPrinterBluetoothClient(
      writeBytes: (bytes) async =>
          await channel.invokeMethod<bool>('writebytes', bytes) ?? false,
    );
    expect(await client.writeBytes(payload), isTrue);
    expect(received, isNot(isA<Uint8List>()));
    expect(received, isA<List<Object?>>());
    expect(received, payload);
  });
}

class _FakeBluetoothClient implements PrinterBluetoothClient {
  bool permission = true;
  bool enabled = true;
  bool connectResult = true;
  bool writeResult = true;
  final List<bool> connectResults = [];
  final List<bool> writeResults = [];
  Completer<bool>? connectCompleter;
  Completer<bool>? writeCompleter;

  int connectCalls = 0;
  int writeCalls = 0;
  int disconnectCalls = 0;
  final List<List<int>> writes = [];

  @override
  Future<bool> get isPermissionGranted async => permission;

  @override
  Future<bool> get bluetoothEnabled async => enabled;

  @override
  Future<bool> connect(String macAddress) {
    connectCalls++;
    final pending = connectCompleter;
    if (pending != null) return pending.future;
    if (connectResults.isNotEmpty) return Future.value(connectResults.removeAt(0));
    return Future.value(connectResult);
  }

  @override
  Future<bool> writeBytes(List<int> bytes) {
    writeCalls++;
    writes.add(List<int>.from(bytes));
    final pending = writeCompleter;
    if (pending != null) return pending.future;
    if (writeResults.isNotEmpty) return Future.value(writeResults.removeAt(0));
    return Future.value(writeResult);
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
  }
}
