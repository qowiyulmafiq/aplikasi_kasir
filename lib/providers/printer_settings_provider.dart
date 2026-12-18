import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/printer/printer_device.dart';

part 'printer_settings_provider.g.dart';

/// Printer yang dipilih pengguna (disimpan di SharedPreferences).
@Riverpod(keepAlive: true)
class PrinterSettingsNotifier extends _$PrinterSettingsNotifier {
  static const _keyType = 'printerType';
  static const _keyAddress = 'printerAddress';
  static const _keyName = 'printerName';
  static const _keyVendorId = 'printerVendorId';
  static const _keyProductId = 'printerProductId';

  SharedPreferences? _prefs;
  Future<void>? _loadFuture;

  @override
  PrinterDevice? build() {
    _loadFuture = _load();
    return null;
  }

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Menunggu pembacaan preferensi selesai lalu mengembalikan printer terpilih.
  /// Dipakai sebelum mencetak agar tidak salah membaca state awal `null`.
  Future<PrinterDevice?> ensureLoaded() async {
    final pending = _loadFuture;
    if (pending != null) await pending;
    return state;
  }

  Future<void> _load() async {
    final prefs = await _ensurePrefs();
    // Jangan timpa pilihan yang dibuat pengguna sebelum pembacaan selesai.
    if (state != null) return;

    final typeName = prefs.getString(_keyType);
    final address = prefs.getString(_keyAddress);
    if (typeName == null || address == null || address.trim().isEmpty) return;

    final type = PrinterConnectionType.values.firstWhere(
      (item) => item.name == typeName,
      orElse: () => PrinterConnectionType.bluetooth,
    );
    state = PrinterDevice(
      name: prefs.getString(_keyName) ?? 'Printer',
      address: address,
      type: type,
      vendorId: prefs.getInt(_keyVendorId),
      productId: prefs.getInt(_keyProductId),
    );
  }

  Future<void> selectPrinter(PrinterDevice device) async {
    state = device;
    final prefs = await _ensurePrefs();
    await prefs.setString(_keyType, device.type.name);
    await prefs.setString(_keyAddress, device.address);
    await prefs.setString(_keyName, device.name);
    if (device.vendorId != null) {
      await prefs.setInt(_keyVendorId, device.vendorId!);
    } else {
      await prefs.remove(_keyVendorId);
    }
    if (device.productId != null) {
      await prefs.setInt(_keyProductId, device.productId!);
    } else {
      await prefs.remove(_keyProductId);
    }
  }

  Future<void> clearPrinter() async {
    state = null;
    final prefs = await _ensurePrefs();
    for (final key in [
      _keyType,
      _keyAddress,
      _keyName,
      _keyVendorId,
      _keyProductId,
    ]) {
      await prefs.remove(key);
    }
  }
}
