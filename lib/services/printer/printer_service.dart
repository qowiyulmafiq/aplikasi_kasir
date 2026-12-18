import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'printer_device.dart';

/// Batas akses platform untuk printer. Dipisah agar [PrinterService] bisa
/// diuji tanpa plugin asli (Bluetooth plugin & MethodChannel USB).
abstract class PrinterTransport {
  Future<List<PrinterDevice>> discoverBluetooth();
  Future<List<PrinterDevice>> discoverUsb();
  Future<void> sendBluetooth(PrinterDevice device, Uint8List bytes);
  Future<void> sendUsb(PrinterDevice device, Uint8List bytes);
}

class PrinterService {
  PrinterService({PrinterTransport? transport})
      : _transport = transport ?? PlatformPrinterTransport();

  final PrinterTransport _transport;

  Future<List<PrinterDevice>> discoverBluetooth() =>
      _transport.discoverBluetooth();

  Future<List<PrinterDevice>> discoverUsb() => _transport.discoverUsb();

  Future<void> printBytes(PrinterDevice device, List<int> bytes) {
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    switch (device.type) {
      case PrinterConnectionType.bluetooth:
        return _transport.sendBluetooth(device, data);
      case PrinterConnectionType.usb:
        return _transport.sendUsb(device, data);
    }
  }
}

/// Akses Bluetooth yang dipakai [PlatformPrinterTransport]. Dibungkus agar
/// alur izin, timeout, retry, dan serialisasi bisa diuji tanpa plugin asli.
abstract class PrinterBluetoothClient {
  Future<bool> get isPermissionGranted;
  Future<bool> get bluetoothEnabled;
  Future<bool> connect(String macAddress);
  Future<bool> writeBytes(List<int> bytes);
  Future<void> disconnect();
}

class PluginPrinterBluetoothClient implements PrinterBluetoothClient {
  const PluginPrinterBluetoothClient({WriteBytesCallback? writeBytes})
      : _writeBytes = writeBytes;

  final WriteBytesCallback? _writeBytes;

  @override
  Future<bool> get isPermissionGranted =>
      PrintBluetoothThermal.isPermissionBluetoothGranted;

  @override
  Future<bool> get bluetoothEnabled => PrintBluetoothThermal.bluetoothEnabled;

  @override
  Future<bool> connect(String macAddress) =>
      PrintBluetoothThermal.connect(macPrinterAddress: macAddress);

  @override
  Future<bool> writeBytes(List<int> bytes) {
    // Plugin Android 1.2.5 melakukan `call.arguments as? List<Int>`. Uint8List
    // dikodekan StandardMessageCodec sebagai byte[] sehingga cast itu null
    // dan writeBytes langsung mengembalikan false. Kirim List<int> biasa.
    final payload = List<int>.from(bytes);
    return (_writeBytes ?? PrintBluetoothThermal.writeBytes)(payload);
  }

  @override
  Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
  }
}

typedef WriteBytesCallback = Future<bool> Function(List<int> bytes);

/// Implementasi nyata: Bluetooth Classic (SPP) lewat print_bluetooth_thermal,
/// USB OTG lewat MethodChannel ke MainActivity (UsbManager + bulkTransfer).
class PlatformPrinterTransport implements PrinterTransport {
  PlatformPrinterTransport({
    PrinterBluetoothClient? bluetoothClient,
    Duration connectTimeout = const Duration(seconds: 12),
    Duration writeTimeout = const Duration(seconds: 10),
    Duration disconnectTimeout = const Duration(seconds: 2),
    Duration reconnectDelay = const Duration(milliseconds: 400),
  })  : _bluetooth = bluetoothClient ?? const PluginPrinterBluetoothClient(),
        _connectTimeout = connectTimeout,
        _writeTimeout = writeTimeout,
        _disconnectTimeout = disconnectTimeout,
        _reconnectDelay = reconnectDelay;

  static const MethodChannel _usbChannel =
      MethodChannel('aplikasi_kasir/usb_printer');

  final PrinterBluetoothClient _bluetooth;
  final Duration _connectTimeout;
  final Duration _writeTimeout;
  final Duration _disconnectTimeout;
  final Duration _reconnectDelay;

  String? _connectedBluetoothMac;
  Future<void> _bluetoothQueue = Future<void>.value();

  /// Menjalankan operasi Bluetooth satu per satu karena plugin hanya punya satu
  /// socket global; dua pencetakan bersamaan bisa saling memutus koneksi.
  Future<void> _runBluetoothExclusive(Future<void> Function() task) {
    final result = _bluetoothQueue.then((_) => task());
    _bluetoothQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  Future<List<PrinterDevice>> _pairedBluetooth() async {
    final paired = await PrintBluetoothThermal.pairedBluetooths;
    return paired
        .where((device) => device.macAdress.trim().isNotEmpty)
        .map((device) {
          final nama = device.name.trim();
          return PrinterDevice(
            name: nama.isEmpty ? 'Printer Bluetooth' : nama,
            address: device.macAdress,
            type: PrinterConnectionType.bluetooth,
          );
        })
        .toList();
  }

  @override
  Future<List<PrinterDevice>> discoverBluetooth() async {
    try {
      // Di Android 12+, method ini sekaligus meminta izin BLUETOOTH_CONNECT
      // dan BLUETOOTH_SCAN kepada pengguna.
      final granted = await _bluetooth.isPermissionGranted;
      debugPrint('[Printer] discover: permission granted=$granted');
      if (!granted) {
        throw const PrinterException(
          'Izin Bluetooth diperlukan. Izinkan akses Bluetooth saat diminta, lalu coba lagi.',
        );
      }
      final enabled = await _bluetooth.bluetoothEnabled;
      debugPrint('[Printer] discover: bluetooth enabled=$enabled');
      if (!enabled) {
        throw const PrinterException(
          'Bluetooth mati. Aktifkan Bluetooth di pengaturan HP terlebih dahulu.',
        );
      }
      return await _pairedBluetooth();
    } on PrinterException {
      rethrow;
    } on MissingPluginException {
      throw const PrinterException(
        'Fitur printer Bluetooth tidak tersedia di perangkat ini.',
      );
    } on PlatformException catch (e) {
      debugPrint('[Printer] discover platform error: ${e.code} ${e.message}');
      throw PrinterException(
        e.message ?? 'Gagal mencari printer Bluetooth.',
      );
    }
  }

  @override
  Future<List<PrinterDevice>> discoverUsb() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _usbChannel.invokeMethod<List<dynamic>>('listDevices');
      if (raw == null) return const [];
      return raw.whereType<Map<dynamic, dynamic>>().map((item) {
        final deviceName = item['deviceName'] as String? ?? '';
        final label = (item['label'] as String? ?? '').trim();
        return PrinterDevice(
          name: label.isEmpty ? 'Printer USB' : label,
          address: deviceName,
          type: PrinterConnectionType.usb,
          vendorId: item['vendorId'] as int?,
          productId: item['productId'] as int?,
        );
      }).where((device) => device.address.isNotEmpty).toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException catch (e) {
      throw PrinterException(
        e.message ?? 'Gagal membaca daftar printer USB.',
      );
    }
  }

  @override
  Future<void> sendBluetooth(PrinterDevice device, Uint8List bytes) {
    return _runBluetoothExclusive(() => _sendBluetooth(device, bytes));
  }

  Future<void> _sendBluetooth(PrinterDevice device, Uint8List bytes) async {
    final mac = device.address;
    final stopwatch = Stopwatch()..start();
    try {
      final granted = await _bluetooth.isPermissionGranted;
      debugPrint('[Printer] print: permission granted=$granted');
      if (!granted) {
        throw const PrinterException(
          'Izin Bluetooth diperlukan untuk mencetak. Izinkan akses Bluetooth '
          'saat diminta, lalu coba lagi.',
        );
      }
      final enabled = await _bluetooth.bluetoothEnabled;
      debugPrint('[Printer] print: bluetooth enabled=$enabled');
      if (!enabled) {
        throw const PrinterException(
          'Bluetooth mati. Aktifkan Bluetooth di pengaturan HP terlebih dahulu.',
        );
      }

      // Cache hanya penanda koneksi terakhir; validasi sesungguhnya dilakukan
      // lewat hasil writeBytes. Plugin tidak punya cek status pasif (method
      // connectionStatus menulis byte spasi ke printer), jadi sengaja tidak
      // dipanggil sebelum mengirim struk.
      final alreadyConnected = _connectedBluetoothMac == mac;
      if (!alreadyConnected) {
        _connectedBluetoothMac = null;
        final connected = await _connect(mac);
        if (!connected) {
          debugPrint('[Printer] connect($mac) returned false');
          throw PrinterException(
            'Gagal terhubung ke printer Bluetooth "${device.name}". '
            'Pastikan printer menyala, sudah dipasangkan, dan tidak sedang '
            'terhubung ke aplikasi lain.',
          );
        }
        _connectedBluetoothMac = mac;
      } else {
        debugPrint('[Printer] reusing cached connection for $mac');
      }

      debugPrint('[Printer] writing ${bytes.length} bytes to $mac');
      var written = await _write(bytes);
      if (!written) {
        debugPrint(
          '[Printer] writeBytes returned false; reconnecting and retrying once',
        );
        await _safeDisconnect();
        _connectedBluetoothMac = null;
        await Future<void>.delayed(_reconnectDelay);

        final reconnected = await _connect(mac);
        if (!reconnected) {
          debugPrint('[Printer] reconnect($mac) returned false');
          throw PrinterException(
            'Koneksi ke printer Bluetooth "${device.name}" terputus dan gagal '
            'tersambung kembali. Pastikan printer menyala lalu coba lagi.',
          );
        }
        _connectedBluetoothMac = mac;
        written = await _write(bytes);
      }

      if (!written) {
        await _safeDisconnect();
        _connectedBluetoothMac = null;
        debugPrint('[Printer] writeBytes failed after retry for $mac');
        throw PrinterException(
          'Gagal mengirim data ke printer Bluetooth "${device.name}". '
          'Periksa kertas, daya printer, dan pastikan tidak ada aplikasi lain '
          'yang sedang memakai printer.',
        );
      }

      debugPrint(
        '[Printer] sent ${bytes.length} bytes to $mac '
        'in ${stopwatch.elapsedMilliseconds}ms',
      );
    } on PrinterException {
      rethrow;
    } on TimeoutException catch (e) {
      await _safeDisconnect();
      _connectedBluetoothMac = null;
      debugPrint('[Printer] timeout for $mac: $e');
      throw PrinterException(
        'Printer Bluetooth "${device.name}" tidak merespons (timeout). '
        'Pastikan printer menyala, dekat dengan HP, dan tidak sedang dipakai '
        'aplikasi lain, lalu coba lagi.',
      );
    } on MissingPluginException {
      _connectedBluetoothMac = null;
      throw const PrinterException(
        'Fitur printer Bluetooth tidak tersedia di perangkat ini.',
      );
    } on PlatformException catch (e) {
      await _safeDisconnect();
      _connectedBluetoothMac = null;
      debugPrint(
        '[Printer] platform error for $mac: ${e.code} ${e.message}',
      );
      throw PrinterException(
        e.message ?? 'Gagal mencetak lewat Bluetooth.',
      );
    } catch (e) {
      await _safeDisconnect();
      _connectedBluetoothMac = null;
      debugPrint('[Printer] unexpected error for $mac: $e');
      throw PrinterException('Gagal mencetak lewat Bluetooth: $e');
    }
  }

  Future<bool> _connect(String mac) async {
    final stopwatch = Stopwatch()..start();
    final connected =
        await _bluetooth.connect(mac).timeout(_connectTimeout);
    debugPrint(
      '[Printer] connect($mac)=$connected in ${stopwatch.elapsedMilliseconds}ms',
    );
    return connected;
  }

  Future<bool> _write(Uint8List bytes) async {
    final stopwatch = Stopwatch()..start();
    final written =
        await _bluetooth.writeBytes(bytes).timeout(_writeTimeout);
    debugPrint(
      '[Printer] writeBytes=${written ? 'true' : 'false'} '
      '(${bytes.length} bytes) in ${stopwatch.elapsedMilliseconds}ms',
    );
    return written;
  }

  Future<void> _safeDisconnect() async {
    try {
      await _bluetooth.disconnect().timeout(_disconnectTimeout);
    } catch (e) {
      debugPrint('[Printer] disconnect error ignored: $e');
    }
  }

  @override
  Future<void> sendUsb(PrinterDevice device, Uint8List bytes) async {
    if (!Platform.isAndroid) {
      throw const PrinterException(
        'Printer USB hanya didukung di perangkat Android.',
      );
    }
    try {
      await _usbChannel.invokeMethod('writeBytes', {
        'deviceName': device.address,
        'bytes': bytes,
      });
    } on MissingPluginException {
      throw const PrinterException(
        'Fitur printer USB tidak tersedia di perangkat ini.',
      );
    } on PlatformException catch (e) {
      throw PrinterException(
        e.message ?? 'Gagal mencetak lewat USB.',
      );
    }
  }
}
