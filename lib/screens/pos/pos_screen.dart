import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/cashier_breakpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/held_orders_provider.dart';
import '../../providers/system_settings_provider.dart';
import '../../providers/operational_settings_provider.dart';
import '../../utils/cart_helpers.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/app_choice_chip.dart';
import '../../widgets/held_orders_sheet.dart';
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
  final TextEditingController _searchController = TextEditingController();
  bool _cashierSuggestionScheduled = false;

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
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }
    final selectedCategory = ref.watch(posSelectedCategoryProvider);
    final selectedSort = ref.watch(posSortOptionProvider);

    final opSettings = ref.watch(operationalSettingsNotifierProvider);

    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);
    final heldOrders = ref.watch(heldOrdersProvider);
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

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    final catalogColumn = Column(
      children: [
          // AREA SEARCH BAR & FILTER BUTTON
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SearchBar(
                    controller: _searchController,
                    hintText: 'Cari produk kasir...',
                    leading: Icon(Icons.search, color: scheme.onSurfaceVariant),
                    trailing: searchQuery.isNotEmpty
                        ? [
                            IconButton(
                              key: const ValueKey('posSearchClearButton'),
                              icon: const Icon(Icons.close, size: 18),
                              tooltip: 'Hapus Pencarian',
                              onPressed: _clearSearch,
                            ),
                          ]
                        : null,
                    elevation: const WidgetStatePropertyAll(0),
                    backgroundColor: WidgetStatePropertyAll(cardSurface),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: scheme.outlineVariant),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    ),
                    onChanged: (value) {
                      ref.read(posSearchQueryProvider.notifier).state = value;
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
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
            height: 48,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: kategoriOptions.length,
              itemBuilder: (context, index) {
                final kategori = kategoriOptions[index];

                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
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

          const SizedBox(height: AppSpacing.xs),
          const Divider(height: 1),

          // AREA GRID PRODUK KATALOG
          Expanded(
            child: inventoryState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  Center(child: Text('Terjadi kesalahan: $error')),
              data: (daftarBarang) {
                if (daftarBarang.isEmpty) {
                  final isFiltered =
                      searchQuery.isNotEmpty || selectedCategory != 'Semua';
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              isFiltered
                                  ? Icons.search_off
                                  : Icons.inventory_2_outlined,
                              size: 28,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            isFiltered
                                ? 'Produk tidak ditemukan'
                                : 'Belum ada produk di katalog',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isFiltered
                                ? 'Coba kata kunci lain atau pilih kategori Semua.'
                                : 'Tambahkan produk melalui menu Inventaris.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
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

                      final isSelected = quantityInCart > 0;
                      final showStock = systemSettings.showStockInPos &&
                          opSettings.enableStockManagement &&
                          barang.kelolaStok;
                      final isUnavailable = showStock &&
                          !opSettings.allowZeroStockSales &&
                          barang.stok <= 0;
                      return Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        color:
                            isSelected ? scheme.primaryContainer : cardSurface,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          side: BorderSide(
                            color: isSelected
                                ? scheme.primary
                                : scheme.outlineVariant,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: InkWell(
                          onTap: () {
                            addBarangToCart(context, ref, barang);
                          },
                          child: Opacity(
                            opacity: isUnavailable ? 0.58 : 1.0,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  if (systemSettings.showItemImage)
                                    ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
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
                                  if (systemSettings.showItemImage)
                                    const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          barang.nama,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: isSelected
                                                ? scheme.onPrimaryContainer
                                                : scheme.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          barang.kategori,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: isSelected
                                                ? scheme.onPrimaryContainer
                                                    .withValues(alpha: 0.8)
                                                : scheme.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (showStock) ...[
                                          const SizedBox(height: AppSpacing.xs),
                                          ProductStockBadge(
                                            barang: barang,
                                            dense: true,
                                            showOutOfStockLabel: true,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        CurrencyFormatter.formatRupiah(
                                            barang.harga),
                                        style: AppTypography.tabular(
                                          theme.textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: isSelected
                                                ? scheme.onPrimaryContainer
                                                : scheme.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      if (isSelected)
                                        ProductQtyBadge(quantity: quantityInCart)
                                      else
                                        SizedBox(
                                          width: 48,
                                          height: 48,
                                          child: Center(
                                            child: Icon(
                                              Icons.add_shopping_cart,
                                              size: 20,
                                              color: scheme.primary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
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

                    final showStock = systemSettings.showStockInPos &&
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
                      showImage: systemSettings.showItemImage,
                      isSelected: quantityInCart > 0,
                      isDimmed: isUnavailable,
                      onTap: () => addBarangToCart(context, ref, barang),
                      topLeftOverlay:
                          systemSettings.showItemImage ? stockBadge : null,
                      categoryTrailing:
                          !systemSettings.showItemImage ? stockBadge : null,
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: cardSurface,
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant),
                ),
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.formatRupiah(
                                  cartNotifier.getGrandTotal(opSettings)),
                              maxLines: 1,
                              style: AppTypography.tabular(
                                theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: () => _showCartBottomSheet(context),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: const Text(
                        'Lihat Keranjang',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
        title: const Text('Kasir'),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
        actions: [
          if (heldOrders.isNotEmpty)
            IconButton(
              key: const ValueKey('posHeldOrdersButton'),
              onPressed: () => HeldOrdersSheet.show(context),
              tooltip: 'Pesanan Ditahan (${heldOrders.length})',
              icon: Badge(
                label: Text('${heldOrders.length}'),
                child: const Icon(Icons.pause_circle_outline),
              ),
            ),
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
