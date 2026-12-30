import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/layout/cashier_breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/database_provider.dart';
import '../../../providers/history_provider.dart';
import '../../../providers/store_settings_provider.dart';
import '../../../services/sales_export_service.dart';
import '../../../utils/currency_formatter.dart';
import '../../../utils/date_formatter.dart';
import '../../../widgets/app_choice_chip.dart';

class SalesExportSheet extends ConsumerStatefulWidget {
  const SalesExportSheet({
    super.key,
    required this.initialFilter,
    required this.isDialog,
    this.initialCustomRange,
  });

  final DateFilter initialFilter;
  final DateTimeRange? initialCustomRange;
  final bool isDialog;

  static Future<SalesExportOutcome?> show(
    BuildContext context, {
    required DateFilter initialFilter,
    DateTimeRange? initialCustomRange,
  }) {
    final size = MediaQuery.sizeOf(context);
    final isDialog = size.width >= kTabletBreakpoint;

    if (isDialog) {
      return showDialog<SalesExportOutcome>(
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
                maxWidth: 520,
                maxHeight: size.height * 0.85,
              ),
              child: SalesExportSheet(
                initialFilter: initialFilter,
                initialCustomRange: initialCustomRange,
                isDialog: true,
              ),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<SalesExportOutcome>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetCtx) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: size.height * 0.90),
          child: SalesExportSheet(
            initialFilter: initialFilter,
            initialCustomRange: initialCustomRange,
            isDialog: false,
          ),
        );
      },
    );
  }

  @override
  ConsumerState<SalesExportSheet> createState() => _SalesExportSheetState();
}

class _SalesExportSheetState extends ConsumerState<SalesExportSheet> {
  late DateFilter _dateFilter;
  DateTimeRange? _customRange;
  SalesExportFormat _format = SalesExportFormat.pdf;
  bool _includeItemDetails = true;
  bool _includeCancelled = false;
  SalesExportDelivery? _busyDelivery;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _dateFilter = widget.initialFilter;
    _customRange = widget.initialCustomRange;
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: today,
      initialDateRange: _customRange ?? DateTimeRange(start: today, end: today),
      helpText: 'Pilih Rentang Tanggal Ekspor',
      cancelText: 'Batal',
      confirmText: 'Terapkan',
      saveText: 'Terapkan',
    );
    if (picked != null && mounted) {
      setState(() {
        _customRange = picked;
        _dateFilter = DateFilter.custom;
        _errorMessage = null;
      });
    }
  }

  Future<void> _runExport(SalesExportDelivery delivery) async {
    if (_busyDelivery != null) return;
    setState(() {
      _busyDelivery = delivery;
      _errorMessage = null;
    });

    try {
      final db = ref.read(appDatabaseProvider);
      final allTransactions =
          ref.read(transactionsStreamProvider).valueOrNull ?? [];
      final store =
          await ref.read(storeSettingsNotifierProvider.notifier).ensureLoaded();
      final service = ref.read(salesExportServiceProvider);

      final report = await service.loadReport(
        db: db,
        allTransactions: allTransactions,
        store: store,
        dateFilter: _dateFilter,
        customRange: _customRange,
        includeCancelled: _includeCancelled,
        includeItemDetails: _includeItemDetails,
      );

      final outcome = await service.exportAndDeliver(
        report: report,
        format: _format,
        delivery: delivery,
      );

      if (!mounted) return;
      if (outcome.cancelled) {
        setState(() => _busyDelivery = null);
        return;
      }

      Navigator.of(context).pop(outcome);
    } on SalesExportException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyDelivery = null;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busyDelivery = null;
        _errorMessage = 'Gagal mengekspor laporan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final cardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    final allTransactions =
        ref.watch(transactionsStreamProvider).valueOrNull ?? [];
    final store = ref.watch(storeSettingsNotifierProvider);

    final preview = SalesExportService.buildReport(
      allTransactions: allTransactions,
      store: store,
      dateFilter: _dateFilter,
      customRange: _customRange,
      includeCancelled: _includeCancelled,
      includeItemDetails: _includeItemDetails,
    );
    final isEmpty = preview.transactions.isEmpty;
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

        // Header
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            widget.isDialog ? AppSpacing.lg : AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(Icons.file_download_outlined, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(
                child: Text(
                  'Ekspor Laporan Penjualan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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

        // Scrollable body
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Preview ringkasan periode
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
                        preview.periodLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              CurrencyFormatter.formatRupiah(
                                preview.totalRevenue,
                              ),
                              style: AppTypography.tabular(
                                TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: semantic.success,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            preview.totalCancelledInPeriod > 0
                                ? '${preview.activeCount} aktif · '
                                    '${preview.totalCancelledInPeriod} batal'
                                : '${preview.activeCount} transaksi',
                            style: AppTypography.tabular(
                              TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (isEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Belum ada transaksi yang dapat diekspor pada periode ini.',
                          style: TextStyle(
                            fontSize: 12,
                            color: semantic.warning,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ] else ...[
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Icon(
                              Icons.insert_drive_file_outlined,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                preview.suggestedFileName(_format),
                                key: const ValueKey('exportPreviewFileName'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.tabular(
                                  TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Rentang Waktu',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _buildPeriodChip('Hari Ini', DateFilter.today),
                    _buildPeriodChip('Kemarin', DateFilter.yesterday),
                    _buildPeriodChip('7 Hari', DateFilter.last7Days),
                    _buildPeriodChip('Bulan Ini', DateFilter.thisMonth),
                    AppChoiceChip(
                      label: (_dateFilter == DateFilter.custom &&
                              _customRange != null)
                          ? DateFormatter.formatDateRangeShort(_customRange!)
                          : 'Pilih Tanggal',
                      icon: Icons.date_range,
                      selected: _dateFilter == DateFilter.custom,
                      onSelected: (_) {
                        if (isBusy) return;
                        _pickCustomDateRange();
                      },
                    ),
                    _buildPeriodChip('Semua', DateFilter.all),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Format File',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _buildFormatCard(
                        context,
                        format: SalesExportFormat.pdf,
                        icon: Icons.picture_as_pdf_outlined,
                        shortLabel: 'PDF',
                        hint: 'Siap cetak',
                        cardSurface: cardSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _buildFormatCard(
                        context,
                        format: SalesExportFormat.excel,
                        icon: Icons.table_chart_outlined,
                        shortLabel: 'Excel',
                        hint: '.xlsx',
                        cardSurface: cardSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _buildFormatCard(
                        context,
                        format: SalesExportFormat.csv,
                        icon: Icons.description_outlined,
                        shortLabel: 'CSV',
                        hint: '.csv',
                        cardSurface: cardSurface,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.lg),
                Material(
                  color: cardSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _includeItemDetails,
                        onChanged: isBusy
                            ? null
                            : (val) => setState(
                                  () => _includeItemDetails = val ?? true,
                                ),
                        title: const Text(
                          'Sertakan rincian item terjual',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Menampilkan daftar barang per transaksi',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _includeCancelled,
                        onChanged: isBusy
                            ? null
                            : (val) => setState(
                                  () => _includeCancelled = val ?? false,
                                ),
                        title: const Text(
                          'Sertakan transaksi dibatalkan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Tetap tidak dihitung ke Total Omzet',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Pinned footer: Simpan & Bagikan
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('exportSaveButton'),
                    onPressed: (isEmpty || isBusy)
                        ? null
                        : () => _runExport(SalesExportDelivery.save),
                    icon: _busyDelivery == SalesExportDelivery.save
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
                      _busyDelivery == SalesExportDelivery.save
                          ? 'Menyimpan...'
                          : 'Simpan',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('exportShareButton'),
                    onPressed: (isEmpty || isBusy)
                        ? null
                        : () => _runExport(SalesExportDelivery.share),
                    icon: _busyDelivery == SalesExportDelivery.share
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
                      _busyDelivery == SalesExportDelivery.share
                          ? 'Menyiapkan...'
                          : 'Bagikan',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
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

  Widget _buildPeriodChip(String label, DateFilter filter) {
    return AppChoiceChip(
      label: label,
      selected: _dateFilter == filter,
      onSelected: (_) {
        if (_busyDelivery != null) return;
        setState(() {
          _dateFilter = filter;
          _errorMessage = null;
        });
      },
    );
  }

  Widget _buildFormatCard(
    BuildContext context, {
    required SalesExportFormat format,
    required IconData icon,
    required String shortLabel,
    required String hint,
    required Color cardSurface,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _format == format;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Format $shortLabel, $hint',
      child: Material(
        color: selected ? scheme.primaryContainer : cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('exportFormat_${format.name}'),
          onTap: _busyDelivery != null
              ? null
              : () => setState(() {
                    _format = format;
                    _errorMessage = null;
                  }),
          child: Stack(
            children: [
              SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 22,
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        shortLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                      Text(
                        hint,
                        style: TextStyle(
                          fontSize: 11,
                          color: selected
                              ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: Icon(
                    Icons.check_circle,
                    size: 16,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
