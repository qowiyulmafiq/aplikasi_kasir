import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/cashier_breakpoints.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/system_settings_provider.dart';
import '../../providers/operational_settings_provider.dart';
import '../../utils/cart_helpers.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/app_choice_chip.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/product_image_widget.dart';
import '../cashier/cashier_screen.dart';
import '../cashier/widgets/cashier_order_pane.dart';
import 'widgets/cart_bottom_sheet.dart';

import '../../providers/category_provider.dart';
import '../../widgets/category_quick_picker_sheet.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  bool _cashierSuggestionScheduled = false;

  void _showCartBottomSheet(BuildContext context) {
    CartBottomSheet.show(context);
  }

  /// Non-blocking, one-shot nudge on wide screens. Never switches mode itself.
  void _maybeSuggestCashierMode(SystemSettings settings) {
    if (_cashierSuggestionScheduled ||
        !settings.isLoaded ||
        settings.cashierMode ||
        settings.cashierModePromptDismissed ||
        !shouldSuggestCashierMode(MediaQuery.sizeOf(context))) {
      return;
    }
    _cashierSuggestionScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scheme = Theme.of(context).colorScheme;
      final messenger = ScaffoldMessenger.of(context);
      final notifier = ref.read(systemSettingsNotifierProvider.notifier);

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              const Expanded(child: Text('Layar lebar — aktifkan Mode Kasir?')),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.inversePrimary,
                ),
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  notifier.updateSettings(cashierMode: true);
                },
                child: const Text('Aktifkan'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: scheme.inversePrimary,
                ),
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  notifier.updateSettings(cashierModePromptDismissed: true);
                },
                child: const Text('Nanti'),
              ),
            ],
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final systemSettings = ref.watch(systemSettingsNotifierProvider);

    // Cashier Mode owns the compact landscape/tablet catalog; portrait still
    // uses the normal POS until its phase lands.
    if (systemSettings.cashierMode &&
        resolveCashierLayout(MediaQuery.sizeOf(context)) !=
            CashierLayout.compactPortrait) {
      return const CashierScreen();
    }

    final inventoryState = ref.watch(filteredPosCatalogProvider);
    final searchQuery = ref.watch(posSearchQueryProvider);
    final selectedCategory = ref.watch(posSelectedCategoryProvider);
    final selectedSort = ref.watch(posSortOptionProvider);

    final opSettings = ref.watch(operationalSettingsNotifierProvider);

    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);
    final totalItemsInCart = cart.fold(0, (sum, item) => sum + item.kuantitas);

    final kategoriOptions = ref.watch(categoryNamesProvider);

    final screenSize = MediaQuery.sizeOf(context);
    final isTabletSplit = screenSize.width >= kNavigationRailBreakpoint;

    _maybeSuggestCashierMode(systemSettings);

    void toggleCashierMode() {
      ref
          .read(systemSettingsNotifierProvider.notifier)
          .updateSettings(cashierMode: !systemSettings.cashierMode);
    }

    final catalogColumn = Column(
      children: [
          // AREA SEARCH BAR & FILTER BUTTON
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: SearchBar(
                    hintText: 'Cari produk kasir...',
                    leading: Icon(Icons.search,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(
                        Theme.of(context).colorScheme.surfaceContainerHighest),
                    padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 16.0)),
                    onChanged: (value) {
                      ref.read(posSearchQueryProvider.notifier).state = value;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () {
                    CategoryQuickPickerSheet.show(
                      context: context,
                      selectedCategory: selectedCategory,
                      onCategorySelected: (cat) {
                        ref.read(posSelectedCategoryProvider.notifier).state =
                            cat;
                      },
                      selectedSort: selectedSort,
                      onSortSelected: (sort) {
                        ref.read(posSortOptionProvider.notifier).state = sort;
                      },
                    );
                  },
                  icon: const Icon(Icons.tune_outlined),
                  tooltip: 'Filter & Urutkan',
                ),
              ],
            ),
          ),

          // AREA FILTER KATEGORI
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: kategoriOptions.length,
              itemBuilder: (context, index) {
                final kategori = kategoriOptions[index];

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: AppChoiceChip(
                    label: kategori,
                    selected: selectedCategory == kategori,
                    onSelected: (bool selected) {
                      if (selected) {
                        ref.read(posSelectedCategoryProvider.notifier).state =
                            kategori;
                      }
                    },
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1),

          // AREA GRID PRODUK KATALOG
          Expanded(
            child: inventoryState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  Center(child: Text('Terjadi kesalahan: $error')),
              data: (daftarBarang) {
                if (daftarBarang.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          searchQuery.isNotEmpty || selectedCategory != 'Semua'
                              ? Icons.search_off
                              : Icons.inventory_2_outlined,
                          size: 80,
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          searchQuery.isNotEmpty || selectedCategory != 'Semua'
                              ? 'Produk tidak ditemukan.'
                              : 'Belum ada produk di katalog.',
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                      ],
                    ),
                  );
                }

                if (!isTabletSplit && systemSettings.posLayoutMode == 'list') {
                  return ListView.separated(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: daftarBarang.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final barang = daftarBarang[index];
                      final cartItemIndex = cart
                          .indexWhere((item) => item.barang.id == barang.id);
                      final quantityInCart = cartItemIndex >= 0
                          ? cart[cartItemIndex].kuantitas
                          : 0;

                      return Card(
                        elevation: 1,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: quantityInCart > 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: quantityInCart > 0 ? 2 : 1,
                          ),
                        ),
                        child: InkWell(
                          onTap: () {
                            addBarangToCart(context, ref, barang);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Row(
                              children: [
                                if (systemSettings.showItemImage)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 60,
                                      height: 60,
                                      child: ProductImageWidget(
                                        imagePath: barang.gambarPath,
                                        namaBarang: barang.nama,
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                if (systemSettings.showItemImage)
                                  const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        barang.nama,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        barang.kategori,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      CurrencyFormatter.formatRupiah(
                                          barang.harga),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    if (quantityInCart > 0)
                                      ProductQtyBadge(quantity: quantityInCart)
                                    else
                                      SizedBox(
                                        width: 48,
                                        height: 48,
                                        child: Center(
                                          child: Icon(
                                            Icons.add_shopping_cart,
                                            size: 20,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }

                // Default Grid Mode
                return GridView.builder(
                  padding: const EdgeInsets.all(16.0),
                  gridDelegate: ProductGridCard.gridDelegate(
                    showImage: systemSettings.showItemImage,
                  ),
                  itemCount: daftarBarang.length,
                  itemBuilder: (context, index) {
                    final barang = daftarBarang[index];
                    final cartItemIndex =
                        cart.indexWhere((item) => item.barang.id == barang.id);
                    final quantityInCart =
                        cartItemIndex >= 0 ? cart[cartItemIndex].kuantitas : 0;

                    return ProductGridCard(
                      barang: barang,
                      showImage: systemSettings.showItemImage,
                      isSelected: quantityInCart > 0,
                      onTap: () => addBarangToCart(context, ref, barang),
                      priceTrailing: Icon(
                        Icons.add_shopping_cart,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      topRightOverlay: quantityInCart > 0
                          ? ProductQtyBadge(quantity: quantityInCart)
                          : null,
                    );
                  },
                );
              },
            ),
          ),

          // PERSISTENT BOTTOM CART BAR (Hanya untuk tampilan non-split / ponsel)
          if (!isTabletSplit && cart.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color:
                        Theme.of(context).shadowColor.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$totalItemsInCart Item di Keranjang',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatRupiah(
                                cartNotifier.getGrandTotal(opSettings)),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showCartBottomSheet(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: const Text(
                        'Lihat Keranjang',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );

    final focusIcon = systemSettings.cashierMode
        ? Icons.close_fullscreen
        : Icons.open_in_full;
    final focusTooltip = systemSettings.cashierMode
        ? 'Keluar Mode Fokus'
        : 'Buka Mode Kasir (Layar Penuh)';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kasir',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        actions: [
          if (isTabletSplit)
            Tooltip(
              message: focusTooltip,
              child: TextButton.icon(
                onPressed: toggleCashierMode,
                icon: Icon(focusIcon, size: 18),
                label: Text(
                  systemSettings.cashierMode ? 'Keluar Fokus' : 'Mode Fokus',
                ),
              ),
            )
          else ...[
            IconButton(
              onPressed: toggleCashierMode,
              icon: Icon(focusIcon),
              tooltip: focusTooltip,
            ),
            IconButton(
              onPressed: () => _showCartBottomSheet(context),
              icon: Badge(
                label: Text('$totalItemsInCart'),
                isLabelVisible: totalItemsInCart > 0,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ],
          const SizedBox(width: 8),
        ],
      ),
      body: isTabletSplit
          ? LayoutBuilder(
              builder: (context, constraints) {
                final orderWidth = (constraints.maxWidth * 0.35).clamp(
                  CashierBreakpoints.orderPaneTabletMin,
                  CashierBreakpoints.orderPaneTabletMax,
                );
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: catalogColumn),
                    const VerticalDivider(thickness: 1, width: 1),
                    SizedBox(
                      width: orderWidth,
                      child: const CashierOrderPane(),
                    ),
                  ],
                );
              },
            )
          : catalogColumn,
    );
  }
}
