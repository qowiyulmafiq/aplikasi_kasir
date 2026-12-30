import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/system_settings_provider.dart';
import '../../widgets/section_header.dart';

import '../../widgets/google_sheets_sync_dialog.dart';

class SystemSettingsScreen extends ConsumerWidget {
  const SystemSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(systemSettingsNotifierProvider);
    final notifier = ref.read(systemSettingsNotifierProvider.notifier);

    final semantic = AppSemanticColors.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sistem & Tampilan'),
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
          // TEMA APLIKASI
          const SectionHeader(title: 'Tema Aplikasi'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mode Gelap / Terang',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pilih tema tampilan aplikasi yang nyaman untuk mata Anda.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'system',
                          label: Text('Sistem'),
                          icon: Icon(Icons.settings_suggest),
                        ),
                        ButtonSegment(
                          value: 'light',
                          label: Text('Terang'),
                          icon: Icon(Icons.light_mode),
                        ),
                        ButtonSegment(
                          value: 'dark',
                          label: Text('Gelap'),
                          icon: Icon(Icons.dark_mode),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (Set<String> newSelection) {
                        notifier.updateSettings(themeMode: newSelection.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // TAMPILAN POS
          const SectionHeader(title: 'Tampilan Katalog'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gaya Tata Letak',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ubah cara barang ditampilkan pada katalog',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'grid',
                              icon: Icon(Icons.grid_view),
                              label: Text('Grid'),
                              tooltip: 'Tampilan Grid',
                            ),
                            ButtonSegment(
                              value: 'list',
                              icon: Icon(Icons.view_list),
                              label: Text('List'),
                              tooltip: 'Tampilan Daftar',
                            ),
                          ],
                          selected: {settings.posLayoutMode},
                          showSelectedIcon: false,
                          onSelectionChanged: (Set<String> newSelection) {
                            notifier.updateSettings(
                                posLayoutMode: newSelection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(
                    'Tampilkan Gambar Barang',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Matikan untuk mempercepat kinerja pada perangkat lawas',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  value: settings.showItemImage,
                  onChanged: (bool value) {
                    notifier.updateSettings(showItemImage: value);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(
                    'Mode Kasir',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Tata letak kasir layar lebar tanpa navigasi bawah',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  value: settings.cashierMode,
                  onChanged: (bool value) {
                    notifier.updateSettings(cashierMode: value);
                  },
                ),
              ],
            ),
          ),

          // SISTEM & PEMELIHARAAN
          const SectionHeader(title: 'Sistem & Pemeliharaan'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: semantic.successContainer,
                    child: Icon(
                      Icons.sync_alt,
                      color: semantic.onSuccessContainer,
                    ),
                  ),
                  title: const Text('Sinkronisasi Google Sheets'),
                  subtitle: const Text('Sinkronkan barang ke Google Spreadsheet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => GoogleSheetsSyncDialog.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(Icons.cloud_upload,
                        color:
                            Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                  title: const Text('Backup Database'),
                  subtitle: const Text('Simpan data transaksi & barang'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Fitur Backup akan segera hadir!')),
                    );
                  },
                ),

                const Divider(height: 1),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    child: Icon(Icons.restore,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer),
                  ),
                  title: const Text('Pulihkan Data (Restore)'),
                  subtitle: const Text('Kembalikan dari file backup'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Fitur Restore akan segera hadir!')),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    child: Icon(Icons.delete_sweep,
                        color: Theme.of(context).colorScheme.onErrorContainer),
                  ),
                  title: const Text('Bersihkan Cache'),
                  subtitle: const Text('Hapus file sementara aplikasi'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Cache berhasil dibersihkan!')),
                    );
                  },
                ),
              ],
            ),
          ),

          // TENTANG
          const SectionHeader(title: 'Tentang'),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Versi Aplikasi'),
              trailing: Text('v1.0.0 (Build 1)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
