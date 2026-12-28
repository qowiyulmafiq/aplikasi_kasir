import 'package:flutter/material.dart';

import '../data/database/app_database.dart';
import '../utils/currency_formatter.dart';
import 'product_image_widget.dart';

/// Shared product grid card and sizing spec used across Inventory, POS, and
/// tablet/wide Cashier Mode.
class ProductGridCard extends StatelessWidget {
  static const double maxCrossAxisExtent = 190;
  static const double cardHeight = 204;
  static const double compactCardHeight = 108;
  static const double spacing = 12;
  static const double imageHeight = 100;
  static const double borderRadius = 12;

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
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: isSelected ? scheme.primaryContainer : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: BorderSide(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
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
                          width: double.infinity,
                          height: imageHeight,
                          fit: BoxFit.cover,
                        ),
                        if (topLeftOverlay != null)
                          Positioned(
                            top: 6,
                            left: 6,
                            child: IgnorePointer(child: topLeftOverlay!),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          barang.nama,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                barang.kategori,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurfaceVariant,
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
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            if (priceTrailing != null) ...[
                              const SizedBox(width: 4),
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
              top: 8,
              right: 8,
              child: IgnorePointer(child: topRightOverlay!),
            ),
        ],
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
        horizontal: dense ? 6 : 8,
        vertical: dense ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.surface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        '$quantity',
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: dense ? 10 : 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
