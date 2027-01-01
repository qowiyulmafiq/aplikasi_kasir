import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan nilai rahasia (seperti API Token Cloudflare) terenkripsi lewat
/// Android Keystore (AES-256-GCM) melalui MethodChannel native.
///
/// Pada platform non-Android atau lingkungan unit test (ketika channel native
/// tidak terdaftar), fallback otomatis ke [SharedPreferences].
class SecureStorageService {
  static const MethodChannel _channel =
      MethodChannel('aplikasi_kasir/secure_storage');

  const SecureStorageService();

  Future<String?> read(String key) async {
    if (Platform.isAndroid) {
      try {
        return await _channel.invokeMethod<String>('read', {'key': key});
      } on MissingPluginException {
        // Lanjut ke fallback SharedPreferences.
      } on PlatformException {
        return null;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('secure_fallback_$key');
  }

  Future<void> write(String key, String value) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('write', {'key': key, 'value': value});
        return;
      } on MissingPluginException {
        // Lanjut ke fallback SharedPreferences.
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('secure_fallback_$key', value);
  }

  Future<void> delete(String key) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod<void>('delete', {'key': key});
        return;
      } on MissingPluginException {
        // Lanjut ke fallback SharedPreferences.
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('secure_fallback_$key');
  }
}

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return const SecureStorageService();
});
