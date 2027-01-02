import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';

import '../providers/printer_settings_provider.dart';
import '../providers/receipt_print_provider.dart';
import '../providers/store_settings_provider.dart';
import '../services/printer/printer_device.dart';
import '../services/receipt_image_service.dart';
import '../utils/currency_formatter.dart';

/// Dialog sukses transaksi yang dipakai bersama oleh POS dan Mode Kasir.
///
/// Tombol "Cetak Struk" mencetak dari snapshot transaksi yang baru disimpan.
/// Jika [autoPrint] aktif, struk langsung dicetak setelah dialog muncul.
class TransactionSuccessDialog extends ConsumerStatefulWidget {
  const TransactionSuccessDialog({
    super.key,
    required this.transactionId,
    required this.metodePembayaran,
    required this.enableTax,
    required this.taxPercentage,
    required this.subtotal,
    this.diskon = 0,
    required this.taxAmount,
    required this.grandTotal,
    required this.nominalBayar,
    required this.kembalian,
    this.catatan,
    this.autoPrint = false,
  });

  final int transactionId;
  final String metodePembayaran;
  final bool enableTax;
  final double taxPercentage;
  final int subtotal;
  final int diskon;
  final int taxAmount;
  final int grandTotal;
  final int nominalBayar;
  final int kembalian;
  final String? catatan;
  final bool autoPrint;

  static Future<void> show(
    BuildContext context, {
    required int transactionId,
    required String metodePembayaran,
    required bool enableTax,
    required double taxPercentage,
    required int subtotal,
    int diskon = 0,
    required int taxAmount,
    required int grandTotal,
    required int nominalBayar,
    required int kembalian,
    String? catatan,
    bool autoPrint = false,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TransactionSuccessDialog(
        transactionId: transactionId,
        metodePembayaran: metodePembayaran,
        enableTax: enableTax,
        taxPercentage: taxPercentage,
        subtotal: subtotal,
        diskon: diskon,
        taxAmount: taxAmount,
        grandTotal: grandTotal,
        nominalBayar: nominalBayar,
        kembalian: kembalian,
        catatan: catatan,
        autoPrint: autoPrint,
      ),
    );
  }

  @override
  ConsumerState<TransactionSuccessDialog> createState() =>
      _TransactionSuccessDialogState();
}

class _TransactionSuccessDialogState
    extends ConsumerState<TransactionSuccessDialog> {
  bool _printing = false;
  bool _sharing = false;
  String? _printStatus;
  bool _printFailed = false;

  bool get _isCash => widget.metodePembayaran.toLowerCase() != 'qris';

  @override
  void initState() {
    super.initState();
    if (widget.autoPrint) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _printReceipt();
      });
    }
  }

  Future<void> _printReceipt() async {
    if (_printing) return;
    setState(() {
      _printing = true;
      _printStatus = null;
      _printFailed = false;
    });

    final service = ref.read(receiptPrintServiceProvider);
    final printerNotifier = ref.read(printerSettingsNotifierProvider.notifier);
    final storeNotifier = ref.read(storeSettingsNotifierProvider.notifier);

    try {
      final printer = await printerNotifier.ensureLoaded();
      final store = await storeNotifier.ensureLoaded();
      await service.printTransaction(
        transactionId: widget.transactionId,
        printer: printer,
        store: store,
      );
      if (!mounted) return;
      setState(() {
        _printing = false;
        _printFailed = false;
        _printStatus = 'Struk berhasil dicetak.';
      });
    } on PrinterException catch (e) {
      if (!mounted) return;
      setState(() {
        _printing = false;
        _printFailed = true;
        _printStatus = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _printing = false;
        _printFailed = true;
        _printStatus = 'Gagal mencetak struk: $e';
      });
    }
  }

  Future<void> _shareDigitalReceipt() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _printStatus = null;
      _printFailed = false;
    });
    try {
      await shareTransactionReceiptImage(
        ref: ref,
        transactionId: widget.transactionId,
      );
      if (!mounted) return;
      setState(() {
        _sharing = false;
        _printFailed = false;
        _printStatus = 'Struk gambar siap dibagikan.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sharing = false;
        _printFailed = true;
        _printStatus = 'Gagal membagikan struk: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mulai muat preferensi lebih awal dan tahan provider selama dialog hidup.
    ref.watch(printerSettingsNotifierProvider);
    ref.watch(storeSettingsNotifierProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final semantic = AppSemanticColors.of(context);
    final taxLabel = widget.taxPercentage.toStringAsFixed(
      widget.taxPercentage.truncateToDouble() == widget.taxPercentage ? 0 : 1,
    );

    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      title: Row(
        children: [
          Icon(Icons.check_circle, color: semantic.success, size: 28),
          const SizedBox(width: AppSpacing.sm),
          const Flexible(child: Text('Transaksi Berhasil!')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail Transaksi:',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Metode:'),
              Text(
                _isCash ? 'Tunai' : 'QRIS / Transfer',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (widget.enableTax || widget.diskon > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal:'),
                Text(
                  CurrencyFormatter.formatRupiah(widget.subtotal),
                  style: AppTypography.tabular(const TextStyle()),
                ),
              ],
            ),
          ],
          if (widget.diskon > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Diskon:'),
                Text(
                  '-${CurrencyFormatter.formatRupiah(widget.diskon)}',
                  style: AppTypography.tabular(
                    TextStyle(color: scheme.error),
                  ),
                ),
              ],
            ),
          ],
          if (widget.enableTax) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pajak ($taxLabel%):'),
                Text(
                  CurrencyFormatter.formatRupiah(widget.taxAmount),
                  style: AppTypography.tabular(const TextStyle()),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total:'),
              Text(
                CurrencyFormatter.formatRupiah(widget.grandTotal),
                style: AppTypography.tabular(
                  const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (_isCash) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Dibayar:'),
                Text(
                  CurrencyFormatter.formatRupiah(widget.nominalBayar),
                  style: AppTypography.tabular(const TextStyle()),
                ),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kembalian:',
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatRupiah(widget.kembalian),
                  style: AppTypography.tabular(
                    textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: semantic.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_printing || _printStatus != null) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_printing)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    _printFailed ? Icons.error_outline : Icons.print_outlined,
                    size: 18,
                    color: _printFailed ? scheme.error : scheme.primary,
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _printing ? 'Mencetak struk...' : (_printStatus ?? ''),
                    style: textTheme.bodySmall?.copyWith(
                      color:
                          _printFailed ? scheme.error : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('shareReceiptPdfButton'),
                      onPressed:
                          (_sharing || _printing) ? null : _shareDigitalReceipt,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: _sharing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.share_outlined, size: 18),
                      label: const Text(
                        'Bagikan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _printing ? null : _printReceipt,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.md,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      icon: _printing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print_outlined, size: 18),
                      label: const Text(
                        'Cetak Struk',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
