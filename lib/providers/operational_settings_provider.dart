import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'operational_settings_provider.g.dart';

class OperationalSettings {
  final bool enableTax;
  final double taxPercentage;
  final bool enableStockManagement;
  final bool allowZeroStockSales;
  final bool autoPrintReceipt;

  OperationalSettings({
    this.enableTax = false,
    this.taxPercentage = 11.0,
    this.enableStockManagement = true,
    this.allowZeroStockSales = true,
    this.autoPrintReceipt = false,
  });

  OperationalSettings copyWith({
    bool? enableTax,
    double? taxPercentage,
    bool? enableStockManagement,
    bool? allowZeroStockSales,
    bool? autoPrintReceipt,
  }) {
    return OperationalSettings(
      enableTax: enableTax ?? this.enableTax,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      enableStockManagement:
          enableStockManagement ?? this.enableStockManagement,
      allowZeroStockSales: allowZeroStockSales ?? this.allowZeroStockSales,
      autoPrintReceipt: autoPrintReceipt ?? this.autoPrintReceipt,
    );
  }
}

@Riverpod(keepAlive: true)
class OperationalSettingsNotifier extends _$OperationalSettingsNotifier {
  SharedPreferences? _prefs;
  bool _hasLocalMutation = false;

  @override
  OperationalSettings build() {
    _initPrefs();
    return OperationalSettings();
  }

  Future<void> _initPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    if (_hasLocalMutation) return;
    state = OperationalSettings(
      enableTax: prefs.getBool('enableTax') ?? state.enableTax,
      taxPercentage: prefs.getDouble('taxPercentage') ?? state.taxPercentage,
      enableStockManagement:
          prefs.getBool('enableStockManagement') ?? state.enableStockManagement,
      allowZeroStockSales:
          prefs.getBool('allowZeroStockSales') ?? state.allowZeroStockSales,
      autoPrintReceipt:
          prefs.getBool('autoPrintReceipt') ?? state.autoPrintReceipt,
    );
  }

  void updateSettings({
    bool? enableTax,
    double? taxPercentage,
    bool? enableStockManagement,
    bool? allowZeroStockSales,
    bool? autoPrintReceipt,
  }) {
    _hasLocalMutation = true;
    state = state.copyWith(
      enableTax: enableTax,
      taxPercentage: taxPercentage,
      enableStockManagement: enableStockManagement,
      allowZeroStockSales: allowZeroStockSales,
      autoPrintReceipt: autoPrintReceipt,
    );
    _saveToPrefs(state);
  }

  Future<void> _saveToPrefs(OperationalSettings snapshot) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool('enableTax', snapshot.enableTax);
    await prefs.setDouble('taxPercentage', snapshot.taxPercentage);
    await prefs.setBool(
        'enableStockManagement', snapshot.enableStockManagement);
    await prefs.setBool('allowZeroStockSales', snapshot.allowZeroStockSales);
    await prefs.setBool('autoPrintReceipt', snapshot.autoPrintReceipt);
  }
}
