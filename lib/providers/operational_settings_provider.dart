import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'operational_settings_provider.g.dart';

class OperationalSettings {
  final bool enableTax;
  final double taxPercentage;
  final bool enableDiscount;
  final bool enableStockManagement;
  final bool allowZeroStockSales;
  final bool autoPrintReceipt;
  final bool showGrossProfit;

  OperationalSettings({
    this.enableTax = false,
    this.taxPercentage = 11.0,
    this.enableDiscount = true,
    this.enableStockManagement = true,
    this.allowZeroStockSales = true,
    this.autoPrintReceipt = false,
    this.showGrossProfit = true,
  });

  OperationalSettings copyWith({
    bool? enableTax,
    double? taxPercentage,
    bool? enableDiscount,
    bool? enableStockManagement,
    bool? allowZeroStockSales,
    bool? autoPrintReceipt,
    bool? showGrossProfit,
  }) {
    return OperationalSettings(
      enableTax: enableTax ?? this.enableTax,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      enableDiscount: enableDiscount ?? this.enableDiscount,
      enableStockManagement:
          enableStockManagement ?? this.enableStockManagement,
      allowZeroStockSales: allowZeroStockSales ?? this.allowZeroStockSales,
      autoPrintReceipt: autoPrintReceipt ?? this.autoPrintReceipt,
      showGrossProfit: showGrossProfit ?? this.showGrossProfit,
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
      enableDiscount:
          prefs.getBool('enableDiscount') ?? state.enableDiscount,
      enableStockManagement:
          prefs.getBool('enableStockManagement') ?? state.enableStockManagement,
      allowZeroStockSales:
          prefs.getBool('allowZeroStockSales') ?? state.allowZeroStockSales,
      autoPrintReceipt:
          prefs.getBool('autoPrintReceipt') ?? state.autoPrintReceipt,
      showGrossProfit:
          prefs.getBool('showGrossProfit') ?? state.showGrossProfit,
    );
  }

  void updateSettings({
    bool? enableTax,
    double? taxPercentage,
    bool? enableDiscount,
    bool? enableStockManagement,
    bool? allowZeroStockSales,
    bool? autoPrintReceipt,
    bool? showGrossProfit,
  }) {
    _hasLocalMutation = true;
    state = state.copyWith(
      enableTax: enableTax,
      taxPercentage: taxPercentage,
      enableDiscount: enableDiscount,
      enableStockManagement: enableStockManagement,
      allowZeroStockSales: allowZeroStockSales,
      autoPrintReceipt: autoPrintReceipt,
      showGrossProfit: showGrossProfit,
    );
    _saveToPrefs(state);
  }

  Future<void> _saveToPrefs(OperationalSettings snapshot) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool('enableTax', snapshot.enableTax);
    await prefs.setDouble('taxPercentage', snapshot.taxPercentage);
    await prefs.setBool('enableDiscount', snapshot.enableDiscount);
    await prefs.setBool(
        'enableStockManagement', snapshot.enableStockManagement);
    await prefs.setBool('allowZeroStockSales', snapshot.allowZeroStockSales);
    await prefs.setBool('autoPrintReceipt', snapshot.autoPrintReceipt);
    await prefs.setBool('showGrossProfit', snapshot.showGrossProfit);
  }
}
