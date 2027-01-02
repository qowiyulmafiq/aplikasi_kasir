import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/cart_provider.dart';
import '../../providers/cloudflare_sync_provider.dart';
import '../../providers/database_provider.dart';
import '../../providers/owner_pin_provider.dart';
import '../../providers/system_settings_provider.dart';
import '../../providers/user_profile_provider.dart';
import '../../services/cache_cleanup_service.dart';
import '../../services/database_backup_service.dart';
import '../../utils/date_formatter.dart';
import '../../widgets/cloudflare_sync_dialog.dart';
import '../../widgets/section_header.dart';

class SystemSettingsScreen extends ConsumerWidget {
  const SystemSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(systemSettingsNotifierProvider);
    final notifier = ref.read(systemSettingsNotifierProvider.notifier);
    final cfSync = ref.watch(cloudflareSyncProvider);
    final pinState = ref.watch(ownerPinProvider);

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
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
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'system',
                              label: Text(
                                'Sistem',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: Icon(Icons.settings_suggest, size: 18),
                            ),
                            ButtonSegment(
                              value: 'light',
                              label: Text(
                                'Terang',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: Icon(Icons.light_mode, size: 18),
                            ),
                            ButtonSegment(
                              value: 'dark',
                              label: Text(
                                'Gelap',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: Icon(Icons.dark_mode, size: 18),
                            ),
                          ],
                          selected: {settings.themeMode},
                          showSelectedIcon: false,
                          onSelectionChanged: (Set<String> newSelection) {
                            notifier.updateSettings(
                                themeMode: newSelection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Warna Tema',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Preset warna berkontras tinggi yang nyaman di mode terang & gelap.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: AppThemePreset.values.map((preset) {
                          final isSelected = settings.themePreset == preset;
                          return _ThemeColorChip(
                            preset: preset,
                            selected: isSelected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.updateSettings(themeColor: preset.id);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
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
                  key: const ValueKey('systemShowStockInPosSwitch'),
                  title: Text(
                    'Tampilkan Stok di Kasir',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Tampilkan sisa stok dan status Habis pada kartu produk kasir',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  value: settings.showStockInPos,
                  onChanged: (bool value) {
                    notifier.updateSettings(showStockInPos: value);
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
                  key: const ValueKey('systemCloudflareSyncTile'),
                  leading: CircleAvatar(
                    backgroundColor: cfSync.isConfigured
                        ? semantic.successContainer
                        : Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.cloud_sync_outlined,
                      color: cfSync.isConfigured
                          ? semantic.onSuccessContainer
                          : Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: const Text('Sinkronisasi Cloudflare D1'),
                  subtitle: Text(
                    cfSync.isConfigured
                        ? (cfSync.lastSyncTime != null
                            ? 'Terhubung · Terakhir: ${cfSync.lastSyncTime}'
                            : 'Terhubung · Belum pernah sinkronisasi')
                        : 'Sinkronkan barang, kategori & transaksi ke cloud',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => CloudflareSyncDialog.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('systemBackupTile'),
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(Icons.cloud_upload,
                        color:
                            Theme.of(context).colorScheme.onPrimaryContainer),
                  ),
                  title: const Text('Backup Database'),
                  subtitle: Text(
                    settings.lastBackupAt != null
                        ? 'Backup terakhir: ${DateFormatter.formatDateTimeId(settings.lastBackupAt!)}'
                        : 'Simpan salinan data barang & transaksi (.sqlite)',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openBackupSheet(context, ref),
                ),

                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('systemRestoreTile'),
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.secondaryContainer,
                    child: Icon(Icons.restore,
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer),
                  ),
                  title: const Text('Pulihkan Data (Restore)'),
                  subtitle: const Text('Kembalikan data dari berkas .sqlite'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _handleRestoreFlow(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('systemOwnerPinTile'),
                  leading: CircleAvatar(
                    backgroundColor: pinState.isEnabled
                        ? semantic.successContainer
                        : Theme.of(context).colorScheme.surfaceContainerHigh,
                    child: Icon(
                      pinState.isEnabled ? Icons.lock : Icons.lock_open_outlined,
                      color: pinState.isEnabled
                          ? semantic.onSuccessContainer
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  title: const Text('PIN Pemilik (Opsional)'),
                  subtitle: Text(
                    pinState.isEnabled
                        ? 'Aktif · Mengunci batal transaksi, hapus barang & restore'
                        : 'Nonaktif · Ketuk untuk mengaktifkan kunci aksi sensitif',
                  ),
                  trailing: pinState.isEnabled
                      ? IconButton(
                          tooltip: 'Nonaktifkan PIN',
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          onPressed: () async {
                            final ok = await verifyOwnerPinIfEnabled(
                              context,
                              ref,
                              actionLabel: 'menonaktifkan PIN pemilik',
                            );
                            if (ok) {
                              await ref
                                  .read(ownerPinProvider.notifier)
                                  .clearPin();
                            }
                          },
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: () async {
                    if (pinState.isEnabled) {
                      final ok = await verifyOwnerPinIfEnabled(
                        context,
                        ref,
                        actionLabel: 'mengubah PIN pemilik',
                      );
                      if (!ok || !context.mounted) return;
                    }
                    await showSetupOwnerPinDialog(context, ref);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  key: const ValueKey('systemClearCacheTile'),
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    child: Icon(Icons.delete_sweep,
                        color: Theme.of(context).colorScheme.onErrorContainer),
                  ),
                  title: const Text('Bersihkan Cache'),
                  subtitle: const Text(
                    'Hapus file sementara & foto produk tidak terpakai',
                  ),
                  onTap: () => _handleClearCache(context, ref),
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

  Future<void> _openBackupSheet(BuildContext context, WidgetRef ref) async {
    final outcome = await _BackupDatabaseSheet.show(context);
    if (!context.mounted || outcome == null || outcome.cancelled) return;

    ref
        .read(systemSettingsNotifierProvider.notifier)
        .updateSettings(lastBackupAt: DateTime.now());

    final semantic = AppSemanticColors.of(context);
    final sizeText = DatabaseBackupService.formatFileSize(outcome.fileSizeBytes);
    final message = outcome.delivery == BackupDelivery.save
        ? 'Backup disimpan: ${outcome.fileName} ($sizeText)'
        : 'Backup siap dibagikan: ${outcome.fileName} ($sizeText)';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: semantic.onSuccess)),
          backgroundColor: semantic.success,
        ),
      );
  }

  Future<void> _handleRestoreFlow(BuildContext context, WidgetRef ref) async {
    final allowed = await verifyOwnerPinIfEnabled(
      context,
      ref,
      actionLabel: 'memulihkan database',
    );
    if (!allowed || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
    final service = ref.read(databaseBackupServiceProvider);

    DatabaseBackupInspection? inspection;
    try {
      inspection = await service.pickAndInspectBackup();
    } on DatabaseBackupException catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(e.message, style: TextStyle(color: scheme.onError)),
            backgroundColor: scheme.error,
          ),
        );
      return;
    } catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Gagal memeriksa file backup: $e',
              style: TextStyle(color: scheme.onError),
            ),
            backgroundColor: scheme.error,
          ),
        );
      return;
    }

    if (inspection == null || !context.mounted) return;

    final restored = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (_) => _RestoreConfirmDialog(inspection: inspection!),
    );

    if (restored != true) {
      await service.discardStagedInspection(inspection);
      return;
    }

    if (!context.mounted) return;
    HapticFeedback.mediumImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Data berhasil dipulihkan (${inspection.barangCount} barang, '
            '${inspection.transaksiCount} transaksi).',
            style: TextStyle(color: semantic.onSuccess),
          ),
          backgroundColor: semantic.success,
        ),
      );
  }

  Future<void> _handleClearCache(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);

    try {
      final db = ref.read(appDatabaseProvider);
      final avatarPath = ref.read(userProfileNotifierProvider).avatarPath;
      final service = ref.read(cacheCleanupServiceProvider);
      final result = await service.clearCache(
        db: db,
        activeAvatarPath: avatarPath,
      );
      PaintingBinding.instance.imageCache.clear();

      if (!context.mounted) return;
      HapticFeedback.lightImpact();

      final sizeText =
          DatabaseBackupService.formatFileSize(result.freedBytes);
      final message = result.deletedFiles > 0
          ? 'Cache dibersihkan: ${result.deletedFiles} file dihapus ($sizeText).'
          : 'Cache sudah bersih (tidak ada file sementara).';

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message, style: TextStyle(color: semantic.onSuccess)),
            backgroundColor: semantic.success,
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Gagal membersihkan cache: $e',
              style: TextStyle(color: scheme.onError),
            ),
            backgroundColor: scheme.error,
          ),
        );
    }
  }
}

class _BackupDatabaseSheet extends ConsumerStatefulWidget {
  const _BackupDatabaseSheet({required this.isDialog});

  final bool isDialog;

  static Future<DatabaseBackupOutcome?> show(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDialog = size.width >= kTabletBreakpoint;

    if (isDialog) {
      return showDialog<DatabaseBackupOutcome>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        builder: (dialogCtx) {
          final scheme = Theme.of(dialogCtx).colorScheme;
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 480,
                maxHeight: size.height * 0.85,
              ),
              child: const _BackupDatabaseSheet(isDialog: true),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<DatabaseBackupOutcome>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.85),
        child: const _BackupDatabaseSheet(isDialog: false),
      ),
    );
  }

  @override
  ConsumerState<_BackupDatabaseSheet> createState() =>
      _BackupDatabaseSheetState();
}

class _BackupDatabaseSheetState extends ConsumerState<_BackupDatabaseSheet> {
  ({int barangCount, int transaksiCount, int kategoriCount})? _counts;
  bool _loadingCounts = true;
  BackupDelivery? _busyDelivery;
  String? _errorMessage;
  late final String _previewFileName;

  @override
  void initState() {
    super.initState();
    _previewFileName = DatabaseBackupService.suggestedFileName();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      final db = ref.read(appDatabaseProvider);
      final counts = await db.getDatabaseCounts();
      if (!mounted) return;
      setState(() {
        _counts = counts;
        _loadingCounts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCounts = false);
    }
  }

  Future<void> _runBackup(BackupDelivery delivery) async {
    if (_busyDelivery != null) return;
    setState(() {
      _busyDelivery = delivery;
      _errorMessage = null;
    });

    try {
      final db = ref.read(appDatabaseProvider);
      final service = ref.read(databaseBackupServiceProvider);
      final outcome = await service.createAndDeliverBackup(
        db: db,
        delivery: delivery,
      );
      if (!mounted) return;
      if (outcome.cancelled) {
        setState(() => _busyDelivery = null);
        return;
      }
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(outcome);
    } on DatabaseBackupException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyDelivery = null;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busyDelivery = null;
        _errorMessage = 'Gagal membuat backup: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isBusy = _busyDelivery != null;

    return PopScope(
      canPop: !isBusy,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isDialog)
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: AppSpacing.md),
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              widget.isDialog ? AppSpacing.lg : AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Icon(Icons.cloud_upload_outlined, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Backup Database',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: 'Tutup',
                  onPressed: isBusy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan Data Saat Ini',
                          style: textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (_loadingCounts)
                          const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (_counts != null)
                          Text(
                            '${_counts!.barangCount} barang · '
                            '${_counts!.transaksiCount} transaksi · '
                            '${_counts!.kategoriCount} kategori',
                            style: AppTypography.tabular(
                              textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Icon(
                              Icons.storage_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                _previewFileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.tabular(
                                  textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Berkas backup (.sqlite) menyimpan seluruh data barang, '
                    'kategori, dan riwayat transaksi secara utuh. Pengaturan '
                    'tampilan/toko dan foto produk tidak disertakan.',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('backupSaveButton'),
                      onPressed: isBusy
                          ? null
                          : () => _runBackup(BackupDelivery.save),
                      icon: _busyDelivery == BackupDelivery.save
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.primary,
                              ),
                            )
                          : const Icon(Icons.save_alt_outlined, size: 18),
                      label: Text(
                        _busyDelivery == BackupDelivery.save
                            ? 'Menyimpan...'
                            : 'Simpan',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('backupShareButton'),
                      onPressed: isBusy
                          ? null
                          : () => _runBackup(BackupDelivery.share),
                      icon: _busyDelivery == BackupDelivery.share
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onSurfaceVariant,
                              ),
                            )
                          : const Icon(Icons.share_outlined, size: 18),
                      label: Text(
                        _busyDelivery == BackupDelivery.share
                            ? 'Menyiapkan...'
                            : 'Bagikan',
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RestoreConfirmDialog extends ConsumerStatefulWidget {
  const _RestoreConfirmDialog({required this.inspection});

  final DatabaseBackupInspection inspection;

  @override
  ConsumerState<_RestoreConfirmDialog> createState() =>
      _RestoreConfirmDialogState();
}

class _RestoreConfirmDialogState extends ConsumerState<_RestoreConfirmDialog> {
  bool _restoring = false;
  String? _errorMessage;

  Future<void> _confirmRestore() async {
    if (_restoring) return;
    setState(() {
      _restoring = true;
      _errorMessage = null;
    });

    try {
      final db = ref.read(appDatabaseProvider);
      final service = ref.read(databaseBackupServiceProvider);
      await service.restoreFromInspection(
        currentDb: db,
        inspection: widget.inspection,
      );

      // Kosongkan keranjang agar tidak ada ID barang lama tersisa, lalu muat
      // ulang AppDatabase & seluruh stream (Inventaris, Kategori, Riwayat).
      ref.read(cartProvider.notifier).clearCart();
      ref.invalidate(appDatabaseProvider);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DatabaseBackupException catch (e) {
      if (!mounted) return;
      ref.invalidate(appDatabaseProvider);
      setState(() {
        _restoring = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      ref.invalidate(appDatabaseProvider);
      setState(() {
        _restoring = false;
        _errorMessage = 'Gagal memulihkan data: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final info = widget.inspection;

    return PopScope(
      canPop: !_restoring,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.restore, color: scheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Konfirmasi Pulihkan Data',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: 'Tutup',
                      onPressed:
                          _restoring ? null : () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info.originalFileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${DatabaseBackupService.formatFileSize(info.fileSizeBytes)} · '
                        'Skema v${info.schemaVersion}',
                        style: AppTypography.tabular(
                          textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '${info.barangCount} barang · '
                        '${info.transaksiCount} transaksi · '
                        '${info.kategoriCount} kategori',
                        style: AppTypography.tabular(
                          textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: scheme.onErrorContainer,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Data barang, kategori, dan riwayat transaksi saat ini '
                          'akan digantikan sepenuhnya oleh berkas backup ini.',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _errorMessage!,
                    style: textTheme.bodySmall?.copyWith(color: scheme.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _restoring
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton.icon(
                      key: const ValueKey('confirmRestoreButton'),
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.error,
                        foregroundColor: scheme.onError,
                      ),
                      onPressed: _restoring ? null : _confirmRestore,
                      icon: _restoring
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onError,
                              ),
                            )
                          : const Icon(Icons.restore, size: 18),
                      label: Text(_restoring ? 'Memulihkan...' : 'Pulihkan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeColorChip extends StatelessWidget {
  const _ThemeColorChip({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final previewScheme = AppTheme.colorSchemeFor(
      preset: preset,
      brightness: theme.brightness,
    );

    return Semantics(
      button: true,
      selected: selected,
      label: 'Warna tema ${preset.label}',
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('themeColorChip_${preset.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: previewScheme.primary,
                    border: Border.all(
                      color: previewScheme.primaryContainer,
                      width: 2.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: selected
                      ? Icon(
                          Icons.check,
                          size: 14,
                          color: previewScheme.onPrimary,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  preset.label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
