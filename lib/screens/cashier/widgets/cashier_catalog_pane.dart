import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/cashier_breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/inventory_provider.dart';
import '../../../providers/operational_settings_provider.dart';
import '../../../providers/system_settings_provider.dart';
import '../../../utils/cart_helpers.dart';
import '../../../utils/currency_formatter.dart';
import '../../../widgets/app_choice_chip.dart';
import '../../../widgets/category_quick_picker_sheet.dart';
import '../../../widgets/product_grid_card.dart';
import '../../../widgets/product_image_widget.dart';

/// Catalog (search + chips + product grid) for Cashier Mode.
///
/// The header stays a single compact row (search, filter, category chips) so
/// it remains under 25% of a 360dp-tall landscape screen. Non-split layouts
/// use a compact horizontal list on phones and a responsive card grid from
/// 600dp upward; split-view layouts keep a bounded horizontal card grid.
class CashierCatalogPane extends ConsumerStatefulWidget {
  final CashierLayout layout;

  const CashierCatalogPane({super.key, required this.layout});

  @override
  ConsumerState<CashierCatalogPane> createState() => _CashierCatalogPaneState();
}

class _CashierCatalogPaneState extends ConsumerState<CashierCatalogPane> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(posSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(posSearchQueryProvider.notifier).state = '';
  }

  void _openFilterSheet(BuildContext context) {
    CategoryQuickPickerSheet.show(
      context: context,
      selectedCategory: ref.read(posSelectedCategoryProvider),
      onCategorySelected: (cat) {
        ref.read(posSelectedCategoryProvider.notifier).state = cat;
      },
      selectedSort: ref.read(posSortOptionProvider),
      onSortSelected: (sort) {
        ref.read(posSortOptionProvider.notifier).state = sort;
      },
    );
  }

  int _quantityInCart(List<CartItem> cart, BarangData barang) {
    return cart
        .where((item) => item.barang.id == barang.id)
        .fold(0, (sum, item) => sum + item.kuantitas);
  }

  @override
  Widget build(BuildContext context) {
    final layout = widget.layout;
    final scheme = Theme.of(context).colorScheme;
    final inventoryState = ref.watch(filteredPosCatalogProvider);
    final searchQuery = ref.watch(posSearchQueryProvider);
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }
    final selectedCategory = ref.watch(posSelectedCategoryProvider);
    final categories = ref.watch(categoryNamesProvider);
    final systemSettings = ref.watch(systemSettingsNotifierProvider);
    final showItemImage = systemSettings.showItemImage;
    final showStockInPos = systemSettings.showStockInPos;
    final opSettings = ref.watch(operationalSettingsNotifierProvider);
    final cart = ref.watch(cartProvider);

    return Column(
      children: [
        Padding(
          key: const ValueKey('cashierCatalogHeader'),
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
          child: SizedBox(
            height: 48,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Leave the exit button and its gaps out of the flexible row,
                // then cap the search + filter group so it does not stretch
                // awkwardly across a wide tablet catalog.
                final flexibleWidth =
                    (constraints.maxWidth - 60.0).clamp(0.0, double.infinity);
                final searchBlockWidth =
                    (flexibleWidth * 0.52).clamp(0.0, 340.0).toDouble();

                return Row(
                  children: [
                    IconButton(
                      tooltip: 'Keluar Mode Kasir',
                      icon: const Icon(Icons.close_fullscreen),
                      onPressed: () {
                        ref
                            .read(systemSettingsNotifierProvider.notifier)
                            .updateSettings(cashierMode: false);
                      },
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: searchBlockWidth,
                      child: Row(
                        children: [
                          Expanded(
                            child: SearchBar(
                              controller: _searchController,
                              hintText: 'Cari produk...',
                              leading: Icon(Icons.search,
                                  color: scheme.onSurfaceVariant),
                              trailing: searchQuery.isNotEmpty
                                  ? [
                                      IconButton(
                                        key: const ValueKey(
                                            'cashierSearchClearButton'),
                                        icon: const Icon(Icons.close, size: 18),
                                        tooltip: 'Hapus Pencarian',
                                        onPressed: _clearSearch,
                                      ),
                                    ]
                                  : null,
                              elevation: const WidgetStatePropertyAll(0),
                              backgroundColor: WidgetStatePropertyAll(
                                Theme.of(context).brightness == Brightness.dark
                                    ? scheme.surfaceContainerLow
                                    : scheme.surfaceContainerLowest,
                              ),
                              side: WidgetStatePropertyAll(
                                BorderSide(color: scheme.outlineVariant),
                              ),
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                ),
                              ),
                              constraints:
                                  const BoxConstraints.tightFor(height: 48),
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                              ),
                              onChanged: (value) {
                                ref
                                    .read(posSearchQueryProvider.notifier)
                                    .state = value;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          IconButton.filledTonal(
                            onPressed: () => _openFilterSheet(context),
                            icon: const Icon(Icons.tune_outlined),
                            tooltip: 'Filter & Urutkan',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Stack(
                        children: [
                          ListView.separated(
                            key: const ValueKey('cashierCategoryChips'),
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(right: 28),
                            itemCount: categories.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final kategori = categories[index];
                              return AppChoiceChip(
                                label: kategori,
                                selected: selectedCategory == kategori,
                                onSelected: (selected) {
                                  if (selected) {
                                    ref
                                        .read(posSelectedCategoryProvider
                                            .notifier)
                                        .state = kategori;
                                  }
                                },
                              );
                            },
                          ),
                          Positioned(
                            top: 0,
                            bottom: 0,
                            right: 0,
                            width: 24,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      scheme.surface.withValues(alpha: 0),
                                      scheme.surface,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: inventoryState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) =>
                Center(child: Text('Terjadi kesalahan: $error')),
            data: (daftarBarang) {
              if (daftarBarang.isEmpty) {
                return Center(
                  child: Text(
                    searchQuery.isNotEmpty || selectedCategory != 'Semua'
                        ? 'Produk tidak ditemukan.'
                        : 'Belum ada produk di katalog.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isSplitView = layout != CashierLayout.compactPortrait;
                  final isWideNonSplit = !isSplitView &&
                      constraints.maxWidth >=
                          CashierBreakpoints.wideCatalogMinWidth;

                  if (isWideNonSplit) {
                    return GridView.builder(
                      key: const ValueKey('cashierProductGrid'),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      gridDelegate: ProductGridCard.gridDelegate(
                        showImage: showItemImage,
                      ),
                      itemCount: daftarBarang.length,
                      itemBuilder: (context, index) {
                        final barang = daftarBarang[index];
                        final qty = _quantityInCart(cart, barang);
                        final showStock = showStockInPos &&
                            opSettings.enableStockManagement &&
                            barang.kelolaStok;
                        final isUnavailable = showStock &&
                            !opSettings.allowZeroStockSales &&
                            barang.stok <= 0;
                        final stockBadge = showStock
                            ? ProductStockBadge(
                                barang: barang,
                                showOutOfStockLabel: true,
                              )
                            : null;
                        return ProductGridCard(
                          barang: barang,
                          showImage: showItemImage,
                          isSelected: qty > 0,
                          isDimmed: isUnavailable,
                          onTap: () => addBarangToCart(context, ref, barang),
                          topLeftOverlay: showItemImage ? stockBadge : null,
                          categoryTrailing: !showItemImage ? stockBadge : null,
                          topRightOverlay: qty > 0
                              ? ProductQtyBadge(quantity: qty)
                              : null,
                        );
                      },
                    );
                  }

                  if (!isSplitView) {
                    return ListView.separated(
                      key: const ValueKey('cashierProductList'),
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                      itemCount: daftarBarang.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final barang = daftarBarang[index];
                        final showStock = showStockInPos &&
                            opSettings.enableStockManagement &&
                            barang.kelolaStok;
                        final isUnavailable = showStock &&
                            !opSettings.allowZeroStockSales &&
                            barang.stok <= 0;
                        return SizedBox(
                          height: 84,
                          child: _CashierHorizontalProductCard(
                            barang: barang,
                            quantityInCart: _quantityInCart(cart, barang),
                            showImage: showItemImage,
                            showStockBadge: showStock,
                            isDimmed: isUnavailable,
                            dense: true,
                            onTap: () => addBarangToCart(context, ref, barang),
                          ),
                        );
                      },
                    );
                  }

                  final isTablet = layout == CashierLayout.tablet;

                  return GridView.builder(
                    key: const ValueKey('cashierProductGrid'),
                    padding: isTablet
                        ? const EdgeInsets.all(12)
                        : const EdgeInsets.all(8),
                    gridDelegate: isTablet
                        ? ProductGridCard.gridDelegate(showImage: showItemImage)
                        : const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent:
                                CashierBreakpoints.compactProductCardMaxExtent,
                            mainAxisExtent: 96,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                    itemCount: daftarBarang.length,
                    itemBuilder: (context, index) {
                      final barang = daftarBarang[index];
                      final qty = _quantityInCart(cart, barang);
                      final showStock = showStockInPos &&
                          opSettings.enableStockManagement &&
                          barang.kelolaStok;
                      final isUnavailable = showStock &&
                          !opSettings.allowZeroStockSales &&
                          barang.stok <= 0;
                      if (isTablet) {
                        final stockBadge = showStock
                            ? ProductStockBadge(
                                barang: barang,
                                showOutOfStockLabel: true,
                              )
                            : null;
                        return ProductGridCard(
                          barang: barang,
                          showImage: showItemImage,
                          isSelected: qty > 0,
                          isDimmed: isUnavailable,
                          onTap: () => addBarangToCart(context, ref, barang),
                          topLeftOverlay: showItemImage ? stockBadge : null,
                          categoryTrailing: !showItemImage ? stockBadge : null,
                          topRightOverlay: qty > 0
                              ? ProductQtyBadge(quantity: qty)
                              : null,
                        );
                      }
                      return _CashierHorizontalProductCard(
                        barang: barang,
                        quantityInCart: qty,
                        showImage: showItemImage,
                        showStockBadge: showStock,
                        isDimmed: isUnavailable,
                        dense: true,
                        onTap: () => addBarangToCart(context, ref, barang),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Horizontal product tile used for compact phone lists and split-view grids.
///
/// [dense] keeps the 96dp compact-landscape / narrow-list proportions; the
/// regular variant gives tablet split-view cards more image and text breathing
/// room while keeping a consistent fixed height.
class _CashierHorizontalProductCard extends StatelessWidget {
  final BarangData barang;
  final int quantityInCart;
  final bool showImage;
  final bool showStockBadge;
  final bool isDimmed;
  final VoidCallback onTap;
  final bool dense;

  const _CashierHorizontalProductCard({
    required this.barang,
    required this.quantityInCart,
    required this.showImage,
    required this.onTap,
    this.showStockBadge = false,
    this.isDimmed = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSelected = quantityInCart > 0;
    final defaultSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;
    final imageSize = dense ? 40.0 : 48.0;
    const cardPadding = AppSpacing.sm;
    const contentGap = AppSpacing.sm;
    final radius = dense ? AppRadius.sm : AppRadius.md;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: isSelected ? scheme.primaryContainer : defaultSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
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
            child: Opacity(
              opacity: isDimmed ? 0.58 : 1.0,
              child: Padding(
                padding: const EdgeInsets.all(cardPadding),
                child: Row(
                  children: [
                    if (showImage) ...[
                      ProductImageWidget(
                        imagePath: barang.gambarPath,
                        namaBarang: barang.nama,
                        kategori: barang.kategori,
                        width: imageSize,
                        height: imageSize,
                        fit: BoxFit.cover,
                        borderRadius: AppRadius.sm,
                      ),
                      const SizedBox(width: contentGap),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            barang.nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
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
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: isSelected
                                        ? scheme.onPrimaryContainer
                                            .withValues(alpha: 0.8)
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              if (showStockBadge) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  flex: 0,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 64),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: ProductStockBadge(
                                        barang: barang,
                                        dense: true,
                                        showOutOfStockLabel: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.formatRupiah(barang.harga),
                              maxLines: 1,
                              style: AppTypography.tabular(
                                theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? scheme.onPrimaryContainer
                                      : scheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (quantityInCart > 0)
            Positioned(
              top: AppSpacing.xs,
              right: AppSpacing.xs,
              // The badge is a sibling painted above the InkWell, so without
              // IgnorePointer its text would win the hit test and swallow the
              // tap in the card's top-right corner.
              child: IgnorePointer(
                child: ProductQtyBadge(quantity: quantityInCart, dense: dense),
              ),
            ),
        ],
      ),
    );
  }
}
