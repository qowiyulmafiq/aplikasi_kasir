import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/database/app_database.dart';
import '../providers/cart_provider.dart';
import '../providers/inventory_provider.dart';
import '../providers/operational_settings_provider.dart';

/// Adds [barang] once to the cart while enforcing the operational stock rule.
///
/// Shared by the normal POS, Cashier Mode, and CartBottomSheet so every entry
/// point enforces the exact same stock guard against the freshest product data.
/// Returns `true` when the item was added.
bool addBarangToCart(BuildContext context, WidgetRef ref, BarangData barang) {
  final latestInventory = ref.exists(inventoryProvider)
      ? ref.read(inventoryProvider).valueOrNull
      : null;
  var freshBarang = barang;
  if (latestInventory != null) {
    for (final item in latestInventory) {
      if (item.id == barang.id) {
        freshBarang = item;
        break;
      }
    }
  }

  final cart = ref.read(cartProvider);
  final quantityInCart = cart
      .where((item) => item.barang.id == freshBarang.id)
      .fold(0, (sum, item) => sum + item.kuantitas);
  final opSettings = ref.read(operationalSettingsNotifierProvider);

  if (opSettings.enableStockManagement &&
      freshBarang.kelolaStok &&
      !opSettings.allowZeroStockSales &&
      (quantityInCart + 1) > freshBarang.stok) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Stok "${freshBarang.nama}" tidak mencukupi! (Sisa: ${freshBarang.stok})',
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 2),
      ),
    );
    return false;
  }

  ref.read(cartProvider.notifier).addItem(freshBarang);
  HapticFeedback.selectionClick();
  return true;
}
