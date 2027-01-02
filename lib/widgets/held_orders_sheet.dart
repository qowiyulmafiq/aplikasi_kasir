import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/layout/cashier_breakpoints.dart';
import '../core/theme/app_theme.dart';
import '../providers/cart_provider.dart';
import '../providers/held_orders_provider.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

class HeldOrdersSheet extends ConsumerWidget {
  final bool isDialog;

  const HeldOrdersSheet({super.key, this.isDialog = false});

  static Future<void> show(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDialog = size.width >= kTabletBreakpoint;

    if (isDialog) {
      return showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpacing.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: size.height * 0.8,
            ),
            child: const HeldOrdersSheet(isDialog: true),
          ),
        ),
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.8),
        child: const HeldOrdersSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(heldOrdersProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final surface = theme.brightness == Brightness.dark
        ? (isDialog ? scheme.surfaceContainer : scheme.surfaceContainerLow)
        : scheme.surfaceContainerLowest;

    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        side: isDialog ? BorderSide(color: scheme.outlineVariant) : BorderSide.none,
        borderRadius: isDialog
            ? BorderRadius.circular(AppRadius.lg)
            : const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isDialog)
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: AppSpacing.md),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Icon(Icons.pause_circle_outline, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pesanan Ditahan (${orders.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (orders.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text('Tidak ada pesanan yang sedang ditahan.'),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      title: Text(
                        order.label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${order.totalItems} item · ${CurrencyFormatter.formatRupiah(order.subtotal)}\n'
                        '${DateFormatter.formatDateTimeId(order.createdAt)}',
                        style: AppTypography.tabular(theme.textTheme.bodySmall),
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Hapus antrean',
                            icon: Icon(Icons.delete_outline, color: scheme.error),
                            onPressed: () => ref
                                .read(heldOrdersProvider.notifier)
                                .removeOrder(order.id),
                          ),
                          FilledButton.tonal(
                            onPressed: () {
                              final currentCart = ref.read(cartProvider);
                              if (currentCart.isNotEmpty) {
                                // Parkir keranjang aktif otomatis supaya tidak hilang.
                                ref
                                    .read(heldOrdersProvider.notifier)
                                    .holdCart(currentCart);
                              }
                              final taken = ref
                                  .read(heldOrdersProvider.notifier)
                                  .takeOrder(order.id);
                              if (taken != null) {
                                ref
                                    .read(cartProvider.notifier)
                                    .replaceCart(
                                      taken.items
                                          .map((e) => e.toCartItem())
                                          .toList(),
                                    );
                              }
                              Navigator.of(context).pop();
                            },
                            child: const Text('Lanjut'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
