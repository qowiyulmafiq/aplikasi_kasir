import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/cashier_breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/operational_settings_provider.dart';
import '../../../utils/cart_helpers.dart';
import '../../../utils/currency_formatter.dart';
import '../../../utils/dialog_helper.dart';
import '../../pos/widgets/cart_bottom_sheet.dart';

/// Order pane for Cashier Mode & tablet POS split-view.
///
/// The line list owns its scroll while the totals and Pay button stay pinned
/// at the bottom, so the panes scroll independently and Pay never scrolls
/// off-screen. Pay reuses the existing cart/payment sheet/dialog.
class CashierOrderPane extends ConsumerWidget {
  const CashierOrderPane({super.key});

  void _showPaymentSheet(BuildContext context) {
    CartBottomSheet.show(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final paneSurface =
        isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;
    final footerSurface =
        isDark ? scheme.surfaceContainer : scheme.surfaceContainerLow;

    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);
    final opSettings = ref.watch(operationalSettingsNotifierProvider);

    final subtotal = cartNotifier.subtotal;
    final taxAmount = cartNotifier.getTaxAmount(opSettings);
    final grandTotal = cartNotifier.getGrandTotal(opSettings);
    final itemCount = cart.fold<int>(0, (sum, item) => sum + item.kuantitas);

    return ColoredBox(
      color: paneSurface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.shopping_bag_outlined,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pesanan ($itemCount)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tabular(
                      (theme.textTheme.titleSmall ??
                              const TextStyle(fontSize: 14))
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Kosongkan Pesanan',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: cart.isEmpty
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.4)
                        : scheme.error,
                  ),
                  onPressed: cart.isEmpty
                      ? null
                      : () => DialogHelper.showDeleteConfirm(
                            context: context,
                            title: 'Kosongkan Pesanan',
                            itemName: 'semua item di pesanan',
                            onConfirm: cartNotifier.clearCart,
                          ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: cart.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.shopping_cart_outlined,
                              size: 24,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Belum ada item',
                            textAlign: TextAlign.center,
                            style: (theme.textTheme.titleSmall ??
                                    const TextStyle(fontSize: 14))
                                .copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Ketuk produk untuk menambah pesanan',
                            textAlign: TextAlign.center,
                            style: (theme.textTheme.bodySmall ??
                                    const TextStyle(fontSize: 12))
                                .copyWith(
                              height: 1.35,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    key: const ValueKey('cashierOrderList'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    itemCount: cart.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = cart[index];
                      return _OrderLine(
                        item: item,
                        onDecrease: () {
                          HapticFeedback.selectionClick();
                          cartNotifier.decreaseItem(item.barang);
                        },
                        onIncrease: () =>
                            addBarangToCart(context, ref, item.barang),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Container(
            color: footerSurface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TotalRow(label: 'Subtotal', amount: subtotal),
                    if (opSettings.enableTax)
                      _TotalRow(
                        label:
                            'Pajak (${opSettings.taxPercentage.toStringAsFixed(opSettings.taxPercentage.truncateToDouble() == opSettings.taxPercentage ? 0 : 1)}%)',
                        amount: taxAmount,
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    _TotalRow(
                      label: 'Total',
                      amount: grandTotal,
                      isTotal: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: CashierBreakpoints.primaryActionHeight,
                      child: FilledButton(
                        onPressed: cart.isEmpty
                            ? null
                            : () => _showPaymentSheet(context),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Bayar Sekarang',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderLine extends StatelessWidget {
  final CartItem item;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  const _OrderLine({
    required this.item,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.barang.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (theme.textTheme.bodyMedium ??
                          const TextStyle(fontSize: 13))
                      .copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                width: 88,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.formatRupiah(item.subtotal),
                    maxLines: 1,
                    style: AppTypography.tabular(
                      (theme.textTheme.bodyMedium ??
                              const TextStyle(fontSize: 13))
                          .copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: item.kuantitas > 1
                    ? Text(
                        '${item.kuantitas} x ${CurrencyFormatter.formatRupiah(item.barang.harga)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabular(
                          TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(width: AppSpacing.sm),
              _QtyStepper(
                quantity: item.kuantitas,
                onDecrease: onDecrease,
                onIncrease: onIncrease,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  const _QtyStepper({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: Icons.remove,
            color: scheme.error,
            onTap: onDecrease,
          ),
          SizedBox(
            width: 32,
            child: Center(
              child: Text(
                '$quantity',
                style: AppTypography.tabular(
                  const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add,
            color: scheme.primary,
            onTap: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StepperButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final int amount;
  final bool isTotal;

  const _TotalRow({
    required this.label,
    required this.amount,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTotal ? 2 : 1),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isTotal ? 14 : 12,
                fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
                color: isTotal ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: isTotal ? 128 : 112,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: isTotal
                  ? AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: Text(
                        CurrencyFormatter.formatRupiah(amount),
                        key: ValueKey(amount),
                        maxLines: 1,
                        style: AppTypography.tabular(
                          TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    )
                  : Text(
                      CurrencyFormatter.formatRupiah(amount),
                      maxLines: 1,
                      style: AppTypography.tabular(
                        TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
