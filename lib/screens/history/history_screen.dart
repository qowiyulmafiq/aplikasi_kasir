import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/app_database.dart';
import '../../providers/database_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/operational_settings_provider.dart';
import '../../providers/owner_pin_provider.dart';
import '../../providers/printer_settings_provider.dart';
import '../../providers/receipt_print_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../services/printer/printer_device.dart';
import '../../services/receipt_image_service.dart';
import '../../services/sales_export_service.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';
import 'widgets/sales_export_sheet.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedTransactionId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final existing = ref.read(historyCustomDateRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: existing ??
          DateTimeRange(
            start: DateTime(now.year, now.month, now.day),
            end: DateTime(now.year, now.month, now.day),
          ),
      helpText: 'Pilih Rentang Tanggal',
      cancelText: 'Batal',
      confirmText: 'Terapkan',
      saveText: 'Terapkan',
    );
    if (picked != null && mounted) {
      ref.read(historyCustomDateRangeProvider.notifier).setRange(picked);
      ref.read(historyDateFilterProvider.notifier).setFilter(DateFilter.custom);
    }
  }

  void _resetSearch() {
    _searchController.clear();
    ref.read(historySearchQueryProvider.notifier).setQuery('');
  }

  Future<void> _openExportSheet() async {
    final currentFilter = ref.read(historyDateFilterProvider);
    final customRange = ref.read(historyCustomDateRangeProvider);
    final outcome = await SalesExportSheet.show(
      context,
      initialFilter: currentFilter,
      initialCustomRange: customRange,
    );
    if (!mounted || outcome == null || outcome.cancelled) return;

    final message = outcome.delivery == SalesExportDelivery.save
        ? 'Laporan disimpan: ${outcome.fileName}'
        : 'Laporan siap dibagikan: ${outcome.fileName}';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _omzetLabel(DateFilter dateFilter, DateTimeRange? customRange) {
    switch (dateFilter) {
      case DateFilter.today:
        return 'Omzet (Hari Ini)';
      case DateFilter.yesterday:
        return 'Omzet (Kemarin)';
      case DateFilter.last7Days:
        return 'Omzet (7 Hari)';
      case DateFilter.thisMonth:
        return 'Omzet (Bulan Ini)';
      case DateFilter.custom:
        return customRange != null
            ? 'Omzet (${DateFormatter.formatDateRangeShort(customRange)})'
            : 'Omzet (Pilih Tanggal)';
      case DateFilter.all:
        return 'Omzet (Semua)';
    }
  }

  List<_DayGroup> _groupByDay(List<TransaksiData> transactions) {
    final List<_DayGroup> groups = [];
    for (final trx in transactions) {
      final d = trx.tanggalTransaksi;
      final dayKey = DateTime(d.year, d.month, d.day);
      if (groups.isEmpty || groups.last.day != dayKey) {
        groups.add(_DayGroup(day: dayKey, items: [trx]));
      } else {
        groups.last.items.add(trx);
      }
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsStreamProvider);
    final isInitialLoading =
        transactionsAsync.isLoading && !transactionsAsync.hasValue;
    final transactions = ref.watch(filteredTransactionsProvider);
    final revenue = ref.watch(filteredRevenueProvider);
    final count = ref.watch(filteredTransactionCountProvider);
    final breakdown = ref.watch(filteredPaymentBreakdownProvider);
    final dateFilter = ref.watch(historyDateFilterProvider);
    final customRange = ref.watch(historyCustomDateRangeProvider);
    final searchQuery = ref.watch(historySearchQueryProvider).trim();
    final isWide = useNavigationRail(MediaQuery.sizeOf(context));

    // Resolve active selection safely so filtered-out items never leave stale
    // references in the detail pane.
    TransaksiData? selectedTrx;
    if (transactions.isNotEmpty) {
      selectedTrx = transactions.cast<TransaksiData?>().firstWhere(
            (t) => t!.id == _selectedTransactionId,
            orElse: () => transactions.first,
          );
    }

    final omzetLabel = _omzetLabel(dateFilter, customRange);
    final groups = _groupByDay(transactions);

    // Flatten day headers + transaction rows for efficient ListView.builder.
    final List<Object> flatEntries = [];
    for (final group in groups) {
      flatEntries.add(group);
      flatEntries.addAll(group.items);
    }

    final masterPane = Column(
      children: [
        _buildSummaryHeader(
          context,
          revenue: revenue,
          count: count,
          omzetLabel: omzetLabel,
          breakdown: breakdown,
        ),
        _buildFilterSection(context, dateFilter, customRange),
        Expanded(
          child: isInitialLoading
              ? const Center(child: CircularProgressIndicator())
              : transactions.isEmpty
                  ? _buildEmptyListState(context,
                      isSearchEmpty: searchQuery.isNotEmpty)
                  : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                  itemCount: flatEntries.length,
                  itemBuilder: (context, index) {
                    final entry = flatEntries[index];
                    if (entry is _DayGroup) {
                      return _buildDayHeader(context, entry);
                    }
                    final trx = entry as TransaksiData;
                    final isSelected = isWide && selectedTrx?.id == trx.id;
                    return _buildTransactionCard(
                      context,
                      trx,
                      isWide: isWide,
                      isSelected: isSelected,
                    );
                  },
                ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        elevation: 0,
        actions: [
          if (isWide)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: TextButton.icon(
                key: const ValueKey('historyExportButton'),
                onPressed: _openExportSheet,
                icon: const Icon(Icons.file_download_outlined, size: 20),
                label: const Text('Ekspor'),
              ),
            )
          else
            IconButton(
              key: const ValueKey('historyExportButton'),
              tooltip: 'Ekspor Laporan',
              onPressed: _openExportSheet,
              icon: const Icon(Icons.file_download_outlined),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: isWide
          ? LayoutBuilder(
              builder: (context, constraints) {
                final leftWidth =
                    (constraints.maxWidth * 0.50).clamp(400.0, 620.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: leftWidth, child: masterPane),
                    const VerticalDivider(thickness: 1, width: 1),
                    Expanded(
                      child: ColoredBox(
                        color:
                            Theme.of(context).colorScheme.surfaceContainerLow,
                        child: selectedTrx == null
                            ? _buildEmptyDetailPane(context)
                            : _buildDetailLoader(
                                context,
                                selectedTrx,
                                isPane: true,
                              ),
                      ),
                    ),
                  ],
                );
              },
            )
          : masterPane,
    );
  }

  Widget _buildEmptyIcon(ColorScheme scheme, IconData icon) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 28, color: scheme.onSurfaceVariant),
    );
  }

  Widget _buildEmptyListState(
    BuildContext context, {
    required bool isSearchEmpty,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (isSearchEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildEmptyIcon(scheme, Icons.search_off),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Transaksi tidak ditemukan',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Coba periksa kembali ID transaksi yang dicari.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: _resetSearch,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reset Pencarian'),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEmptyIcon(scheme, Icons.receipt_long_outlined),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Belum ada transaksi',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Transaksi pada periode ini akan muncul di sini.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDetailPane(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildEmptyIcon(scheme, Icons.receipt_long_outlined),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pilih transaksi untuk melihat rincian',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryHeader(
    BuildContext context, {
    required int revenue,
    required int count,
    required String omzetLabel,
    required PaymentBreakdown breakdown,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final cardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: Container(
        key: const ValueKey('historyHeroSummaryCard'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    omzetLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.infoContainer,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 14,
                        color: semantic.onInfoContainer,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '$count transaksi',
                        style: AppTypography.tabular(
                          theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: semantic.onInfoContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.formatRupiah(revenue),
                maxLines: 1,
                style: AppTypography.tabular(
                  theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ),
            if (breakdown.hasAny) ...[
              const SizedBox(height: AppSpacing.md),
              _buildPaymentRatioBar(breakdown, scheme, semantic),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildPaymentMetric(
                    context,
                    semantic.success,
                    'Tunai',
                    breakdown.tunai,
                    scheme,
                  ),
                  _buildPaymentMetric(
                    context,
                    scheme.primary,
                    'QRIS/Transfer',
                    breakdown.qris,
                    scheme,
                  ),
                  if (breakdown.lainnya > 0)
                    _buildPaymentMetric(
                      context,
                      semantic.warning,
                      'Lainnya',
                      breakdown.lainnya,
                      scheme,
                    ),
                ],
              ),
            ],
            Consumer(builder: (context, ref, _) {
              final showGrossProfit = ref.watch(
                operationalSettingsNotifierProvider
                    .select((s) => s.showGrossProfit),
              );
              if (!showGrossProfit) return const SizedBox.shrink();
              final profitData =
                  ref.watch(filteredGrossProfitProvider).valueOrNull;
              if (profitData == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Row(
                  key: const ValueKey('historyGrossProfitRow'),
                  children: [
                    Icon(
                      Icons.trending_up,
                      size: 16,
                      color: semantic.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'Estimasi Laba Kotor: ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatRupiah(
                              profitData.grossProfit),
                          maxLines: 1,
                          style: AppTypography.tabular(
                            theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: profitData.grossProfit >= 0
                                  ? semantic.success
                                  : scheme.error,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentRatioBar(
    PaymentBreakdown breakdown,
    ColorScheme scheme,
    AppSemanticColors semantic,
  ) {
    final segments = <(int amount, Color color)>[
      if (breakdown.tunai > 0) (breakdown.tunai, semantic.success),
      if (breakdown.qris > 0) (breakdown.qris, scheme.primary),
      if (breakdown.lainnya > 0) (breakdown.lainnya, semantic.warning),
    ];
    final total = segments.fold<int>(0, (sum, s) => sum + s.$1);
    if (total <= 0) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: SizedBox(
        key: const ValueKey('historyPaymentRatioBar'),
        height: AppSpacing.xs,
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                flex: ((segments[i].$1 * 1000) / total).round().clamp(1, 1000),
                child: ColoredBox(
                  color: segments[i].$2,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMetric(
    BuildContext context,
    Color dotColor,
    String label,
    int amount,
    ColorScheme scheme,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSpacing.sm,
          height: AppSpacing.sm,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$label: ',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        Text(
          CurrencyFormatter.formatRupiah(amount),
          style: AppTypography.tabular(
            textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSection(
    BuildContext context,
    DateFilter currentFilter,
    DateTimeRange? customRange,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari ID Transaksi...',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            tooltip: 'Reset Pencarian',
                            onPressed: _resetSearch,
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: BorderSide(color: scheme.outlineVariant),
                    ),
                    filled: true,
                    fillColor: cardSurface,
                  ),
                  onChanged: (value) {
                    setState(() {});
                    ref
                        .read(historySearchQueryProvider.notifier)
                        .setQuery(value);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                decoration: BoxDecoration(
                  color: cardSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<DateFilter>(
                    value: currentFilter,
                    isDense: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    icon: const Icon(Icons.filter_list, size: 18),
                    style: Theme.of(context).textTheme.bodyMedium,
                    onChanged: (DateFilter? newValue) {
                      if (newValue == null) return;
                      if (newValue == DateFilter.custom) {
                        _pickCustomDateRange();
                      } else {
                        ref
                            .read(historyDateFilterProvider.notifier)
                            .setFilter(newValue);
                      }
                    },
                    items: const [
                      DropdownMenuItem(
                        value: DateFilter.today,
                        child: Text('Hari Ini'),
                      ),
                      DropdownMenuItem(
                        value: DateFilter.yesterday,
                        child: Text('Kemarin'),
                      ),
                      DropdownMenuItem(
                        value: DateFilter.last7Days,
                        child: Text('7 Hari'),
                      ),
                      DropdownMenuItem(
                        value: DateFilter.thisMonth,
                        child: Text('Bulan Ini'),
                      ),
                      DropdownMenuItem(
                        value: DateFilter.custom,
                        child: Text('Pilih Tanggal'),
                      ),
                      DropdownMenuItem(
                        value: DateFilter.all,
                        child: Text('Semua'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (currentFilter == DateFilter.custom && customRange != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: Icon(Icons.date_range, size: 16, color: scheme.primary),
                label: Text(
                  DateFormatter.formatDateRangeShort(customRange),
                  style: theme.textTheme.labelMedium,
                ),
                visualDensity: VisualDensity.compact,
                onPressed: _pickCustomDateRange,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDayHeader(BuildContext context, _DayGroup group) {
    final scheme = Theme.of(context).colorScheme;
    final daySubtotal = group.activeSubtotal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormatter.formatDayHeaderId(group.day),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            CurrencyFormatter.formatRupiah(daySubtotal),
            style: AppTypography.tabular(
              Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final isCancelled = status == 'dibatalkan';
    final scheme = Theme.of(context).colorScheme;
    final semantic = AppSemanticColors.of(context);
    final bg = isCancelled ? scheme.errorContainer : semantic.successContainer;
    final fg =
        isCancelled ? scheme.onErrorContainer : semantic.onSuccessContainer;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        isCancelled ? 'Dibatalkan' : 'Selesai',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    TransaksiData trx, {
    required bool isWide,
    required bool isSelected,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isCancelled = !isTransactionActive(trx);
    final defaultCardSurface = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      elevation: 0,
      color: isSelected
          ? scheme.primaryContainer
          : (isCancelled ? scheme.surfaceContainerLow : defaultCardSurface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () {
          if (isWide) {
            setState(() => _selectedTransactionId = trx.id);
          } else {
            _showTransactionDetail(context, trx);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isCancelled
                    ? scheme.errorContainer
                    : (isSelected ? scheme.primary : scheme.primaryContainer),
                child: Icon(
                  isCancelled ? Icons.cancel_outlined : Icons.receipt_outlined,
                  size: 18,
                  color: isCancelled
                      ? scheme.onErrorContainer
                      : (isSelected
                          ? scheme.onPrimary
                          : scheme.onPrimaryContainer),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#TRX-${trx.id.toString().padLeft(4, '0')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabular(
                        theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isCancelled
                              ? scheme.onSurfaceVariant
                              : (isSelected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      DateFormatter.formatDateTimeId(trx.tanggalTransaksi),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isSelected
                            ? scheme.onPrimaryContainer.withValues(alpha: 0.8)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatRupiah(trx.totalHarga),
                    style: AppTypography.tabular(
                      theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration:
                            isCancelled ? TextDecoration.lineThrough : null,
                        color: isCancelled
                            ? scheme.onSurfaceVariant
                            : (isSelected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _buildStatusBadge(context, trx.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCancelDialog(
    BuildContext context,
    TransaksiData trx, {
    required bool closeSheetAfterCancel,
  }) async {
    final allowed = await verifyOwnerPinIfEnabled(
      context,
      ref,
      actionLabel: 'membatalkan transaksi',
    );
    if (!allowed || !context.mounted) return;

    final trxId = '#TRX-${trx.id.toString().padLeft(4, '0')}';
    bool kembalikanStok = true;

    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      builder: (dialogCtx) {
        final scheme = Theme.of(dialogCtx).colorScheme;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cancel_outlined, color: scheme.error),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Batalkan Transaksi',
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            tooltip: 'Tutup',
                            onPressed: () => Navigator.of(ctx).pop(false),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Status transaksi $trxId akan diubah menjadi Dibatalkan '
                        '(tetap tercatat di riwayat, namun tidak dihitung dalam '
                        'Total Omzet).',
                        style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: kembalikanStok,
                        onChanged: (val) {
                          setDialogState(() => kembalikanStok = val ?? true);
                        },
                        title: Text(
                          'Kembalikan stok barang (restock)',
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          'Tambahkan kembali jumlah item transaksi ke stok inventaris',
                          style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: scheme.error,
                              foregroundColor: scheme.onError,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Ya, Batalkan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    final db = ref.read(appDatabaseProvider);
    final updated = await db.batalkanTransaksi(
      trx.id,
      kembalikanStok: kembalikanStok,
    );

    if (!context.mounted) return;
    if (closeSheetAfterCancel) {
      Navigator.of(context).pop();
    }
    if (updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kembalikanStok
                ? 'Transaksi $trxId dibatalkan dan stok dikembalikan.'
                : 'Transaksi $trxId berhasil dibatalkan.',
          ),
        ),
      );
    }
  }

  void _showTransactionDetail(BuildContext context, TransaksiData trx) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return _buildDetailLoader(
              sheetCtx,
              trx,
              scrollController: scrollController,
              isPane: false,
            );
          },
        );
      },
    );
  }

  Widget _buildDetailLoader(
    BuildContext context,
    TransaksiData trx, {
    ScrollController? scrollController,
    required bool isPane,
  }) {
    final db = ref.read(appDatabaseProvider);
    return FutureBuilder<List<DetailTransaksiWithBarang>>(
      key: ValueKey('trx_detail_${trx.id}_${trx.status}'),
      future: db.getDetailTransaksi(trx.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Gagal memuat detail transaksi'));
        }

        final details = snapshot.data ?? [];

        return _buildDetailSheet(
          context,
          trx,
          details,
          scrollController: scrollController,
          isPane: isPane,
        );
      },
    );
  }

  Widget _buildDetailSheet(
    BuildContext context,
    TransaksiData trx,
    List<DetailTransaksiWithBarang> details, {
    ScrollController? scrollController,
    required bool isPane,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isCancelled = !isTransactionActive(trx);
    final metodeLabel = trx.metodePembayaran == null
        ? null
        : (trx.metodePembayaran!.toLowerCase() == 'qris'
            ? 'QRIS / Transfer'
            : 'Tunai');

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isPane)
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Detail Transaksi',
              style: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
            ),
            _buildStatusBadge(context, trx.status),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'ID Transaksi: #TRX-${trx.id.toString().padLeft(4, '0')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tabular(textTheme.bodySmall),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              DateFormatter.formatDateTimeId(trx.tanggalTransaksi),
              maxLines: 1,
              textAlign: TextAlign.right,
              style: textTheme.bodySmall,
            ),
          ],
        ),
        if (metodeLabel != null || trx.namaKasir != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              if (metodeLabel != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Metode: ',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      metodeLabel,
                      style: textTheme.labelMedium,
                    ),
                  ],
                ),
              if (trx.namaKasir != null && trx.namaKasir!.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Kasir: ',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      trx.namaKasir!,
                      style: textTheme.labelMedium,
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (isCancelled && trx.dibatalkanPada != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Dibatalkan pada: ${DateFormatter.formatDateTimeId(trx.dibatalkanPada!)}',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        if (trx.catatan != null && trx.catatan!.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              'Catatan: ${trx.catatan!.trim()}',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
        const _DashedDivider(verticalPadding: AppSpacing.md),

        // Scrollable item list only; header & footer stay pinned.
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            itemCount: details.length,
            itemBuilder: (context, index) {
              final item = details[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nama,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${item.detail.kuantitas} x ${CurrencyFormatter.formatRupiah(item.detail.hargaSatuan)}',
                            style: AppTypography.tabular(
                              textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        CurrencyFormatter.formatRupiah(item.detail.subtotal),
                        textAlign: TextAlign.right,
                        style: AppTypography.tabular(
                          const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Pinned footer: totals + action buttons inside SafeArea.
        SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _DashedDivider(verticalPadding: AppSpacing.md),
              if (trx.subtotal != null &&
                  ((trx.diskon ?? 0) > 0 || (trx.pajak ?? 0) > 0)) ...[
                _buildSnapshotRow(
                  context,
                  'Subtotal',
                  CurrencyFormatter.formatRupiah(trx.subtotal!),
                  scheme,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if ((trx.diskon ?? 0) > 0) ...[
                _buildSnapshotRow(
                  context,
                  'Diskon',
                  '-${CurrencyFormatter.formatRupiah(trx.diskon!)}',
                  scheme,
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (trx.subtotal != null && (trx.pajak ?? 0) > 0) ...[
                _buildSnapshotRow(
                  context,
                  trx.persentasePajak != null && trx.persentasePajak! > 0
                      ? 'Pajak (${trx.persentasePajak!.toStringAsFixed(trx.persentasePajak!.truncateToDouble() == trx.persentasePajak ? 0 : 1)}%)'
                      : 'Pajak',
                  CurrencyFormatter.formatRupiah(trx.pajak!),
                  scheme,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total Pembayaran',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    CurrencyFormatter.formatRupiah(trx.totalHarga),
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    style: AppTypography.tabular(
                      textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        decoration:
                            isCancelled ? TextDecoration.lineThrough : null,
                        color: isCancelled
                            ? scheme.onSurfaceVariant
                            : scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              if (trx.nominalBayar != null) ...[
                const SizedBox(height: AppSpacing.xs),
                _buildSnapshotRow(
                  context,
                  'Dibayar',
                  CurrencyFormatter.formatRupiah(trx.nominalBayar!),
                  scheme,
                ),
              ],
              if (trx.kembalian != null && trx.kembalian! > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                _buildSnapshotRow(
                  context,
                  'Kembalian',
                  CurrencyFormatter.formatRupiah(trx.kembalian!),
                  scheme,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _ShareReceiptPdfButton(transactionId: trx.id),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: _ReprintReceiptButton(transactionId: trx.id),
                  ),
                ],
              ),
              if (!isCancelled) ...[
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showCancelDialog(
                      context,
                      trx,
                      closeSheetAfterCancel: !isPane,
                    ),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Batalkan Transaksi'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error),
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.md,
                      ),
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
      ],
    );

    if (isPane) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final receiptSurface =
          isDark ? scheme.surfaceContainer : scheme.surfaceContainerLowest;
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Container(
              key: const ValueKey('historyDetailCard'),
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: receiptSurface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: content,
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: content,
      ),
    );
  }

  Widget _buildSnapshotRow(
    BuildContext context,
    String label,
    String value,
    ColorScheme scheme,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        Text(
          value,
          style: AppTypography.tabular(textTheme.labelMedium),
        ),
      ],
    );
  }
}

class _DayGroup {
  final DateTime day;
  final List<TransaksiData> items;

  _DayGroup({required this.day, required this.items});

  int get activeSubtotal =>
      items.where(isTransactionActive).fold(0, (sum, t) => sum + t.totalHarga);
}

/// Garis pemisah putus-putus halus bergaya struk kasir.
class _DashedDivider extends StatelessWidget {
  const _DashedDivider({this.verticalPadding = AppSpacing.md});

  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.outlineVariant;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (!width.isFinite || width <= 0) {
            return Divider(height: 1, color: color);
          }
          const dashWidth = 4.0;
          const dashGap = 4.0;
          final count = (width / (dashWidth + dashGap)).floor().clamp(1, 200);
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) => SizedBox(
                width: dashWidth,
                height: 1,
                child: ColoredBox(color: color),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Tombol cetak ulang struk dari snapshot transaksi di riwayat.
class _ReprintReceiptButton extends ConsumerStatefulWidget {
  const _ReprintReceiptButton({required this.transactionId});

  final int transactionId;

  @override
  ConsumerState<_ReprintReceiptButton> createState() =>
      _ReprintReceiptButtonState();
}

class _ReprintReceiptButtonState extends ConsumerState<_ReprintReceiptButton> {
  bool _printing = false;

  Future<void> _print() async {
    if (_printing) return;
    setState(() => _printing = true);

    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    final service = ref.read(receiptPrintServiceProvider);
    final printerNotifier = ref.read(printerSettingsNotifierProvider.notifier);
    final storeNotifier = ref.read(storeSettingsNotifierProvider.notifier);

    String message;
    bool failed = false;
    try {
      final printer = await printerNotifier.ensureLoaded();
      final store = await storeNotifier.ensureLoaded();
      await service.printTransaction(
        transactionId: widget.transactionId,
        printer: printer,
        store: store,
      );
      message = 'Struk berhasil dicetak.';
    } on PrinterException catch (e) {
      failed = true;
      message = e.message;
    } catch (e) {
      failed = true;
      message = 'Gagal mencetak struk: $e';
    }

    if (!mounted) return;
    setState(() => _printing = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed ? scheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Mulai muat preferensi lebih awal dan tahan provider selama tombol hidup.
    ref.watch(printerSettingsNotifierProvider);
    ref.watch(storeSettingsNotifierProvider);
    return FilledButton.icon(
      onPressed: _printing ? null : _print,
      icon: _printing
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.print_outlined, size: 18),
      label: const Text(
        'Cetak Struk',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}

/// Tombol bagikan struk digital (gambar PNG) dari riwayat transaksi.
class _ShareReceiptPdfButton extends ConsumerStatefulWidget {
  const _ShareReceiptPdfButton({required this.transactionId});

  final int transactionId;

  @override
  ConsumerState<_ShareReceiptPdfButton> createState() =>
      _ShareReceiptPdfButtonState();
}

class _ShareReceiptPdfButtonState
    extends ConsumerState<_ShareReceiptPdfButton> {
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final scheme = Theme.of(context).colorScheme;
    try {
      await shareTransactionReceiptImage(
        ref: ref,
        transactionId: widget.transactionId,
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal membagikan struk: $e'),
          backgroundColor: scheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const ValueKey('historyShareReceiptPdfButton'),
      onPressed: _busy ? null : _share,
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.share_outlined, size: 18),
      label: const Text(
        'Bagikan',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.md,
          horizontal: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}
