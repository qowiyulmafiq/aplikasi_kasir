import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/store_settings_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../../widgets/custom_text_field.dart';



class StoreSettingsScreen extends ConsumerStatefulWidget {
  const StoreSettingsScreen({super.key});

  @override
  ConsumerState<StoreSettingsScreen> createState() =>
      _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends ConsumerState<StoreSettingsScreen> {
  late TextEditingController _namaController;
  late TextEditingController _alamatController;
  late TextEditingController _teleponController;
  late TextEditingController _footerController;

  @override
  void initState() {
    super.initState();
    // Inisialisasi controller dengan nilai sementara, nanti diupdate di build pertama
    _namaController = TextEditingController();
    _alamatController = TextEditingController();
    _teleponController = TextEditingController();
    _footerController = TextEditingController();

    // Tunggu pembacaan DB/SharedPreferences selesai lalu isi form controller
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final settings =
          await ref.read(storeSettingsNotifierProvider.notifier).ensureLoaded();
      if (!mounted) return;
      _syncControllers(settings);
    });
  }

  void _syncControllers(StoreSettings settings) {
    if (_namaController.text != settings.namaToko) {
      _namaController.text = settings.namaToko;
    }
    if (_alamatController.text != settings.alamat) {
      _alamatController.text = settings.alamat;
    }
    if (_teleponController.text != settings.telepon) {
      _teleponController.text = settings.telepon;
    }
    if (_footerController.text != settings.pesanFooter) {
      _footerController.text = settings.pesanFooter;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _alamatController.dispose();
    _teleponController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  void _updateSettings() {
    ref.read(storeSettingsNotifierProvider.notifier).updateSettings(
          namaToko: _namaController.text,
          alamat: _alamatController.text,
          telepon: _teleponController.text,
          pesanFooter: _footerController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final navSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;
    final settings = ref.watch(storeSettingsNotifierProvider);
    ref.listen<StoreSettings>(storeSettingsNotifierProvider, (_, next) {
      _syncControllers(next);
    });
    final userProfile = ref.watch(userProfileNotifierProvider);
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toko & Struk'),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KIRI: Form Pengaturan
          Expanded(
            flex: 3,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informasi Toko',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField('Nama Toko', _namaController, Icons.store),
                  const SizedBox(height: 12),
                  _buildTextField(
                      'Alamat', _alamatController, Icons.location_on),
                  const SizedBox(height: 12),
                  _buildTextField(
                      'No. Telepon / WA', _teleponController, Icons.phone),

                  const Divider(height: 48),

                  Text(
                    'Pengaturan Struk',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField('Pesan Footer Struk', _footerController,
                      Icons.text_snippet),
                  const SizedBox(height: 16),

                  // Dropdown Ukuran Kertas
                  Row(
                    children: [
                      Icon(Icons.print, color: scheme.onSurfaceVariant),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Ukuran Kertas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      DropdownButton<String>(
                        value: settings.ukuranKertas,
                        items: const [
                          DropdownMenuItem(
                              value: '58mm', child: Text('58mm (Kecil)')),
                          DropdownMenuItem(
                              value: '80mm', child: Text('80mm (Besar)')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            ref
                                .read(storeSettingsNotifierProvider.notifier)
                                .updateSettings(ukuranKertas: val);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Switch Nama Kasir
                  SwitchListTile(
                    title: const Text('Tampilkan Nama Kasir'),
                    subtitle:
                        const Text('Mencetak nama kasir di bagian atas struk'),
                    value: settings.tampilkanNamaKasir,
                    onChanged: (val) {
                      ref
                          .read(storeSettingsNotifierProvider.notifier)
                          .updateSettings(tampilkanNamaKasir: val);
                    },
                    contentPadding: EdgeInsets.zero,
                  ),

                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    key: const ValueKey('storeAutoSaveNotice'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.successContainer,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: semantic.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 18,
                          color: semantic.onSuccessContainer,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Perubahan informasi toko & struk tersimpan otomatis.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: semantic.onSuccessContainer,
                              fontWeight: FontWeight.w600,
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

          // KANAN: Live Preview Struk
          if (isDesktop) ...[
            const VerticalDivider(width: 1),
            Expanded(
              flex: 2,
              child: Container(
                color: scheme.surfaceContainerLow,
                child: Center(
                  child: _buildReceiptPreview(settings, userProfile),
                ),
              ),
            ),
          ],
        ],
      ),
      // Jika Mobile, preview bisa pakai FloatingActionButton atau BottomSheet,
      // tapi untuk kesederhanaan kita tampilkan di paling bawah scroll jika tidak desktop
      bottomNavigationBar: !isDesktop
          ? Container(
              decoration: BoxDecoration(
                color: navSurface,
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => Container(
                            height: MediaQuery.of(context).size.height * 0.7,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLow,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadius.xl),
                              ),
                            ),
                            child: Column(
                              children: [
                                const SizedBox(height: 12),
                                // Drag indicator bar
                                Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.full),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Preview Struk',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 12),
                                const Divider(
                                    height: 1, indent: 16, endIndent: 16),
                                Expanded(
                                  child: SingleChildScrollView(
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                            16, 0, 16, 24),
                                        child: _buildReceiptPreview(
                                            settings, userProfile),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility),
                      label: const Text('Lihat Preview Struk'),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildTextField(
      String label, TextEditingController controller, IconData icon) {
    return CustomTextField(
      label: label,
      controller: controller,
      prefixIcon: Icon(icon),
      onChanged: (val) => _updateSettings(),
    );
  }


  Widget _buildReceiptPreview(StoreSettings settings, UserProfile userProfile) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');
    final now = DateTime.now();
    final double paperWidth = settings.ukuranKertas == '58mm' ? 250 : 350;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: paperWidth),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 5))
        ],
      ),
      child: Theme(
        data: ThemeData.light(),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.black),
          child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // LOGO PLACEHOLDER
            Icon(Icons.storefront, size: 48, color: Colors.grey[800]),
            const SizedBox(height: 8),

            // NAMA TOKO
            Text(
              settings.namaToko.isEmpty
                  ? 'NAMA TOKO'
                  : settings.namaToko.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),

            // ALAMAT
            Text(
              settings.alamat.isEmpty ? 'Alamat Toko' : settings.alamat,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),

            // TELEPON
            Text(
              settings.telepon.isEmpty ? '-' : settings.telepon,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),

            const SizedBox(height: 12),
            const Text('----------------------------------------',
                maxLines: 1, overflow: TextOverflow.clip),
            const SizedBox(height: 4),

            // INFO TRANSAKSI
            Row(
              children: [
                Expanded(
                  child: Text(
                    dateFormat.format(now),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
                const SizedBox(width: 4),
                const Text('#TRX-0001', style: TextStyle(fontSize: 10)),
              ],
            ),
            if (settings.tampilkanNamaKasir)
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Kasir: ${userProfile.namaKasir}',
                    style: const TextStyle(fontSize: 10)),
              ),

            const SizedBox(height: 4),
            const Text('----------------------------------------',
                maxLines: 1, overflow: TextOverflow.clip),
            const SizedBox(height: 8),

            // ITEM DUMMY
            _buildReceiptItem('Kopi Susu Gula Aren', '2 x 15.000', '30.000'),
            _buildReceiptItem('Roti Bakar Coklat', '1 x 12.000', '12.000'),

            const SizedBox(height: 8),
            const Text('----------------------------------------',
                maxLines: 1, overflow: TextOverflow.clip),
            const SizedBox(height: 8),

            // TOTAL DUMMY
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'TOTAL',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
                SizedBox(width: 4),
                Text(
                  'Rp 42.000',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'TUNAI',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                SizedBox(width: 4),
                Text('Rp 50.000', style: TextStyle(fontSize: 12)),
              ],
            ),
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'KEMBALI',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                SizedBox(width: 4),
                Text('Rp 8.000', style: TextStyle(fontSize: 12)),
              ],
            ),

            const SizedBox(height: 16),

            // FOOTER
            Text(
              settings.pesanFooter.isEmpty
                  ? 'Terima Kasih'
                  : settings.pesanFooter,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ))),
      ),
    );
  }

  Widget _buildReceiptItem(String name, String qtyAndPrice, String total) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style:
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          Row(
            children: [
              Expanded(
                child: Text(
                  qtyAndPrice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(width: 4),
              Text(total, style: const TextStyle(fontSize: 11)),
            ],
          )
        ],
      ),
    );
  }
}
