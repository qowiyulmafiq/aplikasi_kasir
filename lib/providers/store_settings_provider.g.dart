// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'store_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$storeSettingsNotifierHash() =>
    r'ac4eea06eb43ca47589914493705d20ef871f111';

/// Mengelola pengaturan toko & struk:
/// - Identitas toko (`namaToko`, `alamat`, `telepon`, `pesanFooter`, `tampilkanNamaKasir`)
///   disimpan di SQLite (`StoreProfiles`) agar ikut backup/restore & sinkron ke Cloudflare D1.
/// - `ukuranKertas` (`58mm`/`80mm`) tetap disimpan di `SharedPreferences` per perangkat.
///
/// Copied from [StoreSettingsNotifier].
@ProviderFor(StoreSettingsNotifier)
final storeSettingsNotifierProvider =
    NotifierProvider<StoreSettingsNotifier, StoreSettings>.internal(
  StoreSettingsNotifier.new,
  name: r'storeSettingsNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$storeSettingsNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$StoreSettingsNotifier = Notifier<StoreSettings>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
