import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../data/database/app_database.dart';
import '../utils/currency_formatter.dart';
import 'product_image_widget.dart';

/// Shared product grid card and sizing spec used across Inventory, POS, and
/// tablet/wide Cashier Mode.
class ProductGridCard extends StatelessWidget {
  static const double maxCrossAxisExtent = 190;
  static const double cardHeight = 204;
  static const double compactCardHeight = 108;
  static const double spacing = AppSpacing.md;
  static const double imageHeight = 100;
  static const double borderRadius = AppRadius.md;

  static SliverGridDelegateWithMaxCrossAxisExtent gridDelegate({
    required bool showImage,
  }) {
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: maxCrossAxisExtent,
      mainAxisExtent: showImage ? cardHeight : compactCardHeight,
      crossAxisSpacing: spacing,
      mainAxisSpacing: spacing,
    );
  }

  final BarangData barang;
  final VoidCallback onTap;
  final bool showImage;
  final bool isSelected;
  final Widget? topLeftOverlay;
  final Widget? topRightOverlay;
  final Widget? categoryTrailing;
  final Widget? priceTrailing;

  const ProductGridCard({
    super.key,
    required this.barang,
    required this.onTap,
    this.showImage = true,
    this.isSelected = false,
    this.topLeftOverlay,
    this.topRightOverlay,
    this.categoryTrailing,
    this.priceTrailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final defaultCardColor = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isSelected ? scheme.primaryContainer : defaultCardColor,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: isSelected ? scheme.primary : scheme.outlineVariant,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
          InkWell(
            onTap: onTap,
            overlayColor: WidgetStatePropertyAll(
              scheme.primary.withValues(alpha: 0.08),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showImage)
                  SizedBox(
                    height: imageHeight,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ProductImageWidget(
                          imagePath: barang.gambarPath,
                          namaBarang: barang.nama,
                          kategori: barang.kategori,
                          width: double.infinity,
                          height: imageHeight,
                          fit: BoxFit.cover,
                        ),
                        if (topLeftOverlay != null)
                          Positioned(
                            top: AppSpacing.sm,
                            left: AppSpacing.sm,
                            child: IgnorePointer(child: topLeftOverlay!),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          barang.nama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: (theme.textTheme.titleSmall ??
                                  const TextStyle(fontSize: 14))
                              .copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                            color: isSelected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                barang.kategori,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: (theme.textTheme.labelSmall ??
                                        const TextStyle(fontSize: 11))
                                    .copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: isSelected
                                      ? scheme.onPrimaryContainer
                                          .withValues(alpha: 0.8)
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            if (categoryTrailing != null) categoryTrailing!,
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  CurrencyFormatter.formatRupiah(barang.harga),
                                  maxLines: 1,
                                  style: AppTypography.tabular(
                                    (theme.textTheme.titleSmall ??
                                            const TextStyle(fontSize: 14))
                                        .copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? scheme.onPrimaryContainer
                                          : scheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (priceTrailing != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              priceTrailing!,
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (topRightOverlay != null)
            Positioned(
              top: AppSpacing.sm,
              right: AppSpacing.sm,
              child: IgnorePointer(child: topRightOverlay!),
            ),
            ],
          ),
        ),
      ),
    );
  }
}

/// High-contrast quantity badge for in-cart product cards.
/// Uses `primary` + `onPrimary` with a `surface` ring and subtle shadow so
/// counts remain crisp over bright product photos in both light and dark modes.
class ProductQtyBadge extends StatelessWidget {
  final int quantity;
  final bool dense;

  const ProductQtyBadge({
    super.key,
    required this.quantity,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: dense ? 2 : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: scheme.surface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.22),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 140),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Text(
          '$quantity',
          key: ValueKey(quantity),
          style: AppTypography.tabular(
            TextStyle(
              color: scheme.onPrimary,
              fontSize: dense ? 10 : 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
