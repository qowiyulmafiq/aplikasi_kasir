import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

@riverpod
class StoreSettingsNotifier extends _$StoreSettingsNotifier {
  SharedPreferences? _prefs;
  Future<void>? _loadFuture;

  @override
  StoreSettings build() {
    _loadFuture = _initPrefs();
    return StoreSettings();
  }

  /// Menunggu pembacaan preferensi selesai lalu mengembalikan pengaturan toko.
  /// Dipakai sebelum mencetak agar header/ukuran kertas tidak memakai default.
  Future<StoreSettings> ensureLoaded() async {
    final pending = _loadFuture;
    if (pending != null) await pending;
    return state;
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    if (_prefs != null) {
      state = StoreSettings(
        namaToko: _prefs!.getString('namaToko') ?? state.namaToko,
        alamat: _prefs!.getString('alamat') ?? state.alamat,
        telepon: _prefs!.getString('telepon') ?? state.telepon,
        pesanFooter: _prefs!.getString('pesanFooter') ?? state.pesanFooter,
        ukuranKertas: _prefs!.getString('ukuranKertas') ?? state.ukuranKertas,
        tampilkanNamaKasir: _prefs!.getBool('tampilkanNamaKasir') ?? state.tampilkanNamaKasir,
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
    state = state.copyWith(
      namaToko: namaToko,
      alamat: alamat,
      telepon: telepon,
      pesanFooter: pesanFooter,
      ukuranKertas: ukuranKertas,
      tampilkanNamaKasir: tampilkanNamaKasir,
    );
    _saveToPrefs(state);
  }

  Future<void> _saveToPrefs(StoreSettings snapshot) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString('namaToko', snapshot.namaToko);
    await prefs.setString('alamat', snapshot.alamat);
    await prefs.setString('telepon', snapshot.telepon);
    await prefs.setString('pesanFooter', snapshot.pesanFooter);
    await prefs.setString('ukuranKertas', snapshot.ukuranKertas);
    await prefs.setBool('tampilkanNamaKasir', snapshot.tampilkanNamaKasir);
  }
}
