import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';

part 'system_settings_provider.g.dart';

class SystemSettings {
  final String themeMode; // 'system', 'light', 'dark'
  final String themeColor; // AppThemePreset.id ('navy', 'sage', ...)
  final String posLayoutMode; // 'grid', 'list'
  final bool showItemImage;
  final bool showStockInPos;
  final bool cashierMode;
  final bool cashierModePromptDismissed;
  final DateTime? lastBackupAt;
  final bool isLoaded; // not persisted; true once prefs have been read

  SystemSettings({
    this.themeMode = 'system',
    this.themeColor = 'navy',
    this.posLayoutMode = 'grid',
    this.showItemImage = true,
    this.showStockInPos = false,
    this.cashierMode = false,
    this.cashierModePromptDismissed = false,
    this.lastBackupAt,
    this.isLoaded = false,
  });

  AppThemePreset get themePreset => AppThemePreset.fromId(themeColor);

  ThemeMode get flutterThemeMode {
    switch (themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  SystemSettings copyWith({
    String? themeMode,
    String? themeColor,
    String? posLayoutMode,
    bool? showItemImage,
    bool? showStockInPos,
    bool? cashierMode,
    bool? cashierModePromptDismissed,
    DateTime? lastBackupAt,
    bool? isLoaded,
  }) {
    return SystemSettings(
      themeMode: themeMode ?? this.themeMode,
      themeColor: themeColor ?? this.themeColor,
      posLayoutMode: posLayoutMode ?? this.posLayoutMode,
      showItemImage: showItemImage ?? this.showItemImage,
      showStockInPos: showStockInPos ?? this.showStockInPos,
      cashierMode: cashierMode ?? this.cashierMode,
      cashierModePromptDismissed:
          cashierModePromptDismissed ?? this.cashierModePromptDismissed,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

@riverpod
class SystemSettingsNotifier extends _$SystemSettingsNotifier {
  SharedPreferences? _prefs;

  @override
  SystemSettings build() {
    _initPrefs();
    return SystemSettings();
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    if (_prefs != null) {
      final rawLastBackup = _prefs!.getString('lastBackupAt');
      state = SystemSettings(
        themeMode: _prefs!.getString('themeMode') ?? state.themeMode,
        themeColor: _prefs!.getString('themeColor') ?? state.themeColor,
        posLayoutMode: _prefs!.getString('posLayoutMode') ?? state.posLayoutMode,
        showItemImage: _prefs!.getBool('showItemImage') ?? state.showItemImage,
        showStockInPos:
            _prefs!.getBool('showStockInPos') ?? state.showStockInPos,
        cashierMode: _prefs!.getBool('cashierMode') ?? state.cashierMode,
        cashierModePromptDismissed: _prefs!.getBool('cashierModePromptDismissed') ??
            state.cashierModePromptDismissed,
        lastBackupAt:
            rawLastBackup != null ? DateTime.tryParse(rawLastBackup) : null,
        isLoaded: true,
      );
    } else {
      state = state.copyWith(isLoaded: true);
    }
  }

  void updateSettings({
    String? themeMode,
    String? themeColor,
    String? posLayoutMode,
    bool? showItemImage,
    bool? showStockInPos,
    bool? cashierMode,
    bool? cashierModePromptDismissed,
    DateTime? lastBackupAt,
  }) {
    state = state.copyWith(
      themeMode: themeMode,
      themeColor: themeColor,
      posLayoutMode: posLayoutMode,
      showItemImage: showItemImage,
      showStockInPos: showStockInPos,
      cashierMode: cashierMode,
      cashierModePromptDismissed: cashierModePromptDismissed,
      lastBackupAt: lastBackupAt,
    );
    _saveToPrefs(state);
  }

  Future<void> _saveToPrefs(SystemSettings snapshot) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString('themeMode', snapshot.themeMode);
    await prefs.setString('themeColor', snapshot.themeColor);
    await prefs.setString('posLayoutMode', snapshot.posLayoutMode);
    await prefs.setBool('showItemImage', snapshot.showItemImage);
    await prefs.setBool('showStockInPos', snapshot.showStockInPos);
    await prefs.setBool('cashierMode', snapshot.cashierMode);
    await prefs.setBool(
      'cashierModePromptDismissed',
      snapshot.cashierModePromptDismissed,
    );
    if (snapshot.lastBackupAt != null) {
      await prefs.setString(
        'lastBackupAt',
        snapshot.lastBackupAt!.toIso8601String(),
      );
    }
  }
}
