import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/layout/cashier_breakpoints.dart';
import '../../utils/currency_formatter.dart';
import '../../utils/dialog_helper.dart';
import '../../providers/history_provider.dart';
import '../../providers/database_provider.dart';
import '../../providers/printer_settings_provider.dart';
import '../../providers/receipt_print_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../data/database/app_database.dart';
import '../../services/printer/printer_device.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int? _selectedTransactionId;

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(filteredTransactionsProvider);
    final revenue = ref.watch(filteredRevenueProvider);
    final count = ref.watch(filteredTransactionCountProvider);
    final dateFilter = ref.watch(historyDateFilterProvider);
    final isWide = useNavigationRail(MediaQuery.sizeOf(context));

    // Resolve active selection safely so deleted or filtered-out items never
    // leave stale references in the detail pane.
    TransaksiData? selectedTrx;
    if (transactions.isNotEmpty) {
      selectedTrx = transactions.cast<TransaksiData?>().firstWhere(
            (t) => t!.id == _selectedTransactionId,
            orElse: () => transactions.first,
          );
    }

    String omzetLabel = 'Total Omzet';
    switch (dateFilter) {
      case DateFilter.today:
        omzetLabel = 'Total Omzet (Hari Ini)';
        break;
      case DateFilter.last7Days:
        omzetLabel = 'Total Omzet (7 Hari)';
        break;
      case DateFilter.thisMonth:
        omzetLabel = 'Total Omzet (Bulan Ini)';
        break;
      case DateFilter.all:
        omzetLabel = 'Total Omzet (Semua)';
        break;
    }

    final masterPane = Column(
      children: [
        _buildSummaryHeader(context, revenue, count, omzetLabel),
        _buildFilterSection(context, ref),
        Expanded(
          child: transactions.isEmpty
              ? Center(
                  child: Text(
                    'Tidak ada transaksi',
                    style: TextStyle(
                        fontSize: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final trx = transactions[index];
                    final isSelected = isWide && selectedTrx?.id == trx.id;
                    return _buildTransactionCard(
                      context,
                      ref,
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
                                ref,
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
      BuildContext context, int revenue, int count, String omzetLabel) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
      child: Row(
        children: [
          Expanded(
            child: _buildSummaryCard(
              context,
              omzetLabel,
              CurrencyFormatter.formatRupiah(revenue),
              Icons.monetization_on,
              Colors.green,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildSummaryCard(
              context,
              'Total Transaksi',
              count.toString(),
              Icons.receipt_long,
              Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(BuildContext context, WidgetRef ref) {
    final currentFilter = ref.watch(historyDateFilterProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Cari ID Transaksi...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
              onChanged: (value) {
                ref.read(historySearchQueryProvider.notifier).setQuery(value);
              },
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<DateFilter>(
                value: currentFilter,
                icon: const Icon(Icons.filter_list),
                onChanged: (DateFilter? newValue) {
                  if (newValue != null) {
                    ref
                        .read(historyDateFilterProvider.notifier)
                        .setFilter(newValue);
                  }
                },
                items: const [
                  DropdownMenuItem(
                      value: DateFilter.today, child: Text('Hari Ini')),
                  DropdownMenuItem(
                      value: DateFilter.last7Days,
                      child: Text('7 Hari Terakhir')),
                  DropdownMenuItem(
                      value: DateFilter.thisMonth, child: Text('Bulan Ini')),
                  DropdownMenuItem(value: DateFilter.all, child: Text('Semua')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    WidgetRef ref,
    TransaksiData trx, {
    required bool isWide,
    required bool isSelected,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: isSelected ? scheme.primaryContainer : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: scheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: scheme.primary.withValues(alpha: 0.1),
          child: Icon(Icons.receipt, color: scheme.primary),
        ),
        title: Text(
          '#TRX-${trx.id.toString().padLeft(4, '0')}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(dateFormat.format(trx.tanggalTransaksi)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatRupiah(trx.totalHarga),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Text(
                  'Selesai',
                  style: TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (!isWide) ...[
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () {
                  _konfirmasiHapus(context, ref, trx);
                },
                tooltip: 'Hapus Transaksi',
              ),
            ],
          ],
        ),
        onTap: () {
          if (isWide) {
            setState(() => _selectedTransactionId = trx.id);
          } else {
            _showTransactionDetail(context, ref, trx);
          }
        },
      ),
    );
  }

  void _konfirmasiHapus(
      BuildContext context, WidgetRef ref, TransaksiData trx) {
    final trxId = '#TRX-${trx.id.toString().padLeft(4, '0')}';
    DialogHelper.showDeleteConfirm(
      context: context,
      title: 'Hapus Riwayat Transaksi',
      itemName: trxId,
      onConfirm: () async {
        final db = ref.read(appDatabaseProvider);
        await db.deleteTransaksi(trx.id);
        if (mounted && _selectedTransactionId == trx.id) {
          setState(() => _selectedTransactionId = null);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Transaksi $trxId berhasil dihapus!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
    );
  }

  void _showTransactionDetail(
      BuildContext context, WidgetRef ref, TransaksiData trx) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return _buildDetailLoader(
              context,
              ref,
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
    WidgetRef ref,
    TransaksiData trx, {
    ScrollController? scrollController,
    required bool isPane,
  }) {
    final db = ref.read(appDatabaseProvider);
    return FutureBuilder<List<DetailTransaksiWithBarang>>(
      key: ValueKey('trx_detail_${trx.id}'),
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
          ref,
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
    WidgetRef ref,
    TransaksiData trx,
    List<DetailTransaksiWithBarang> details, {
    ScrollController? scrollController,
    required bool isPane,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final metodeLabel = trx.metodePembayaran == null
        ? null
        : (trx.metodePembayaran!.toLowerCase() == 'qris' ? 'QRIS' : 'Tunai');

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isPane)
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        Center(
          child: Text(
            'Detail Transaksi',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'ID Transaksi: #TRX-${trx.id.toString().padLeft(4, '0')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              dateFormat.format(trx.tanggalTransaksi),
              maxLines: 1,
              textAlign: TextAlign.right,
            ),
          ],
        ),
          if (metodeLabel != null || trx.namaKasir != null) ...[
            const SizedBox(height: 8),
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
                            color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                      Text(
                        metodeLabel,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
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
                            color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                      Text(
                        trx.namaKasir!,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          const Divider(height: 24, thickness: 1),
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.detail.kuantitas} x ${CurrencyFormatter.formatRupiah(item.detail.hargaSatuan)}',
                              style: TextStyle(
                                  color: scheme.onSurfaceVariant, fontSize: 13),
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
          const Divider(height: 24, thickness: 1),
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
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.formatRupiah(trx.totalHarga),
                maxLines: 1,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary),
              ),
            ],
          ),
          if (trx.nominalBayar != null) ...[
            const SizedBox(height: 6),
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
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (!isPane) Navigator.pop(context);
                    _konfirmasiHapus(context, ref, trx);
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label:
                      const Text('Hapus', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _ReprintReceiptButton(transactionId: trx.id),
              ),
            ],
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
      padding: const EdgeInsets.all(20),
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
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
