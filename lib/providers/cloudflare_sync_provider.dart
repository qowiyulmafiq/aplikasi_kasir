import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/cloudflare_sync_service.dart';
import '../services/secure_storage_service.dart';
import '../utils/date_formatter.dart';
import 'database_provider.dart';

final cloudflareSyncServiceProvider = Provider<CloudflareSyncService>((ref) {
  return const CloudflareSyncService();
});

class CloudflareSyncState {
  final String workerUrl;
  final String apiToken;
  final String storeId;
  final String? lastSyncCursor;
  final String? lastSyncTime;
  final bool isSyncing;
  final bool isTesting;
  final String? lastError;
  final String? lastMessage;

  const CloudflareSyncState({
    this.workerUrl = '',
    this.apiToken = '',
    this.storeId = 'default',
    this.lastSyncCursor,
    this.lastSyncTime,
    this.isSyncing = false,
    this.isTesting = false,
    this.lastError,
    this.lastMessage,
  });

  bool get isConfigured =>
      workerUrl.trim().isNotEmpty && apiToken.trim().isNotEmpty;

  bool get isBusy => isSyncing || isTesting;

  CloudflareSyncState copyWith({
    String? workerUrl,
    String? apiToken,
    String? storeId,
    String? lastSyncCursor,
    bool clearCursor = false,
    String? lastSyncTime,
    bool clearLastSyncTime = false,
    bool? isSyncing,
    bool? isTesting,
    String? lastError,
    String? lastMessage,
  }) {
    return CloudflareSyncState(
      workerUrl: workerUrl ?? this.workerUrl,
      apiToken: apiToken ?? this.apiToken,
      storeId: storeId ?? this.storeId,
      lastSyncCursor:
          clearCursor ? null : (lastSyncCursor ?? this.lastSyncCursor),
      lastSyncTime:
          clearLastSyncTime ? null : (lastSyncTime ?? this.lastSyncTime),
      isSyncing: isSyncing ?? this.isSyncing,
      isTesting: isTesting ?? this.isTesting,
      lastError: lastError,
      lastMessage: lastMessage,
    );
  }
}

class CloudflareSyncNotifier extends StateNotifier<CloudflareSyncState> {
  static const _kWorkerUrl = 'cloudflare_worker_url';
  static const _kApiToken = 'cloudflare_api_token';
  static const _kStoreId = 'cloudflare_store_id';
  static const _kLastSyncCursor = 'cloudflare_last_sync_cursor';
  static const _kLastSyncTime = 'cloudflare_last_sync_time';

  final Ref _ref;
  SharedPreferences? _prefs;
  bool _hasLocalMutation = false;

  CloudflareSyncNotifier(this._ref) : super(const CloudflareSyncState()) {
    _load();
  }

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> _load() async {
    final prefs = await _ensurePrefs();
    final secureStorage = _ref.read(secureStorageServiceProvider);

    var token = await secureStorage.read(_kApiToken) ?? '';
    // Migrasi otomatis token plaintext lama dari SharedPreferences ke penyimpanan terenkripsi.
    if (token.isEmpty) {
      final legacyPlain = prefs.getString(_kApiToken) ?? '';
      if (legacyPlain.isNotEmpty) {
        token = legacyPlain;
        await secureStorage.write(_kApiToken, legacyPlain);
        await prefs.remove(_kApiToken);
      }
    }

    if (!mounted || _hasLocalMutation) return;
    state = state.copyWith(
      workerUrl: prefs.getString(_kWorkerUrl) ?? '',
      apiToken: token,
      storeId: prefs.getString(_kStoreId) ?? 'default',
      lastSyncCursor: prefs.getString(_kLastSyncCursor),
      lastSyncTime: prefs.getString(_kLastSyncTime),
    );
  }

  /// Menyimpan konfigurasi Cloudflare Worker.
  /// Jika URL Worker atau Store ID berubah ke target baru, cursor delta sync
  /// dan status `isSynced` lokal otomatis di-reset agar database baru terisi utuh.
  Future<void> saveConfig({
    required String workerUrl,
    required String apiToken,
    String storeId = 'default',
  }) async {
    _hasLocalMutation = true;
    final cleanUrl = workerUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final cleanToken = apiToken.trim();
    final cleanStore = storeId.trim().isEmpty ? 'default' : storeId.trim();

    final prefs = await _ensurePrefs();
    final prevUrl = state.workerUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final prevStore =
        state.storeId.trim().isEmpty ? 'default' : state.storeId.trim();
    final targetChanged = (prevUrl.isNotEmpty && prevUrl != cleanUrl) ||
        (prevUrl.isNotEmpty && prevStore != cleanStore);

    await prefs.setString(_kWorkerUrl, cleanUrl);
    await prefs.remove(_kApiToken); // Pastikan tidak tersimpan plaintext.
    await _ref.read(secureStorageServiceProvider).write(_kApiToken, cleanToken);
    await prefs.setString(_kStoreId, cleanStore);

    if (targetChanged) {
      await prefs.remove(_kLastSyncCursor);
      await prefs.remove(_kLastSyncTime);
      await _ref.read(appDatabaseProvider).resetAllSyncFlags();
    }

    if (!mounted) return;
    state = state.copyWith(
      workerUrl: cleanUrl,
      apiToken: cleanToken,
      storeId: cleanStore,
      clearCursor: targetChanged,
      clearLastSyncTime: targetChanged,
      lastError: null,
      lastMessage: targetChanged
          ? 'Konfigurasi diperbarui. Sinkronisasi berikutnya akan memuat ulang penuh.'
          : null,
    );
  }

  /// Menghapus konfigurasi Cloudflare (berguna saat ingin beralih akun/database).
  Future<void> clearConfig() async {
    _hasLocalMutation = true;
    final prefs = await _ensurePrefs();
    await prefs.remove(_kWorkerUrl);
    await prefs.remove(_kApiToken);
    await _ref.read(secureStorageServiceProvider).delete(_kApiToken);
    await prefs.remove(_kStoreId);
    await prefs.remove(_kLastSyncCursor);
    await prefs.remove(_kLastSyncTime);
    await _ref.read(appDatabaseProvider).resetAllSyncFlags();

    if (!mounted) return;
    state = const CloudflareSyncState();
  }

  Future<CloudflareSyncResult> testConnection({
    String? workerUrl,
    String? apiToken,
  }) async {
    if (state.isBusy) {
      return const CloudflareSyncResult(
        success: false,
        message: 'Proses sinkronisasi sedang berjalan.',
      );
    }

    final urlToTest = workerUrl ?? state.workerUrl;
    final tokenToTest = apiToken ?? state.apiToken;

    state = state.copyWith(isTesting: true, lastError: null, lastMessage: null);
    final service = _ref.read(cloudflareSyncServiceProvider);
    final result = await service.testConnection(
      workerUrl: urlToTest,
      apiToken: tokenToTest,
    );

    if (!mounted) return result;
    state = state.copyWith(
      isTesting: false,
      lastError: result.success ? null : result.message,
      lastMessage: result.success ? result.message : null,
    );
    return result;
  }

  Future<CloudflareSyncResult> syncNow() async {
    if (state.isBusy) {
      return const CloudflareSyncResult(
        success: false,
        message: 'Sinkronisasi sedang berjalan.',
      );
    }
    if (!state.isConfigured) {
      const msg = 'URL Worker dan API Token Cloudflare belum diatur.';
      state = state.copyWith(lastError: msg);
      return const CloudflareSyncResult(success: false, message: msg);
    }

    state = state.copyWith(isSyncing: true, lastError: null, lastMessage: null);

    final db = _ref.read(appDatabaseProvider);
    final service = _ref.read(cloudflareSyncServiceProvider);
    final result = await service.performSync(
      workerUrl: state.workerUrl,
      apiToken: state.apiToken,
      storeId: state.storeId,
      db: db,
      lastSyncCursor: state.lastSyncCursor,
    );

    if (!mounted) return result;

    if (result.success) {
      final nowLabel = DateFormatter.formatDateTimeId(DateTime.now());
      final prefs = await _ensurePrefs();
      if (result.serverTime != null && result.serverTime!.isNotEmpty) {
        await prefs.setString(_kLastSyncCursor, result.serverTime!);
      }
      await prefs.setString(_kLastSyncTime, nowLabel);

      if (!mounted) return result;
      state = state.copyWith(
        isSyncing: false,
        lastSyncCursor: result.serverTime ?? state.lastSyncCursor,
        lastSyncTime: nowLabel,
        lastMessage: result.message,
        lastError: null,
      );
    } else {
      state = state.copyWith(
        isSyncing: false,
        lastError: result.message,
        lastMessage: null,
      );
    }

    return result;
  }
}

final cloudflareSyncProvider =
    StateNotifierProvider<CloudflareSyncNotifier, CloudflareSyncState>((ref) {
  return CloudflareSyncNotifier(ref);
});
