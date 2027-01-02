import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/layout/cashier_breakpoints.dart';
import '../core/theme/app_theme.dart';
import '../providers/cloudflare_sync_provider.dart';
import '../services/cloudflare_sync_service.dart';
import 'custom_text_field.dart';

class CloudflareSyncDialog extends ConsumerStatefulWidget {
  final bool isDialog;

  const CloudflareSyncDialog({super.key, this.isDialog = false});

  static Future<void> show(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.width >= kTabletBreakpoint) {
      return showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: size.height * 0.88,
            ),
            child: const CloudflareSyncDialog(isDialog: true),
          ),
        ),
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: size.height * 0.9),
        child: const CloudflareSyncDialog(),
      ),
    );
  }

  @override
  ConsumerState<CloudflareSyncDialog> createState() =>
      _CloudflareSyncDialogState();
}

class _CloudflareSyncDialogState extends ConsumerState<CloudflareSyncDialog> {
  late final TextEditingController _urlController;
  late final TextEditingController _tokenController;
  late final TextEditingController _storeIdController;
  bool _obscureToken = true;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    final current = ref.read(cloudflareSyncProvider);
    _urlController = TextEditingController(text: current.workerUrl);
    _tokenController = TextEditingController(text: current.apiToken);
    _storeIdController = TextEditingController(
      text: current.storeId == 'default' ? '' : current.storeId,
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tokenController.dispose();
    _storeIdController.dispose();
    super.dispose();
  }

  String? _validateInputs({bool requireStoreIdCheck = true}) {
    final normalizedUrl =
        CloudflareSyncService.normalizeWorkerUrl(_urlController.text);
    if (normalizedUrl == null) {
      return 'URL Worker tidak valid. Contoh: https://kasir-kulo-sync.akun.workers.dev';
    }
    if (_tokenController.text.trim().isEmpty) {
      return 'API Token wajib diisi.';
    }
    if (requireStoreIdCheck &&
        CloudflareSyncService.normalizeStoreId(_storeIdController.text) ==
            null) {
      return 'ID Toko hanya boleh huruf, angka, tanda hubung (-), atau garis bawah (_).';
    }
    return null;
  }

  Future<void> _handleTestConnection() async {
    final validation = _validateInputs(requireStoreIdCheck: false);
    if (validation != null) {
      setState(() => _localValidationError = validation);
      return;
    }
    setState(() => _localValidationError = null);

    final result = await ref
        .read(cloudflareSyncProvider.notifier)
        .testConnection(
          workerUrl: _urlController.text,
          apiToken: _tokenController.text,
        );

    if (!mounted) return;
    if (result.success) HapticFeedback.lightImpact();
  }

  Future<void> _handleSaveAndSync() async {
    final validation = _validateInputs();
    if (validation != null) {
      setState(() => _localValidationError = validation);
      return;
    }
    setState(() => _localValidationError = null);

    final notifier = ref.read(cloudflareSyncProvider.notifier);
    await notifier.saveConfig(
      workerUrl: _urlController.text,
      apiToken: _tokenController.text,
      storeId: _storeIdController.text,
    );

    if (!mounted) return;
    final result = await notifier.syncNow();
    if (!mounted) return;

    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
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

    if (result.success) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleDisconnect() async {
    await ref.read(cloudflareSyncProvider.notifier).clearConfig();
    if (!mounted) return;
    _urlController.clear();
    _tokenController.clear();
    _storeIdController.clear();
    setState(() => _localValidationError = null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Konfigurasi Cloudflare D1 telah diputus.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final syncState = ref.watch(cloudflareSyncProvider);
    final isDialog = widget.isDialog;
    final bottomInset =
        isDialog ? 0.0 : MediaQuery.of(context).viewInsets.bottom;

    final containerColor = theme.brightness == Brightness.dark
        ? (isDialog
            ? colorScheme.surfaceContainer
            : colorScheme.surfaceContainerLow)
        : colorScheme.surfaceContainerLowest;

    final errorText = _localValidationError ?? syncState.lastError;
    final successText =
        errorText == null ? syncState.lastMessage : null;

    return PopScope(
      canPop: !syncState.isBusy,
      child: Container(
        decoration: BoxDecoration(
          color: containerColor,
          border:
              isDialog ? Border.all(color: colorScheme.outlineVariant) : null,
          borderRadius: isDialog
              ? BorderRadius.circular(AppRadius.lg)
              : const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg + bottomInset,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isDialog) ...[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // Header
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.cloud_sync_outlined,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sinkronisasi Cloudflare D1',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          syncState.lastSyncTime != null
                              ? 'Terakhir: ${syncState.lastSyncTime}'
                              : 'Sinkronkan barang, kategori & transaksi',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Tutup',
                    onPressed: syncState.isBusy
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Input Worker URL
              CustomTextField(
                key: const ValueKey('cloudflareUrlField'),
                label: 'URL Cloudflare Worker',
                hintText: 'https://kasir-kulo-sync.subdomain.workers.dev',
                controller: _urlController,
                keyboardType: TextInputType.url,
                prefixIcon: const Icon(Icons.link),
                suffixIcon: _urlController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Hapus URL',
                        onPressed: syncState.isBusy
                            ? null
                            : () {
                                _urlController.clear();
                                setState(() {});
                              },
                      )
                    : null,
                onChanged: (_) => setState(() => _localValidationError = null),
              ),
              const SizedBox(height: AppSpacing.md),

              // Input API Token
              CustomTextField(
                key: const ValueKey('cloudflareTokenField'),
                label: 'API Token (Secret)',
                hintText: 'Masukkan API_TOKEN dari Worker Anda',
                controller: _tokenController,
                obscureText: _obscureToken,
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureToken
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  tooltip: _obscureToken ? 'Tampilkan token' : 'Sembunyikan token',
                  onPressed: () =>
                      setState(() => _obscureToken = !_obscureToken),
                ),
                onChanged: (_) => setState(() => _localValidationError = null),
              ),
              const SizedBox(height: AppSpacing.md),

              // Input Store ID (optional)
              CustomTextField(
                key: const ValueKey('cloudflareStoreIdField'),
                label: 'ID Toko (Opsional)',
                hintText: 'default',
                controller: _storeIdController,
                prefixIcon: const Icon(Icons.storefront_outlined),
                onChanged: (_) => setState(() => _localValidationError = null),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Biarkan kosong untuk "default". Mengganti URL Worker atau ID Toko '
                'akan memuat ulang sinkronisasi penuh ke database tujuan.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Error / Success Banner
              if (errorText != null)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          errorText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (successText != null)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: semantic.successContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: semantic.onSuccessContainer,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          successText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.onSuccessContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      key: const ValueKey('cloudflareTestButton'),
                      onPressed:
                          syncState.isBusy ? null : _handleTestConnection,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      icon: syncState.isTesting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.primary,
                              ),
                            )
                          : const Icon(Icons.wifi_tethering, size: 18),
                      label: Text(
                        syncState.isTesting ? 'Menguji...' : 'Tes Koneksi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      key: const ValueKey('cloudflareSaveSyncButton'),
                      onPressed: syncState.isBusy ? null : _handleSaveAndSync,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      icon: syncState.isSyncing
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            )
                          : const Icon(Icons.cloud_sync, size: 18),
                      label: Text(
                        syncState.isSyncing
                            ? 'Menyinkronkan...'
                            : 'Simpan & Sinkronkan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),

              if (syncState.isConfigured) ...[
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey('cloudflareDisconnectButton'),
                    onPressed: syncState.isBusy ? null : _handleDisconnect,
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.error,
                    ),
                    icon: const Icon(Icons.link_off, size: 18),
                    label: const Text('Putuskan Koneksi'),
                  ),
                ),
              ],
            ],
          ),
        ),
        ),
      ),
    );
  }
}
