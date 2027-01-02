import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import 'database_provider.dart';

part 'store_settings_provider.g.dart';

class StoreSettings {
  final String namaToko;
  final String alamat;
  final String telepon;
  final String pesanFooter;
  final String ukuranKertas;
  final bool tampilkanNamaKasir;

  StoreSettings({
    this.namaToko = 'Toko Kopi Berkah',
    this.alamat = 'Jl. Merdeka No. 45',
    this.telepon = '0812-3456-7890',
    this.pesanFooter = 'Terima kasih atas kunjungan Anda!',
    this.ukuranKertas = '58mm',
    this.tampilkanNamaKasir = true,
  });

  StoreSettings copyWith({
    String? namaToko,
    String? alamat,
    String? telepon,
    String? pesanFooter,
    String? ukuranKertas,
    bool? tampilkanNamaKasir,
  }) {
    return StoreSettings(
      namaToko: namaToko ?? this.namaToko,
      alamat: alamat ?? this.alamat,
      telepon: telepon ?? this.telepon,
      pesanFooter: pesanFooter ?? this.pesanFooter,
      ukuranKertas: ukuranKertas ?? this.ukuranKertas,
      tampilkanNamaKasir: tampilkanNamaKasir ?? this.tampilkanNamaKasir,
    );
  }
}

/// Mengelola pengaturan toko & struk:
/// - Identitas toko (`namaToko`, `alamat`, `telepon`, `pesanFooter`, `tampilkanNamaKasir`)
///   disimpan di SQLite (`StoreProfiles`) agar ikut backup/restore & sinkron ke Cloudflare D1.
/// - `ukuranKertas` (`58mm`/`80mm`) tetap disimpan di `SharedPreferences` per perangkat.
@Riverpod(keepAlive: true)
class StoreSettingsNotifier extends _$StoreSettingsNotifier {
  SharedPreferences? _prefs;
  Future<void>? _loadFuture;
  StreamSubscription<StoreProfile?>? _dbSubscription;
  bool _hasLocalProfileMutation = false;
  bool _hasLocalPaperMutation = false;
  bool _disposed = false;

  @override
  StoreSettings build() {
    _disposed = false;
    _hasLocalProfileMutation = false;
    _hasLocalPaperMutation = false;
    _dbSubscription?.cancel();
    _dbSubscription = null;

    final db = ref.watch(appDatabaseProvider);
    ref.onDispose(() {
      _disposed = true;
      _dbSubscription?.cancel();
      _dbSubscription = null;
    });

    _loadFuture = _init(db);
    return StoreSettings();
  }

  /// Menunggu pembacaan awal selesai lalu mengembalikan pengaturan toko.
  /// Dipakai sebelum mencetak agar header/ukuran kertas tidak memakai default.
  Future<StoreSettings> ensureLoaded() async {
    final pending = _loadFuture;
    if (pending != null) await pending;
    return state;
  }

  Future<void> _init(AppDatabase db) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (_disposed) return;

    final savedPaper = prefs.getString('ukuranKertas');
    if (!_hasLocalPaperMutation && savedPaper != null) {
      state = state.copyWith(ukuranKertas: savedPaper);
    }

    StoreProfile? dbRow;
    var dbAvailable = true;
    try {
      dbRow = await db.getStoreProfile();
    } catch (_) {
      // Fallback aman untuk environment test widget tanpa native SQLite/path_provider.
      dbAvailable = false;
    }
    if (_disposed) return;

    if (dbAvailable) {
      if (dbRow != null) {
        if (!_hasLocalProfileMutation) {
          state = state.copyWith(
            namaToko: dbRow.namaToko,
            alamat: dbRow.alamat,
            telepon: dbRow.telepon,
            pesanFooter: dbRow.pesanFooter,
            tampilkanNamaKasir: dbRow.tampilkanNamaKasir,
          );
        }
      } else {
        // Migrasi otomatis satu kali dari SharedPreferences lama ke SQLite
        // hanya jika pengguna memang pernah menyimpan data toko sebelumnya.
        // Perangkat baru (fresh install) dibiarkan kosong di DB agar pull dari D1
        // tidak tertimpa nilai default lokal.
        final hasLegacyPrefs = prefs.containsKey('namaToko') ||
            prefs.containsKey('alamat') ||
            prefs.containsKey('telepon') ||
            prefs.containsKey('pesanFooter') ||
            prefs.containsKey('tampilkanNamaKasir');
        if (hasLegacyPrefs && !_hasLocalProfileMutation) {
          final migrated = state.copyWith(
            namaToko: prefs.getString('namaToko') ?? state.namaToko,
            alamat: prefs.getString('alamat') ?? state.alamat,
            telepon: prefs.getString('telepon') ?? state.telepon,
            pesanFooter: prefs.getString('pesanFooter') ?? state.pesanFooter,
            tampilkanNamaKasir:
                prefs.getBool('tampilkanNamaKasir') ?? state.tampilkanNamaKasir,
          );
          state = migrated;
          try {
            await db.upsertStoreProfile(
              namaToko: migrated.namaToko,
              alamat: migrated.alamat,
              telepon: migrated.telepon,
              pesanFooter: migrated.pesanFooter,
              tampilkanNamaKasir: migrated.tampilkanNamaKasir,
              isSynced: false,
            );
          } catch (_) {}
        }
      }

      if (_disposed) return;
      _dbSubscription = db.watchStoreProfile().listen((row) {
        if (_disposed || row == null) return;
        state = state.copyWith(
          namaToko: row.namaToko,
          alamat: row.alamat,
          telepon: row.telepon,
          pesanFooter: row.pesanFooter,
          tampilkanNamaKasir: row.tampilkanNamaKasir,
        );
      });
    } else if (!_hasLocalProfileMutation) {
      state = state.copyWith(
        namaToko: prefs.getString('namaToko') ?? state.namaToko,
        alamat: prefs.getString('alamat') ?? state.alamat,
        telepon: prefs.getString('telepon') ?? state.telepon,
        pesanFooter: prefs.getString('pesanFooter') ?? state.pesanFooter,
        tampilkanNamaKasir:
            prefs.getBool('tampilkanNamaKasir') ?? state.tampilkanNamaKasir,
      );
    }
  }

  void updateSettings({
    String? namaToko,
    String? alamat,
    String? telepon,
    String? pesanFooter,
    String? ukuranKertas,
    bool? tampilkanNamaKasir,
  }) {
    final profileChanged = namaToko != null ||
        alamat != null ||
        telepon != null ||
        pesanFooter != null ||
        tampilkanNamaKasir != null;
    final paperChanged = ukuranKertas != null;

    if (profileChanged) _hasLocalProfileMutation = true;
    if (paperChanged) _hasLocalPaperMutation = true;

    final next = state.copyWith(
      namaToko: namaToko,
      alamat: alamat,
      telepon: telepon,
      pesanFooter: pesanFooter,
      ukuranKertas: ukuranKertas,
      tampilkanNamaKasir: tampilkanNamaKasir,
    );
    state = next;

    if (paperChanged) {
      _savePaperToPrefs(next.ukuranKertas);
    }
    if (profileChanged) {
      _saveProfile(next);
    }
  }

  Future<void> _savePaperToPrefs(String ukuranKertas) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString('ukuranKertas', ukuranKertas);
  }

  Future<void> _saveProfile(StoreSettings snapshot) async {
    try {
      final db = ref.read(appDatabaseProvider);
      await db.upsertStoreProfile(
        namaToko: snapshot.namaToko,
        alamat: snapshot.alamat,
        telepon: snapshot.telepon,
        pesanFooter: snapshot.pesanFooter,
        tampilkanNamaKasir: snapshot.tampilkanNamaKasir,
        isSynced: false,
      );
    } catch (_) {
      // Abaikan error native SQLite pada environment test widget tanpa DB override.
    }
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString('namaToko', snapshot.namaToko);
    await prefs.setString('alamat', snapshot.alamat);
    await prefs.setString('telepon', snapshot.telepon);
    await prefs.setString('pesanFooter', snapshot.pesanFooter);
    await prefs.setBool('tampilkanNamaKasir', snapshot.tampilkanNamaKasir);
  }
}
