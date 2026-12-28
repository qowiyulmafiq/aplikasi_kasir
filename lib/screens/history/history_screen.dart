import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../data/database/app_database.dart';
import '../../providers/database_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/printer_settings_provider.dart';
import '../../providers/receipt_print_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../services/printer/printer_device.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/date_formatter.dart';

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
          child: transactions.isEmpty
              ? _buildEmptyListState(context, isSearchEmpty: searchQuery.isNotEmpty)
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
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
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
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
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

  Widget _buildEmptyListState(
    BuildContext context, {
    required bool isSearchEmpty,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (isSearchEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off, size: 52, color: scheme.outlineVariant),
              const SizedBox(height: 12),
              Text(
                'Transaksi tidak ditemukan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Coba periksa kembali ID transaksi yang dicari.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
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
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 52,
              color: scheme.outlineVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada transaksi',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Transaksi pada periode ini akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDetailPane(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 56,
            color: scheme.outlineVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Pilih transaksi untuk melihat rincian',
            style: TextStyle(
              fontSize: 15,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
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
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      color: scheme.primary.withValues(alpha: 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildSummaryCard(
                  context,
                  omzetLabel,
                  CurrencyFormatter.formatRupiah(revenue),
                  Icons.monetization_on,
                  Colors.green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _buildSummaryCard(
                  context,
                  'Transaksi Aktif',
                  count.toString(),
                  Icons.receipt_long,
                  Colors.blue,
                ),
              ),
            ],
          ),
          if (breakdown.hasAny) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _buildPaymentMetric(
                    Icons.payments_outlined,
                    'Tunai',
                    breakdown.tunai,
                    scheme,
                  ),
                  _buildPaymentMetric(
                    Icons.qr_code_2,
                    'QRIS/Transfer',
                    breakdown.qris,
                    scheme,
                  ),
                  if (breakdown.lainnya > 0)
                    _buildPaymentMetric(
                      Icons.account_balance_wallet_outlined,
                      'Lainnya',
                      breakdown.lainnya,
                      scheme,
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentMetric(
    IconData icon,
    String label,
    int amount,
    ColorScheme scheme,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
        ),
        Text(
          CurrencyFormatter.formatRupiah(amount),
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(
    BuildContext context,
    DateFilter currentFilter,
    DateTimeRange? customRange,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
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
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: scheme.surfaceContainerHighest,
                  ),
                  onChanged: (value) {
                    setState(() {});
                    ref.read(historySearchQueryProvider.notifier).setQuery(value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(12),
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
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: Icon(Icons.date_range, size: 16, color: scheme.primary),
                label: Text(
                  DateFormatter.formatDateRangeShort(customRange),
                  style: const TextStyle(fontSize: 12),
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
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormatter.formatDayHeaderId(group.day),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            CurrencyFormatter.formatRupiah(daySubtotal),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status) {
    final isCancelled = status == 'dibatalkan';
    final scheme = Theme.of(context).colorScheme;
    final bg = isCancelled
        ? scheme.errorContainer
        : Colors.green.withValues(alpha: 0.14);
    final fg = isCancelled ? scheme.onErrorContainer : Colors.green.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isCancelled ? 'Dibatalkan' : 'Selesai',
        style: TextStyle(
          color: fg,
          fontSize: 10.5,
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
    final scheme = Theme.of(context).colorScheme;
    final isCancelled = !isTransactionActive(trx);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: isSelected
          ? scheme.primaryContainer
          : (isCancelled
              ? scheme.surfaceContainerLow
              : scheme.surfaceContainerLowest),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (isWide) {
            setState(() => _selectedTransactionId = trx.id);
          } else {
            _showTransactionDetail(context, trx);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isCancelled
                    ? scheme.errorContainer.withValues(alpha: 0.6)
                    : scheme.primary.withValues(alpha: 0.12),
                child: Icon(
                  isCancelled ? Icons.cancel_outlined : Icons.receipt,
                  size: 18,
                  color: isCancelled ? scheme.error : scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#TRX-${trx.id.toString().padLeft(4, '0')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                        color: isCancelled ? scheme.onSurfaceVariant : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormatter.formatDateTimeId(trx.tanggalTransaksi),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatRupiah(trx.totalHarga),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      decoration:
                          isCancelled ? TextDecoration.lineThrough : null,
                      color: isCancelled ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  const SizedBox(height: 3),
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
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.cancel_outlined, color: scheme.error),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Batalkan Transaksi',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            tooltip: 'Tutup',
                            onPressed: () => Navigator.of(ctx).pop(false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Status transaksi $trxId akan diubah menjadi Dibatalkan '
                        '(tetap tercatat di riwayat, namun tidak dihitung dalam '
                        'Total Omzet).',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: kembalikanStok,
                        onChanged: (val) {
                          setDialogState(() => kembalikanStok = val ?? true);
                        },
                        title: const Text(
                          'Kembalikan stok barang (restock)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          'Tambahkan kembali jumlah item transaksi ke stok inventaris',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
    final scheme = Theme.of(context).colorScheme;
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
                borderRadius: BorderRadius.circular(2),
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
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            _buildStatusBadge(context, trx.status),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'ID Transaksi: #TRX-${trx.id.toString().padLeft(4, '0')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              DateFormatter.formatDateTimeId(trx.tanggalTransaksi),
              maxLines: 1,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        if (metodeLabel != null || trx.namaKasir != null) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              if (metodeLabel != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Metode: ',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      metodeLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              if (trx.namaKasir != null && trx.namaKasir!.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Kasir: ',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      trx.namaKasir!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
        if (isCancelled && trx.dibatalkanPada != null) ...[
          const SizedBox(height: 6),
          Text(
            'Dibatalkan pada: ${DateFormatter.formatDateTimeId(trx.dibatalkanPada!)}',
            style: TextStyle(
              fontSize: 12,
              color: scheme.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const Divider(height: 24, thickness: 1),

        // Scrollable item list only; header & footer stay pinned.
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            itemCount: details.length,
            itemBuilder: (context, index) {
              final item = details[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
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
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.detail.kuantitas} x ${CurrencyFormatter.formatRupiah(item.detail.hargaSatuan)}',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12.5,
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
                        style: const TextStyle(fontWeight: FontWeight.bold),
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
              const Divider(height: 20, thickness: 1),
              if (trx.subtotal != null && (trx.pajak ?? 0) > 0) ...[
                _buildSnapshotRow(
                  'Subtotal',
                  CurrencyFormatter.formatRupiah(trx.subtotal!),
                  scheme,
                ),
                const SizedBox(height: 4),
                _buildSnapshotRow(
                  trx.persentasePajak != null && trx.persentasePajak! > 0
                      ? 'Pajak (${trx.persentasePajak!.toStringAsFixed(trx.persentasePajak!.truncateToDouble() == trx.persentasePajak ? 0 : 1)}%)'
                      : 'Pajak',
                  CurrencyFormatter.formatRupiah(trx.pajak!),
                  scheme,
                ),
                const SizedBox(height: 6),
              ],
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total Pembayaran',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.formatRupiah(trx.totalHarga),
                    maxLines: 1,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      decoration:
                          isCancelled ? TextDecoration.lineThrough : null,
                      color: isCancelled
                          ? scheme.onSurfaceVariant
                          : scheme.primary,
                    ),
                  ),
                ],
              ),
              if (trx.nominalBayar != null) ...[
                const SizedBox(height: 4),
                _buildSnapshotRow(
                  'Dibayar',
                  CurrencyFormatter.formatRupiah(trx.nominalBayar!),
                  scheme,
                ),
              ],
              if (trx.kembalian != null && trx.kembalian! > 0) ...[
                const SizedBox(height: 4),
                _buildSnapshotRow(
                  'Kembalian',
                  CurrencyFormatter.formatRupiah(trx.kembalian!),
                  scheme,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (!isCancelled) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showCancelDialog(
                          context,
                          trx,
                          closeSheetAfterCancel: !isPane,
                        ),
                        icon: Icon(
                          Icons.cancel_outlined,
                          size: 18,
                          color: scheme.error,
                        ),
                        label: Text(
                          'Batalkan Transaksi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.error),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 10),
                          side: BorderSide(color: scheme.error),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: _ReprintReceiptButton(transactionId: trx.id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    if (isPane) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Container(
              key: const ValueKey('historyDetailCard'),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: content,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: content,
    );
  }

  Widget _buildSnapshotRow(String label, String value, ColorScheme scheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _DayGroup {
  final DateTime day;
  final List<TransaksiData> items;

  _DayGroup({required this.day, required this.items});

  int get activeSubtotal => items
      .where(isTransactionActive)
      .fold(0, (sum, t) => sum + t.totalHarga);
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
    return ElevatedButton.icon(
      onPressed: _printing ? null : _print,
      icon: _printing
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.print),
      label: const Text('Cetak Struk'),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
