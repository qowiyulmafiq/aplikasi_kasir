import 'package:drift/drift.dart' hide Column; // Needed for Value()
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../providers/category_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/owner_pin_provider.dart';
import '../../utils/currency_formatter.dart';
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
  final _hargaModalController = TextEditingController();
  final _stokController = TextEditingController(text: '0');
  final _stokMinimalController = TextEditingController(text: '5');

  String _selectedKategori = 'Umum';
  bool _kelolaStok = true;
  String? _gambarPath;
  bool _isSaving = false;

  bool get isEditMode => widget.barangToEdit != null;

  @override
  void initState() {
    super.initState();
    if (isEditMode) {
      _namaController.text = widget.barangToEdit!.nama;
      _hargaController.text = CurrencyFormatter.formatRupiah(
        widget.barangToEdit!.harga,
        withSymbol: false,
      );
      if (widget.barangToEdit!.hargaModal != null) {
        _hargaModalController.text = CurrencyFormatter.formatRupiah(
          widget.barangToEdit!.hargaModal!,
          withSymbol: false,
        );
      }
      _stokController.text = widget.barangToEdit!.stok.toString();
      _stokMinimalController.text = widget.barangToEdit!.stokMinimal.toString();
      _kelolaStok = widget.barangToEdit!.kelolaStok;
      _gambarPath = widget.barangToEdit!.gambarPath;

      final existingCat = widget.barangToEdit!.kategori.trim();
      if (existingCat.isNotEmpty) {
        _selectedKategori = existingCat;
      }
    }
  }

  Future<void> _pickImage() async {
    final newPath =
        await ImagePickerHelper.pickAndSaveImageWithSourcePicker(context);
    if (newPath != null && mounted) {
      setState(() {
        _gambarPath = newPath;
      });
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _hargaModalController.dispose();
    _stokController.dispose();
    _stokMinimalController.dispose();
    super.dispose();
  }

  Future<void> _simpanData() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final semantic = AppSemanticColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final cleanNama = _namaController.text.trim();
    final inputHarga =
        int.parse(_hargaController.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final modalDigits =
        _hargaModalController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final inputHargaModal =
        modalDigits.isEmpty ? null : int.tryParse(modalDigits);
    final inputStok = int.tryParse(_stokController.text) ?? 0;
    final inputStokMin = int.tryParse(_stokMinimalController.text) ?? 5;

    try {
      if (isEditMode) {
        final barangDiupdate = widget.barangToEdit!.copyWith(
          nama: cleanNama,
          harga: inputHarga,
          hargaModal: Value(inputHargaModal),
          stok: inputStok,
          stokMinimal: inputStokMin,
          kelolaStok: _kelolaStok,
          kategori: _selectedKategori,
          gambarPath: Value(_gambarPath),
        );
        await ref.read(inventoryProvider.notifier).updateBarang(barangDiupdate);

        if (!mounted) return;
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
        final barangBaru = BarangCompanion.insert(
          nama: cleanNama,
          kategori: _selectedKategori,
          harga: inputHarga,
          hargaModal: Value(inputHargaModal),
          stok: Value(_kelolaStok ? inputStok : 0),
          stokMinimal: Value(inputStokMin),
          kelolaStok: Value(_kelolaStok),
          gambarPath: Value(_gambarPath),
        );
        await ref.read(inventoryProvider.notifier).addBarang(barangBaru);

        if (!mounted) return;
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
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan barang: $e',
            style: TextStyle(color: scheme.onError),
          ),
          backgroundColor: scheme.error,
        ),
      );
    }
  }

  Future<void> _konfirmasiHapus() async {
    final allowed = await verifyOwnerPinIfEnabled(
      context,
      ref,
      actionLabel: 'menghapus produk ini',
    );
    if (!allowed || !mounted) return;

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
        child: SafeArea(
          top: false,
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
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) return 'Nama tidak boleh kosong';
                      if (trimmed.length > 255) {
                        return 'Nama maksimal 255 karakter';
                      }
                      return null;
                    },
                    onChanged: (val) {
                      if (_gambarPath == null) setState(() {});
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  CustomTextField(
                    key: const ValueKey('inventoryPriceField'),
                    label: 'Harga Barang',
                    isRequired: true,
                    controller: _hargaController,
                    hintText: '0',
                    prefixText: 'Rp ',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      const ThousandsSeparatorInputFormatter(),
                    ],
                    validator: (value) {
                      final digits =
                          (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                      if (digits.isEmpty) {
                        return 'Harga tidak boleh kosong';
                      }
                      final parsed = int.tryParse(digits);
                      if (parsed == null || parsed <= 0) {
                        return 'Harga tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CustomTextField(
                    key: const ValueKey('inventoryHargaModalField'),
                    label: 'Harga Modal / HPP (Opsional)',
                    controller: _hargaModalController,
                    hintText: '0',
                    prefixText: 'Rp ',
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      const ThousandsSeparatorInputFormatter(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Builder(
                    builder: (context) {
                      final dynamicOptions = ref
                          .watch(categoryNamesProvider)
                          .where((c) => c != 'Semua')
                          .toList();

                      // Pertahankan kategori kustom barang agar tidak pernah
                      // diam-diam ter-reset ke 'Umum' saat stream kategori
                      // sedang dimuat atau kategori berasal dari impor.
                      final options = <String>[
                        if (_selectedKategori.trim().isNotEmpty &&
                            !dynamicOptions.contains(_selectedKategori))
                          _selectedKategori,
                        ...dynamicOptions,
                      ];
                      if (options.isEmpty) {
                        options.add('Umum');
                      }

                      final String activeValue =
                          options.contains(_selectedKategori)
                              ? _selectedKategori
                              : options.first;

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
                                  items: options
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
                  Card(
                    margin: EdgeInsets.zero,
                    child: SwitchListTile.adaptive(
                      key: const ValueKey('inventoryKelolaStokSwitch'),
                      title: const Text(
                        'Kelola Stok Produk Ini',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Matikan untuk produk jasa atau racikan tanpa batas stok',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      value: _kelolaStok,
                      onChanged: (val) => setState(() => _kelolaStok = val),
                    ),
                  ),
                  if (_kelolaStok) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: CustomTextField(
                            key: const ValueKey('inventoryStokField'),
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
                            key: const ValueKey('inventoryStokMinField'),
                            label: 'Stok Minimal',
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
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _isSaving ? null : _simpanData,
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
    ),
    );
  }
}
