// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'printer_settings_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$printerSettingsNotifierHash() =>
    r'c5c9fdae227ac1a21d4802b2414fc37c72e2f4b4';

/// Printer yang dipilih pengguna (disimpan di SharedPreferences).
///
/// Copied from [PrinterSettingsNotifier].
@ProviderFor(PrinterSettingsNotifier)
final printerSettingsNotifierProvider =
    NotifierProvider<PrinterSettingsNotifier, PrinterDevice?>.internal(
  PrinterSettingsNotifier.new,
  name: r'printerSettingsNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$printerSettingsNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$PrinterSettingsNotifier = Notifier<PrinterDevice?>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
