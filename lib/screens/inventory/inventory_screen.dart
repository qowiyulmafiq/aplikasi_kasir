import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/category_provider.dart';
import '../../providers/cloudflare_sync_provider.dart';
import '../../providers/database_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/system_settings_provider.dart';
import '../../services/excel_import_service.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/app_choice_chip.dart';
import '../../widgets/category_management_sheet.dart';
import '../../widgets/category_quick_picker_sheet.dart';
import '../../widgets/inventory_item_card.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/quick_restock_dialog.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(inventorySearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(inventorySearchQueryProvider.notifier).state = '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final cardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    final inventoryState = ref.watch(filteredInventoryProvider);

    // Membaca status pencarian, kategori, dan urutan saat ini khusus Inventaris
    final searchQuery = ref.watch(inventorySearchQueryProvider);
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }
    final selectedCategory = ref.watch(inventorySelectedCategoryProvider);
    final selectedSort = ref.watch(inventorySortOptionProvider);
    final systemSettings = ref.watch(systemSettingsNotifierProvider);
    final kategoriOptions = ref.watch(categoryNamesProvider);
    final hasCloudflareSync = ref.watch(
      cloudflareSyncProvider.select((s) => s.isConfigured),
    );
    final isCloudflareSyncing = ref.watch(
      cloudflareSyncProvider.select((s) => s.isSyncing),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris'),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
        actions: [
          IconButton(
            key: const ValueKey('inventoryInsightsButton'),
            icon: const Icon(Icons.insights_outlined),
            tooltip: 'Produk Terlaris & Stok Menipis',
            onPressed: () => _showInsightsDialog(context, ref),
          ),
          if (hasCloudflareSync) ...[
            IconButton(
              icon: isCloudflareSyncing
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: semantic.success,
                      ),
                    )
                  : Icon(Icons.cloud_sync_outlined, color: semantic.success),
              tooltip: 'Sync Cloudflare D1',
              onPressed: isCloudflareSyncing
                  ? null
                  : () => _handleCloudflareQuickSync(context, ref),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
      floatingActionButton: SpeedDial(
        icon: Icons.add,
        activeIcon: Icons.close,
        spacing: AppSpacing.md,
        spaceBetweenChildren: AppSpacing.sm,
        children: [
          SpeedDialChild(
            child: const Icon(Icons.edit),
            label: 'Tambah Manual',
            onTap: () {
              context.push('/inventory/add');
            },
          ),
          SpeedDialChild(
            child: const Icon(Icons.category_outlined),
            label: 'Kelola Kategori',
            onTap: () => CategoryManagementSheet.show(context),
          ),
          SpeedDialChild(
            child: const Icon(Icons.file_upload_outlined),
            label: 'Import Excel',
            onTap: () => _handleImportExcel(context, ref),
          ),
        ],
      ),
      body: Column(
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
                    hintText: 'Cari nama barang...',
                    leading: Icon(Icons.search, color: scheme.onSurfaceVariant),
                    trailing: searchQuery.isNotEmpty
                        ? [
                            IconButton(
                              key: const ValueKey('inventorySearchClearButton'),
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
                      ref.read(inventorySearchQueryProvider.notifier).state =
                          value;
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
                        ref
                            .read(inventorySelectedCategoryProvider.notifier)
                            .state = cat;
                      },
                      selectedSort: selectedSort,
                      onSortSelected: (sort) {
                        ref
                            .read(inventorySortOptionProvider.notifier)
                            .state = sort;
                      },
                    );
                  },
                  icon: const Icon(Icons.tune_outlined),
                  tooltip: 'Filter & Urutkan',
                ),
              ],
            ),
          ),

          // AREA FILTER KATEGORI (Scroll Horizontal)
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
                        ref
                            .read(inventorySelectedCategoryProvider.notifier)
                            .state = kategori;
                      }
                    },
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: AppSpacing.xs),
          const Divider(height: 1),

          // AREA GRID VIEW
          Expanded(
            child: inventoryState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) =>
                  Center(child: Text('Terjadi kesalahan: $error')),
              data: (daftarBarang) {
                // Tampilan jika data kosong (atau tidak ditemukan saat mencari)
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
                                ? 'Barang tidak ditemukan'
                                : 'Belum ada barang di inventaris',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isFiltered
                                ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                                : 'Tambahkan produk pertama untuk mulai berjualan.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (!isFiltered) ...[
                            const SizedBox(height: AppSpacing.lg),
                            FilledButton.tonalIcon(
                              onPressed: () => context.push('/inventory/add'),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Tambah Barang'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                if (systemSettings.posLayoutMode == 'list') {
                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: daftarBarang.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final barang = daftarBarang[index];
                      return GestureDetector(
                        onLongPress: barang.kelolaStok
                            ? () => QuickRestockDialog.show(context, barang)
                            : null,
                        child: InventoryItemCard(
                          barang: barang,
                          isGridMode: false,
                          showImage: systemSettings.showItemImage,
                          onTap: () {
                            context.push('/inventory/edit', extra: barang);
                          },
                        ),
                      );
                    },
                  );
                }

                // Tampilan jika data tersedia (Grid)
                return GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  gridDelegate: ProductGridCard.gridDelegate(
                    showImage: systemSettings.showItemImage,
                  ),
                  itemCount: daftarBarang.length,
                  itemBuilder: (context, index) {
                    final barang = daftarBarang[index];
                    return GestureDetector(
                      onLongPress: barang.kelolaStok
                          ? () => QuickRestockDialog.show(context, barang)
                          : null,
                      child: InventoryItemCard(
                        barang: barang,
                        isGridMode: true,
                        showImage: systemSettings.showItemImage,
                        onTap: () {
                          context.push('/inventory/edit', extra: barang);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleImportExcel(BuildContext context, WidgetRef ref) async {
    // Langsung buka Intent File Picker sistem tanpa membuka dialog Flutter terlebih dahulu
    // untuk mencegah konflik overlay Activity di Android (layar hitam).
    final result = await ExcelImportService.pickAndParseExcel();

    if (!context.mounted) return;
    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);

    if (result.error != null) {
      if (result.error != 'Pemilihan file dibatalkan.') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.error!,
              style: TextStyle(color: scheme.onError),
            ),
            backgroundColor: scheme.error,
          ),
        );
      }
      return;
    }

    // Dialog Konfirmasi sebelum Batch Insert
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dialogSemantic = AppSemanticColors.of(ctx);
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.file_upload, color: dialogSemantic.success),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Konfirmasi Impor',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ditemukan ${result.sukses} barang valid dari file Excel.',
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
              if (result.dilewati > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${result.dilewati} baris dilewati (kosong / header / data tidak valid).',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: dialogSemantic.warning,
                      ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Apakah Anda yakin ingin menambahkan data ini ke inventaris?',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialogSemantic.success,
                foregroundColor: dialogSemantic.onSuccess,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Impor Sekarang'),
            ),
          ],
        );
      },
    );

    if (confirm == true && context.mounted) {
      try {
        await ref.read(inventoryProvider.notifier).batchAddBarang(result.items);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Berhasil mengimpor ${result.sukses} barang ke inventaris!',
                style: TextStyle(color: semantic.onSuccess),
              ),
              backgroundColor: semantic.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal menyimpan data ke database: $e',
                style: TextStyle(color: scheme.onError),
              ),
              backgroundColor: scheme.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _showInsightsDialog(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final allBarang = await db.getAllBarang();
    final lowStock = allBarang
        .where((b) => b.kelolaStok && b.stok <= b.stokMinimal)
        .toList()
      ..sort((a, b) => a.stok.compareTo(b.stok));

    final topRows = await db.customSelect(
      '''
      SELECT COALESCE(d.nama_barang, b.nama, '(Barang dihapus)') AS nama,
             SUM(d.kuantitas) AS total_qty,
             SUM(d.subtotal) AS total_sales
      FROM detail_transaksi d
      JOIN transaksi t ON t.id = d.id_transaksi
      LEFT JOIN barang b ON b.id = d.id_barang
      WHERE t.status != 'dibatalkan'
      GROUP BY COALESCE(d.nama_barang, b.nama, '(Barang dihapus)')
      ORDER BY total_qty DESC
      LIMIT 5
      ''',
    ).get();

    if (!context.mounted) return;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    await showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Ringkasan Inventaris & Produk'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Produk Terlaris (Top 5)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (topRows.isEmpty)
                  Text(
                    'Belum ada data penjualan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final row in topRows)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(row.read<String>('nama')),
                      subtitle: Text('${row.read<int>('total_qty')} terjual'),
                      trailing: Text(
                        CurrencyFormatter.formatRupiah(
                          row.read<int>('total_sales'),
                        ),
                        style: AppTypography.tabular(
                          theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                const Divider(height: 24),
                Text(
                  'Stok Menipis / Habis (${lowStock.length})',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (lowStock.isEmpty)
                  Text(
                    'Semua stok barang dalam kondisi aman.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final b in lowStock.take(8))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(b.nama),
                      subtitle: Text('Minimal: ${b.stokMinimal}'),
                      trailing: TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          QuickRestockDialog.show(context, b);
                        },
                        child: Text(
                          b.stok <= 0 ? 'Habis · Isi' : 'Sisa ${b.stok} · Isi',
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCloudflareQuickSync(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Menyinkronkan data dengan Cloudflare D1...'),
          duration: Duration(seconds: 2),
        ),
      );

    final result = await ref.read(cloudflareSyncProvider.notifier).syncNow();
    if (!context.mounted) return;

    if (result.success) HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.message,
            style: TextStyle(
              color: result.success ? semantic.onSuccess : scheme.onError,
            ),
          ),
          backgroundColor: result.success ? semantic.success : scheme.error,
        ),
      );
  }
}
