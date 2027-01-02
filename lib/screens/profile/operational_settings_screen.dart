import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../providers/operational_settings_provider.dart';
import '../../providers/printer_settings_provider.dart';
import '../../services/printer/printer_device.dart';
import '../../widgets/section_header.dart';
import '../../widgets/custom_text_field.dart';

class OperationalSettingsScreen extends ConsumerStatefulWidget {

  const OperationalSettingsScreen({super.key});

  @override
  ConsumerState<OperationalSettingsScreen> createState() =>
      _OperationalSettingsScreenState();
}

class _OperationalSettingsScreenState
    extends ConsumerState<OperationalSettingsScreen> {
  late TextEditingController _taxController;

  @override
  void initState() {
    super.initState();
    _taxController = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settings = ref.read(operationalSettingsNotifierProvider);
      _taxController.text = settings.taxPercentage.toString();
    });
  }

  @override
  void dispose() {
    _taxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(operationalSettingsNotifierProvider);
    final notifier = ref.read(operationalSettingsNotifierProvider.notifier);
    final selectedPrinter = ref.watch(printerSettingsNotifierProvider);

    // Sinkronkan text jika controller belum diisi / berbeda
    if (_taxController.text.isEmpty && settings.taxPercentage > 0) {
      _taxController.text = settings.taxPercentage.toString();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Operasional'),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxFormWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          // 1. PAJAK TRANSAKSI
          const SectionHeader(title: 'Pajak & Biaya Transaksi'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.receipt_long_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Pajak Transaksi (PPN / PB1)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Aktifkan jika ingin menambahkan persentase pajak pada total belanja',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    value: settings.enableTax,
                    onChanged: (val) {
                      notifier.updateSettings(enableTax: val);
                    },
                  ),
                  if (settings.enableTax) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Persentase Pajak',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Contoh standar di Indonesia: 11%',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 110,
                          child: CustomTextField(
                            controller: _taxController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            suffixText: '%',
                            onChanged: (val) {
                              final parsed = double.tryParse(val);
                              if (parsed != null && parsed >= 0) {
                                notifier.updateSettings(taxPercentage: parsed);
                              }
                            },
                          ),
                        ),

                      ],
                    ),
                  ],
                  const Divider(height: 24),
                  SwitchListTile.adaptive(
                    key: const ValueKey('operationalEnableDiscountSwitch'),
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.discount_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Diskon Transaksi',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Aktifkan untuk memberi potongan harga (Rp atau %) saat checkout',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    value: settings.enableDiscount,
                    onChanged: (val) {
                      notifier.updateSettings(enableDiscount: val);
                    },
                  ),
                ],
              ),
            ),
          ),

          // 2. MANAJEMEN STOK
          const SectionHeader(title: 'Manajemen Stok'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.inventory_2_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Aktifkan Pemantauan Stok Toko',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Otomatis menghitung sisa stok dan memotong stok saat transaksi',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    value: settings.enableStockManagement,
                    onChanged: (val) {
                      notifier.updateSettings(enableStockManagement: val);
                    },
                  ),
                  if (settings.enableStockManagement) ...[
                    const Divider(height: 16),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(
                        Icons.add_shopping_cart,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: const Text(
                        'Izinkan Penjualan Stok Kosong',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Memperbolehkan kasir memasukkan produk ke keranjang meskipun stoknya 0',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      value: settings.allowZeroStockSales,
                      onChanged: (val) {
                        notifier.updateSettings(allowZeroStockSales: val);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. PENCETAKAN STRUK
          const SectionHeader(title: 'Pencetakan Struk'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.print_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Cetak Struk Otomatis',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Otomatis mencetak struk setelah transaksi pembayaran berhasil diproses',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    value: settings.autoPrintReceipt,
                    onChanged: (val) {
                      notifier.updateSettings(autoPrintReceipt: val);
                    },
                  ),
                  const Divider(height: 24),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      selectedPrinter?.type == PrinterConnectionType.usb
                          ? Icons.usb
                          : Icons.print_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text(
                      'Printer Struk',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      selectedPrinter == null
                          ? 'Belum ada printer dipilih. Ketuk untuk memilih printer Bluetooth/USB.'
                          : '${selectedPrinter.name} • ${selectedPrinter.type == PrinterConnectionType.usb ? 'USB' : 'Bluetooth'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/profile/printer-settings'),
                  ),
                ],
              ),
            ),
          ),

          // 4. LAPORAN & LABA KOTOR
          const SectionHeader(title: 'Laporan & Keuangan'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SwitchListTile.adaptive(
                key: const ValueKey('operationalShowGrossProfitSwitch'),
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.trending_up,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: const Text(
                  'Tampilkan Estimasi Laba Kotor',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Menampilkan ringkasan estimasi laba kotor (dari harga modal/HPP) di halaman Riwayat',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                value: settings.showGrossProfit,
                onChanged: (val) {
                  notifier.updateSettings(showGrossProfit: val);
                },
              ),
            ),
          ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
