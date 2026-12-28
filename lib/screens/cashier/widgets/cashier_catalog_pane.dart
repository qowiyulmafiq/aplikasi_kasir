import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/cashier_breakpoints.dart';
import '../../../data/database/app_database.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/inventory_provider.dart';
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
class CashierCatalogPane extends ConsumerWidget {
  final CashierLayout layout;

  const CashierCatalogPane({super.key, required this.layout});

  void _openFilterSheet(BuildContext context, WidgetRef ref) {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final inventoryState = ref.watch(filteredPosCatalogProvider);
    final searchQuery = ref.watch(posSearchQueryProvider);
    final selectedCategory = ref.watch(posSelectedCategoryProvider);
    final categories = ref.watch(categoryNamesProvider);
    final showItemImage =
        ref.watch(systemSettingsNotifierProvider).showItemImage;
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
                              hintText: 'Cari produk...',
                              leading: Icon(Icons.search,
                                  color: scheme.onSurfaceVariant),
                              elevation: const WidgetStatePropertyAll(0),
                              backgroundColor: WidgetStatePropertyAll(
                                  scheme.surfaceContainerHighest),
                              constraints:
                                  const BoxConstraints.tightFor(height: 48),
                              padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(horizontal: 8)),
                              onChanged: (value) {
                                ref
                                    .read(posSearchQueryProvider.notifier)
                                    .state = value;
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton.filledTonal(
                            onPressed: () => _openFilterSheet(context, ref),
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
                        return ProductGridCard(
                          barang: barang,
                          showImage: showItemImage,
                          isSelected: qty > 0,
                          onTap: () => addBarangToCart(context, ref, barang),
                          topRightOverlay:
                              qty > 0 ? _CartQtyBadge(quantity: qty) : null,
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
                        return SizedBox(
                          height: 84,
                          child: _CashierHorizontalProductCard(
                            barang: barang,
                            quantityInCart: _quantityInCart(cart, barang),
                            showImage: showItemImage,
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
                      if (isTablet) {
                        return ProductGridCard(
                          barang: barang,
                          showImage: showItemImage,
                          isSelected: qty > 0,
                          onTap: () => addBarangToCart(context, ref, barang),
                          topRightOverlay:
                              qty > 0 ? _CartQtyBadge(quantity: qty) : null,
                        );
                      }
                      return _CashierHorizontalProductCard(
                        barang: barang,
                        quantityInCart: qty,
                        showImage: showItemImage,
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
  final VoidCallback onTap;
  final bool dense;

  const _CashierHorizontalProductCard({
    required this.barang,
    required this.quantityInCart,
    required this.showImage,
    required this.onTap,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = quantityInCart > 0;
    final imageSize = dense ? 40.0 : 48.0;
    final cardPadding = dense ? 6.0 : 8.0;
    final contentGap = dense ? 6.0 : 8.0;
    final radius = dense ? 10.0 : 12.0;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: isSelected ? scheme.primaryContainer : scheme.surface,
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
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Row(
                children: [
                  if (showImage) ...[
                    ProductImageWidget(
                      imagePath: barang.gambarPath,
                      namaBarang: barang.nama,
                      width: imageSize,
                      height: imageSize,
                      fit: BoxFit.cover,
                      borderRadius: dense ? 6 : 8,
                    ),
                    SizedBox(width: contentGap),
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
                          style: TextStyle(
                            fontSize: dense ? 14 : 14.5,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          barang.kategori,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: dense ? 11 : 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: dense ? 2 : 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyFormatter.formatRupiah(barang.harga),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: dense ? 13 : 13.5,
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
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
          if (quantityInCart > 0)
            Positioned(
              top: dense ? 4 : 6,
              right: dense ? 4 : 6,
              // The badge is a sibling painted above the InkWell, so without
              // IgnorePointer its text would win the hit test and swallow the
              // tap in the card's top-right corner.
              child: IgnorePointer(
                child: _CartQtyBadge(quantity: quantityInCart),
              ),
            ),
        ],
      ),
    );
  }
}

class _CartQtyBadge extends StatelessWidget {
  final int quantity;

  const _CartQtyBadge({required this.quantity});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$quantity',
        style: TextStyle(
          color: scheme.onPrimary,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
