import 'package:drift/drift.dart' hide Column; // Needed for Value()
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../providers/category_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../utils/dialog_helper.dart';
import '../../utils/image_picker_helper.dart';
import '../../widgets/category_management_sheet.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/product_image_widget.dart';

class InventoryFormScreen extends ConsumerStatefulWidget {
  final BarangData? barangToEdit;

  const InventoryFormScreen({super.key, this.barangToEdit});

  @override
  ConsumerState<InventoryFormScreen> createState() =>
      _InventoryFormScreenState();
}

class _InventoryFormScreenState extends ConsumerState<InventoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _stokController = TextEditingController(text: '0');
  final _stokMinimalController = TextEditingController(text: '5');

  String _selectedKategori = 'Umum';
  final List<String> _kategoriOptions = [
    'Umum',
    'Sembako',
    'Makanan',
    'Minuman',
    'Lainnya'
  ];

  String? _gambarPath;

  bool get isEditMode => widget.barangToEdit != null;

  @override
  void initState() {
    super.initState();
    if (isEditMode) {
      _namaController.text = widget.barangToEdit!.nama;
      _hargaController.text = widget.barangToEdit!.harga.toString();
      _stokController.text = widget.barangToEdit!.stok.toString();
      _stokMinimalController.text = widget.barangToEdit!.stokMinimal.toString();
      _gambarPath = widget.barangToEdit!.gambarPath;

      if (_kategoriOptions.contains(widget.barangToEdit!.kategori)) {
        _selectedKategori = widget.barangToEdit!.kategori;
      }
    }
  }

  Future<void> _pickImage() async {
    final newPath = await ImagePickerHelper.pickAndSaveImage();
    if (newPath != null) {
      setState(() {
        _gambarPath = newPath;
      });
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _stokController.dispose();
    _stokMinimalController.dispose();
    super.dispose();
  }

  void _simpanData() {
    if (_formKey.currentState!.validate()) {
      final semantic = AppSemanticColors.of(context);
      final inputHarga =
          int.parse(_hargaController.text.replaceAll(RegExp(r'[^0-9]'), ''));
      final inputStok = int.tryParse(_stokController.text) ?? 0;
      final inputStokMin = int.tryParse(_stokMinimalController.text) ?? 5;

      if (isEditMode) {
        // Mode Edit
        final barangDiupdate = widget.barangToEdit!.copyWith(
          nama: _namaController.text,
          harga: inputHarga,
          stok: inputStok,
          stokMinimal: inputStokMin,
          kategori: _selectedKategori,
          gambarPath: Value(_gambarPath),
        );
        ref.read(inventoryProvider.notifier).updateBarang(barangDiupdate);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Barang diperbarui!',
              style: TextStyle(color: semantic.onInfo),
            ),
            backgroundColor: semantic.info,
          ),
        );
      } else {
        // Mode Tambah
        final barangBaru = BarangCompanion.insert(
          nama: _namaController.text,
          kategori: _selectedKategori,
          harga: inputHarga,
          stok: Value(inputStok),
          stokMinimal: Value(inputStokMin),
          gambarPath: Value(_gambarPath),
        );
        ref.read(inventoryProvider.notifier).addBarang(barangBaru);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Barang ditambahkan!',
              style: TextStyle(color: semantic.onSuccess),
            ),
            backgroundColor: semantic.success,
          ),
        );
      }
      context.pop();
    }
  }

  void _konfirmasiHapus() {
    final scheme = Theme.of(context).colorScheme;
    DialogHelper.showDeleteConfirm(
      context: context,
      itemName: widget.barangToEdit!.nama,
      onConfirm: () async {
        try {
          await ref
              .read(inventoryProvider.notifier)
              .deleteBarang(widget.barangToEdit!);
          if (mounted) {
            context.pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Barang berhasil dihapus!',
                  style: TextStyle(color: scheme.onError),
                ),
                backgroundColor: scheme.error,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Gagal menghapus barang: $e',
                  style: TextStyle(color: scheme.onError),
                ),
                backgroundColor: scheme.error,
              ),
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fieldFill = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Barang' : 'Tambah Barang'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      alignment: Alignment.topRight,
                      children: [
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              border: Border.all(
                                color: scheme.outlineVariant,
                                width: 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _gambarPath != null
                                ? ProductImageWidget(
                                    imagePath: _gambarPath,
                                    namaBarang: _namaController.text.isNotEmpty
                                        ? _namaController.text
                                        : '?',
                                    fit: BoxFit.cover,
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 36,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        'Tambah Foto',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        if (_gambarPath != null)
                          Positioned(
                            top: AppSpacing.xs,
                            right: AppSpacing.xs,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _gambarPath = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.xs),
                                decoration: BoxDecoration(
                                  color: scheme.error,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.close,
                                  size: 18,
                                  color: scheme.onError,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  CustomTextField(
                    label: 'Nama Barang',
                    isRequired: true,
                    controller: _namaController,
                    hintText: 'Masukkan nama produk',
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Nama tidak boleh kosong'
                        : null,
                    onChanged: (val) {
                      if (_gambarPath == null) setState(() {});
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  CustomTextField(
                    label: 'Harga Barang',
                    isRequired: true,
                    controller: _hargaController,
                    hintText: '0',
                    prefixText: 'Rp ',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Harga tidak boleh kosong';
                      }
                      if (int.tryParse(value) == null ||
                          int.parse(value) <= 0) {
                        return 'Harga tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Builder(
                    builder: (context) {
                      final dynamicOptions = ref
                          .watch(categoryNamesProvider)
                          .where((c) => c != 'Semua')
                          .toList();

                      final String activeValue =
                          dynamicOptions.contains(_selectedKategori)
                              ? _selectedKategori
                              : (dynamicOptions.isNotEmpty
                                  ? dynamicOptions.first
                                  : 'Umum');

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kategori Produk',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: activeValue,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.lg,
                                      vertical: AppSpacing.md,
                                    ),
                                    filled: true,
                                    fillColor: fieldFill,
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                      borderSide:
                                          BorderSide(color: scheme.outline),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.md),
                                      borderSide:
                                          BorderSide(color: scheme.outline),
                                    ),
                                  ),
                                  items: dynamicOptions
                                      .map((kategori) => DropdownMenuItem(
                                            value: kategori,
                                            child: Text(kategori),
                                          ))
                                      .toList(),
                                  onChanged: (newValue) {
                                    if (newValue != null) {
                                      setState(
                                        () => _selectedKategori = newValue,
                                      );
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              IconButton.filledTonal(
                                onPressed: () =>
                                    CategoryManagementSheet.show(context),
                                icon: const Icon(Icons.add),
                                tooltip: 'Kelola / Tambah Kategori',
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'Stok Saat Ini',
                          controller: _stokController,
                          hintText: '0',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: CustomTextField(
                          label: 'Stok Minimal Warning',
                          controller: _stokMinimalController,
                          hintText: '5',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _simpanData,
                      style: FilledButton.styleFrom(
                        textStyle: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      child: Text(
                        isEditMode ? 'Perbarui Barang' : 'Simpan Barang',
                      ),
                    ),
                  ),
                  if (isEditMode) ...[
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _konfirmasiHapus,
                        icon: Icon(Icons.delete_outline, color: scheme.error),
                        label: Text(
                          'Hapus Produk Ini',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.error,
                              ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: scheme.error),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
