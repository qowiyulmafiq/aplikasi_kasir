import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/category_provider.dart';
import '../providers/inventory_provider.dart';
import '../data/database/app_database.dart';
import 'app_choice_chip.dart';
import 'custom_text_field.dart';

class CategoryQuickPickerSheet extends ConsumerStatefulWidget {
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;
  final ProductSortOption selectedSort;
  final ValueChanged<ProductSortOption> onSortSelected;
  final bool initialManageMode;
  final bool isDialog;

  const CategoryQuickPickerSheet({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.selectedSort,
    required this.onSortSelected,
    this.initialManageMode = false,
    this.isDialog = false,
  });

  static const double dialogBreakpoint = 600;
  static const double dialogMaxWidth = 500;

  static void show({
    required BuildContext context,
    required String selectedCategory,
    required ValueChanged<String> onCategorySelected,
    required ProductSortOption selectedSort,
    required ValueChanged<ProductSortOption> onSortSelected,
    bool initialManageMode = false,
    bool useRootNavigator = true,
    double? maxWidth,
  }) {
    final size = MediaQuery.sizeOf(context);
    if (size.width >= dialogBreakpoint) {
      showDialog<void>(
        context: context,
        useRootNavigator: useRootNavigator,
        barrierDismissible: true,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpacing.xl),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth ?? dialogMaxWidth,
              maxHeight: size.height * 0.85,
            ),
            child: CategoryQuickPickerSheet(
              selectedCategory: selectedCategory,
              onCategorySelected: onCategorySelected,
              selectedSort: selectedSort,
              onSortSelected: onSortSelected,
              initialManageMode: initialManageMode,
              isDialog: true,
            ),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: useRootNavigator,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: maxWidth == null ? null : BoxConstraints(maxWidth: maxWidth),
      builder: (context) => CategoryQuickPickerSheet(
        selectedCategory: selectedCategory,
        onCategorySelected: onCategorySelected,
        selectedSort: selectedSort,
        onSortSelected: onSortSelected,
        initialManageMode: initialManageMode,
      ),
    );
  }

  @override
  ConsumerState<CategoryQuickPickerSheet> createState() =>
      _CategoryQuickPickerSheetState();
}

class _CategoryQuickPickerSheetState
    extends ConsumerState<CategoryQuickPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _addController = TextEditingController();

  String _searchQuery = '';
  late ProductSortOption _activeSort;
  late bool _isManageMode;

  @override
  void initState() {
    super.initState();
    _activeSort = widget.selectedSort;
    _isManageMode = widget.initialManageMode;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _addController.dispose();
    super.dispose();
  }

  IconData _getSortIcon(ProductSortOption option) {
    // Ascending/descending used to share a glyph (and price arrows were
    // inverted); direction is now encoded by the arrow itself.
    switch (option) {
      case ProductSortOption.namaAsc:
      case ProductSortOption.hargaAsc:
      case ProductSortOption.stokAsc:
        return Icons.arrow_upward;
      case ProductSortOption.namaDesc:
      case ProductSortOption.hargaDesc:
      case ProductSortOption.stokDesc:
        return Icons.arrow_downward;
    }
  }

  Future<void> _handleTambahKategori() async {
    final text = _addController.text.trim();
    if (text.isEmpty) return;

    await ref.read(categoryListProvider.notifier).addKategori(text);
    _addController.clear();
    if (mounted) {
      final semantic = AppSemanticColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Kategori "$text" berhasil ditambahkan!',
            style: TextStyle(color: semantic.onSuccess),
          ),
          backgroundColor: semantic.success,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleEditKategori(KategoriData kategori) {
    final editController = TextEditingController(text: kategori.nama);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Kategori'),
        content: CustomTextField(
          label: 'Nama Kategori',
          controller: editController,
          autofocus: true,
          hintText: 'Masukkan nama kategori',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final newName = editController.text.trim();
              if (newName.isNotEmpty && newName != kategori.nama) {
                await ref
                    .read(categoryListProvider.notifier)
                    .updateKategori(kategori.copyWith(nama: newName));
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _handleHapusKategori(KategoriData kategori) {
    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text(
          'Apakah Anda yakin ingin menghapus kategori "${kategori.nama}"?\n\n'
          'Barang yang memiliki kategori ini akan dialihkan ke kategori "Umum".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () async {
              await ref
                  .read(categoryListProvider.notifier)
                  .deleteKategori(kategori);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryListProvider);
    final theme = Theme.of(context);
    final isDialog = widget.isDialog;

    final bodyChildren = <Widget>[
      // MODE 1: KELOLA KATEGORI (MANAGE MODE)
      if (_isManageMode) ...[
            Row(
              children: [
                Expanded(
                  child: CustomTextField(
                    controller: _addController,
                    hintText: 'Tambah kategori baru...',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton.icon(
                  onPressed: _handleTambahKategori,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              child: categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Gagal memuat kategori: $err')),
                data: (categories) {
                  if (categories.isEmpty) {
                    return const Center(child: Text('Belum ada kategori.'));
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = categories[index];
                      final isDefault = item.nama == 'Umum';

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              theme.colorScheme.primary.withValues(alpha: 0.1),
                          child: Text(
                            item.nama.substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          item.nama,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDefault
                                ? theme.colorScheme.onSurfaceVariant
                                : null,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _handleEditKategori(item),
                              tooltip: 'Edit Kategori',
                            ),
                            if (!isDefault)
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: theme.colorScheme.error,
                                ),
                                onPressed: () => _handleHapusKategori(item),
                                tooltip: 'Hapus Kategori',
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ]

          // MODE 2: PILIH & URUTKAN (FILTER & SORT MODE)
          else ...[
            Row(
              children: [
                Icon(Icons.sort_rounded,
                    size: 18, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Urutkan Berdasarkan',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: ProductSortOption.values.map((option) {
                final isSelected = _activeSort == option;
                return AppChoiceChip(
                  icon: _getSortIcon(option),
                  label: option.label,
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _activeSort = option;
                    });
                    widget.onSortSelected(option);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(Icons.category_outlined,
                    size: 18, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Pilih Kategori',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            categoriesAsync.maybeWhen(
              data: (list) {
                if (list.length > 6) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: SearchBar(
                      controller: _searchController,
                      hintText: 'Cari nama kategori...',
                      leading: Icon(Icons.search,
                          color: theme.colorScheme.onSurfaceVariant),
                      elevation: const WidgetStatePropertyAll(0),
                      backgroundColor: WidgetStatePropertyAll(
                          theme.colorScheme.surfaceContainerHigh),
                      padding: const WidgetStatePropertyAll(
                          EdgeInsets.symmetric(horizontal: AppSpacing.lg)),
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val.toLowerCase().trim();
                        });
                      },
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
              orElse: () => const SizedBox.shrink(),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              child: categoriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) =>
                    Center(child: Text('Gagal memuat kategori: $err')),
                data: (categoriesList) {
                  final allCategoryNames = [
                    'Semua',
                    ...categoriesList.map((c) => c.nama)
                  ];

                  final filteredNames = allCategoryNames
                      .where(
                          (nama) => nama.toLowerCase().contains(_searchQuery))
                      .toList();

                  if (filteredNames.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(child: Text('Kategori tidak ditemukan.')),
                    );
                  }

                  return SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: filteredNames.map((kategoriNama) {
                        final isSelected =
                            widget.selectedCategory == kategoriNama;
                        return AppChoiceChip(
                          icon: kategoriNama == 'Semua'
                              ? Icons.apps
                              : Icons.label_outline,
                          label: kategoriNama,
                          selected: isSelected,
                          onSelected: (_) {
                            widget.onCategorySelected(kategoriNama);
                            Navigator.pop(context);
                          },
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ],
        ];

    final containerColor = theme.brightness == Brightness.dark
        ? (isDialog
            ? theme.colorScheme.surfaceContainer
            : theme.colorScheme.surfaceContainerLow)
        : theme.colorScheme.surfaceContainerLowest;

    return Container(
      decoration: BoxDecoration(
        color: containerColor,
        border: isDialog
            ? Border.all(color: theme.colorScheme.outlineVariant)
            : null,
        borderRadius: isDialog
            ? BorderRadius.circular(AppRadius.lg)
            : const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
      ),
      padding: isDialog
          ? const EdgeInsets.all(AppSpacing.lg)
          : EdgeInsets.only(
              top: AppSpacing.lg,
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isDialog) ...[
            // Drag Indicator
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Header Row with Mode Switcher
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _isManageMode ? 'Kelola Kategori' : 'Filter & Urutkan Produk',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: (theme.textTheme.titleMedium ??
                          const TextStyle(fontSize: 18))
                      .copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: Icon(
                      _isManageMode
                          ? Icons.filter_alt_outlined
                          : Icons.edit_note_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    tooltip: _isManageMode ? 'Mode Filter' : 'Mode Kelola',
                    onPressed: () {
                      setState(() {
                        _isManageMode = !_isManageMode;
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: bodyChildren,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
