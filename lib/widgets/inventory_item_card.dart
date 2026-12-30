import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../data/database/app_database.dart';
import '../providers/operational_settings_provider.dart';
import '../utils/currency_formatter.dart';
import 'product_grid_card.dart';
import 'product_image_widget.dart';

class InventoryItemCard extends ConsumerWidget {
  final BarangData barang;
  final VoidCallback onTap;
  final bool isGridMode;
  final bool showImage;

  const InventoryItemCard({
    super.key,
    required this.barang,
    required this.onTap,
    this.isGridMode = true,
    this.showImage = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isGridMode) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final cardSurface = theme.brightness == Brightness.dark
          ? scheme.surfaceContainerLow
          : scheme.surfaceContainerLowest;

      return Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardSurface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (showImage)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: ProductImageWidget(
                        imagePath: barang.gambarPath,
                        namaBarang: barang.nama,
                        kategori: barang.kategori,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                if (showImage) const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        barang.nama,
                        style: (theme.textTheme.titleSmall ??
                                const TextStyle(fontSize: 14))
                            .copyWith(fontWeight: FontWeight.w700),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        barang.kategori,
                        style: (theme.textTheme.labelSmall ??
                                const TextStyle(fontSize: 11))
                            .copyWith(color: scheme.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _buildStockBadge(context, ref, barang),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  CurrencyFormatter.formatRupiah(barang.harga),
                  style: AppTypography.tabular(
                    (theme.textTheme.titleSmall ??
                            const TextStyle(fontSize: 14))
                        .copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final stockBadge = _buildStockBadge(context, ref, barang);
    return ProductGridCard(
      barang: barang,
      onTap: onTap,
      showImage: showImage,
      topLeftOverlay: showImage ? stockBadge : null,
      categoryTrailing: !showImage ? stockBadge : null,
    );
  }

  Widget _buildStockBadge(
    BuildContext context,
    WidgetRef ref,
    BarangData barang,
  ) {
    final opSettings = ref.watch(operationalSettingsNotifierProvider);
    if (!opSettings.enableStockManagement) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);

    final Color bg;
    final Color fg;
    final Color border;
    final String text;

    if (barang.stok <= 0) {
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
      border = scheme.error.withValues(alpha: 0.4);
      text = 'Stok: 0';
    } else if (barang.stok <= barang.stokMinimal) {
      bg = semantic.warningContainer;
      fg = semantic.onWarningContainer;
      border = semantic.warning.withValues(alpha: 0.4);
      text = 'Stok: ${barang.stok}';
    } else {
      bg = semantic.successContainer;
      fg = semantic.onSuccessContainer;
      border = semantic.success.withValues(alpha: 0.4);
      text = 'Stok: ${barang.stok}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: AppTypography.tabular(
          TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
