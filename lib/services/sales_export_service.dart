import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/database/app_database.dart';
import '../providers/history_provider.dart';
import '../providers/store_settings_provider.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

enum SalesExportFormat {
  pdf(
    label: 'PDF',
    subtitle: 'Laporan siap cetak & arsip',
    extension: 'pdf',
    mimeType: 'application/pdf',
  ),
  excel(
    label: 'Excel (.xlsx)',
    subtitle: 'Multi-sheet siap olah rumus',
    extension: 'xlsx',
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),
  csv(
    label: 'CSV (.csv)',
    subtitle: 'Ringan & universal',
    extension: 'csv',
    mimeType: 'text/csv',
  );

  const SalesExportFormat({
    required this.label,
    required this.subtitle,
    required this.extension,
    required this.mimeType,
  });

  final String label;
  final String subtitle;
  final String extension;
  final String mimeType;
}

enum SalesExportDelivery { save, share }

class SalesExportOutcome {
  final bool cancelled;
  final SalesExportDelivery delivery;
  final String fileName;
  final String? savedPath;

  const SalesExportOutcome._({
    required this.cancelled,
    required this.delivery,
    required this.fileName,
    this.savedPath,
  });

  factory SalesExportOutcome.saved({
    required String fileName,
    required String path,
  }) =>
      SalesExportOutcome._(
        cancelled: false,
        delivery: SalesExportDelivery.save,
        fileName: fileName,
        savedPath: path,
      );

  factory SalesExportOutcome.shared({required String fileName}) =>
      SalesExportOutcome._(
        cancelled: false,
        delivery: SalesExportDelivery.share,
        fileName: fileName,
      );

  factory SalesExportOutcome.cancelled({
    required SalesExportDelivery delivery,
    required String fileName,
  }) =>
      SalesExportOutcome._(
        cancelled: true,
        delivery: delivery,
        fileName: fileName,
      );
}

class SalesExportException implements Exception {
  final String message;
  const SalesExportException(this.message);

  @override
  String toString() => message;
}

/// Snapshot laporan penjualan untuk satu rentang waktu, dipakai bersama oleh
/// generator PDF, Excel, dan CSV agar angka dan filter selalu konsisten.
class SalesExportReport {
  final StoreSettings store;
  final DateFilter dateFilter;
  final DateTimeRange? customRange;
  final DateTime generatedAt;
  final List<TransaksiData> transactions;
  final Map<int, List<DetailTransaksiWithBarang>> detailsByTransactionId;
  final bool includeCancelled;
  final bool includeItemDetails;
  final int totalCancelledInPeriod;

  const SalesExportReport({
    required this.store,
    required this.dateFilter,
    required this.customRange,
    required this.generatedAt,
    required this.transactions,
    required this.detailsByTransactionId,
    required this.includeCancelled,
    required this.includeItemDetails,
    required this.totalCancelledInPeriod,
  });

  Iterable<TransaksiData> get activeTransactions =>
      transactions.where(isTransactionActive);

  int get activeCount => activeTransactions.length;

  int get totalRevenue =>
      activeTransactions.fold(0, (sum, t) => sum + t.totalHarga);

  int get totalSubtotal => activeTransactions.fold(
        0,
        (sum, t) => sum + (t.subtotal ?? t.totalHarga),
      );

  int get totalTax =>
      activeTransactions.fold(0, (sum, t) => sum + (t.pajak ?? 0));

  PaymentBreakdown get paymentBreakdown {
    int tunai = 0;
    int qris = 0;
    int lainnya = 0;
    for (final t in activeTransactions) {
      final method = t.metodePembayaran?.toLowerCase().trim();
      if (method == 'qris') {
        qris += t.totalHarga;
      } else if (method == 'tunai' || method == null || method.isEmpty) {
        tunai += t.totalHarga;
      } else {
        lainnya += t.totalHarga;
      }
    }
    return PaymentBreakdown(tunai: tunai, qris: qris, lainnya: lainnya);
  }

  String get periodLabel => formatPeriodLabel(
        dateFilter,
        customRange: customRange,
        now: generatedAt,
      );

  String suggestedFileName(SalesExportFormat format) {
    final today = _isoDate(generatedAt);
    String suffix;
    switch (dateFilter) {
      case DateFilter.today:
        suffix = today;
      case DateFilter.yesterday:
        suffix = _isoDate(generatedAt.subtract(const Duration(days: 1)));
      case DateFilter.last7Days:
        final start = generatedAt.subtract(const Duration(days: 6));
        suffix = '${_isoDate(start)}_sd_$today';
      case DateFilter.thisMonth:
        final month = generatedAt.month.toString().padLeft(2, '0');
        suffix = '${generatedAt.year}-$month';
      case DateFilter.custom:
        if (customRange != null) {
          final start = _isoDate(customRange!.start);
          final end = _isoDate(customRange!.end);
          suffix = start == end ? start : '${start}_sd_$end';
        } else {
          suffix = today;
        }
      case DateFilter.all:
        suffix = 'semua_$today';
    }
    return 'laporan_penjualan_$suffix.${format.extension}';
  }

  static String formatPeriodLabel(
    DateFilter filter, {
    DateTimeRange? customRange,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    switch (filter) {
      case DateFilter.today:
        return 'Hari Ini (${DateFormatter.formatDateId(today)})';
      case DateFilter.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        return 'Kemarin (${DateFormatter.formatDateId(yesterday)})';
      case DateFilter.last7Days:
        final start = today.subtract(const Duration(days: 6));
        return '7 Hari Terakhir (${DateFormatter.formatDateId(start)} - '
            '${DateFormatter.formatDateId(today)})';
      case DateFilter.thisMonth:
        final start = DateTime(ref.year, ref.month, 1);
        return 'Bulan Ini (${DateFormatter.formatDateId(start)} - '
            '${DateFormatter.formatDateId(today)})';
      case DateFilter.custom:
        if (customRange == null) return 'Rentang Kustom';
        final s = customRange.start;
        final e = customRange.end;
        if (s.year == e.year && s.month == e.month && s.day == e.day) {
          return DateFormatter.formatDateId(s);
        }
        return '${DateFormatter.formatDateId(s)} - '
            '${DateFormatter.formatDateId(e)}';
      case DateFilter.all:
        return 'Semua Periode';
    }
  }

  static String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

typedef SaveExportFileFn = Future<String?> Function({
  required String fileName,
  required Uint8List bytes,
  required SalesExportFormat format,
});

typedef ShareExportFileFn = Future<void> Function({
  required String filePath,
  required String mimeType,
  required String subject,
  required String text,
});

class SalesExportService {
  static const MethodChannel _shareChannel =
      MethodChannel('aplikasi_kasir/file_share');

  final SaveExportFileFn? _saveFileOverride;
  final ShareExportFileFn? _shareFileOverride;
  final Future<Directory> Function()? _tempDirOverride;

  const SalesExportService({
    SaveExportFileFn? saveFileOverride,
    ShareExportFileFn? shareFileOverride,
    Future<Directory> Function()? tempDirOverride,
  })  : _saveFileOverride = saveFileOverride,
        _shareFileOverride = shareFileOverride,
        _tempDirOverride = tempDirOverride;

  /// Menyaring transaksi berdasarkan periode & opsi pembatalan secara murni.
  static SalesExportReport buildReport({
    required List<TransaksiData> allTransactions,
    required StoreSettings store,
    required DateFilter dateFilter,
    DateTimeRange? customRange,
    Map<int, List<DetailTransaksiWithBarang>> detailsByTransactionId = const {},
    bool includeCancelled = false,
    bool includeItemDetails = true,
    DateTime? now,
  }) {
    final generatedAt = now ?? DateTime.now();
    final inRange = allTransactions.where((t) {
      return matchesDateFilter(
        t.tanggalTransaksi,
        dateFilter,
        now: generatedAt,
        customRange: customRange,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = a.tanggalTransaksi.compareTo(b.tanggalTransaksi);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });

    final cancelledInPeriod =
        inRange.where((t) => !isTransactionActive(t)).length;
    final visible = includeCancelled
        ? inRange
        : inRange.where(isTransactionActive).toList();

    return SalesExportReport(
      store: store,
      dateFilter: dateFilter,
      customRange: customRange,
      generatedAt: generatedAt,
      transactions: visible,
      detailsByTransactionId: detailsByTransactionId,
      includeCancelled: includeCancelled,
      includeItemDetails: includeItemDetails,
      totalCancelledInPeriod: cancelledInPeriod,
    );
  }

  /// Memuat laporan lengkap dari database (termasuk batch detail item jika diminta).
  Future<SalesExportReport> loadReport({
    required AppDatabase db,
    required List<TransaksiData> allTransactions,
    required StoreSettings store,
    required DateFilter dateFilter,
    DateTimeRange? customRange,
    bool includeCancelled = false,
    bool includeItemDetails = true,
    DateTime? now,
  }) async {
    final base = buildReport(
      allTransactions: allTransactions,
      store: store,
      dateFilter: dateFilter,
      customRange: customRange,
      includeCancelled: includeCancelled,
      includeItemDetails: includeItemDetails,
      now: now,
    );

    if (!includeItemDetails || base.transactions.isEmpty) {
      return base;
    }

    final ids = base.transactions.map((t) => t.id).toList();
    final details = await db.getDetailTransaksiByTransaksiIds(ids);

    return SalesExportReport(
      store: base.store,
      dateFilter: base.dateFilter,
      customRange: base.customRange,
      generatedAt: base.generatedAt,
      transactions: base.transactions,
      detailsByTransactionId: details,
      includeCancelled: base.includeCancelled,
      includeItemDetails: base.includeItemDetails,
      totalCancelledInPeriod: base.totalCancelledInPeriod,
    );
  }

  /// Menghasilkan byte file sesuai format yang dipilih.
  Future<Uint8List> generateBytes(
    SalesExportReport report,
    SalesExportFormat format,
  ) async {
    if (report.transactions.isEmpty) {
      throw const SalesExportException(
        'Tidak ada transaksi pada periode yang dipilih untuk diekspor.',
      );
    }

    switch (format) {
      case SalesExportFormat.pdf:
        return _buildPdf(report);
      case SalesExportFormat.excel:
        return _buildExcel(report);
      case SalesExportFormat.csv:
        return _buildCsv(report);
    }
  }

  /// Mengekspor laporan lalu menyimpannya ke perangkat atau membuka share sheet.
  Future<SalesExportOutcome> exportAndDeliver({
    required SalesExportReport report,
    required SalesExportFormat format,
    required SalesExportDelivery delivery,
  }) async {
    final bytes = await generateBytes(report, format);
    final fileName = report.suggestedFileName(format);

    if (delivery == SalesExportDelivery.save) {
      final savedPath = await _saveFile(
        fileName: fileName,
        bytes: bytes,
        format: format,
      );
      if (savedPath == null || savedPath.isEmpty) {
        return SalesExportOutcome.cancelled(
          delivery: delivery,
          fileName: fileName,
        );
      }
      return SalesExportOutcome.saved(fileName: fileName, path: savedPath);
    }

    final tempDir = _tempDirOverride != null
        ? await _tempDirOverride()
        : await getTemporaryDirectory();
    final exportDir = Directory(p.join(tempDir.path, 'exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    } else {
      // Bersihkan file ekspor sementara lama agar cache tidak menumpuk.
      await for (final entity in exportDir.list()) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }

    final outFile = File(p.join(exportDir.path, fileName));
    await outFile.writeAsBytes(bytes, flush: true);

    final subject = 'Laporan Penjualan - ${report.store.namaToko}';
    final summaryText = 'Laporan Penjualan ${report.store.namaToko}\n'
        'Periode: ${report.periodLabel}\n'
        'Transaksi Aktif: ${report.activeCount}\n'
        'Total Omzet: ${CurrencyFormatter.formatRupiah(report.totalRevenue)}';

    await _shareFile(
      filePath: outFile.path,
      mimeType: format.mimeType,
      subject: subject,
      text: summaryText,
    );

    return SalesExportOutcome.shared(fileName: fileName);
  }

  Future<String?> _saveFile({
    required String fileName,
    required Uint8List bytes,
    required SalesExportFormat format,
  }) async {
    if (_saveFileOverride != null) {
      return _saveFileOverride(
        fileName: fileName,
        bytes: bytes,
        format: format,
      );
    }

    final isMobile = Platform.isAndroid || Platform.isIOS;
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Simpan Laporan Penjualan',
      fileName: fileName,
      type: FileType.any,
      bytes: isMobile ? bytes : null,
    );

    if (savedPath != null && savedPath.isNotEmpty && !isMobile) {
      await File(savedPath).writeAsBytes(bytes, flush: true);
    }
    return savedPath;
  }

  Future<void> _shareFile({
    required String filePath,
    required String mimeType,
    required String subject,
    required String text,
  }) async {
    if (_shareFileOverride != null) {
      return _shareFileOverride(
        filePath: filePath,
        mimeType: mimeType,
        subject: subject,
        text: text,
      );
    }

    try {
      await _shareChannel.invokeMethod<void>('shareFile', {
        'filePath': filePath,
        'mimeType': mimeType,
        'subject': subject,
        'text': text,
      });
    } on PlatformException catch (e) {
      throw SalesExportException(
        e.message ?? 'Gagal membuka menu bagikan perangkat.',
      );
    } on MissingPluginException {
      throw const SalesExportException(
        'Fitur bagikan langsung hanya didukung pada perangkat Android.',
      );
    }
  }

  // =========================================================================
  // PDF Generator
  // =========================================================================

  Future<Uint8List> _buildPdf(SalesExportReport report) async {
    final doc = pw.Document(
      title: 'Laporan Penjualan - ${_pdfSafe(report.store.namaToko)}',
      author: _pdfSafe(report.store.namaToko),
    );

    const navy = PdfColor.fromInt(0xFF12263A);
    const slate = PdfColor.fromInt(0xFF485E6E);
    const border = PdfColor.fromInt(0xFFC5D4DC);
    const rowAlt = PdfColor.fromInt(0xFFF4F8FA);
    const success = PdfColor.fromInt(0xFF147A4C);
    const danger = PdfColor.fromInt(0xFFBA1A1A);
    const muted = PdfColor.fromInt(0xFF7B8B97);
    final breakdown = report.paymentBreakdown;

    final trxHeaders = <String>[
      'No. Nota',
      'Tanggal',
      'Kasir',
      'Metode',
      if (report.includeCancelled) 'Status',
      'Total',
    ];

    final trxTableRows = <pw.TableRow>[
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: navy),
        children: [
          for (var i = 0; i < trxHeaders.length; i++)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 5,
              ),
              child: pw.Align(
                alignment: i == trxHeaders.length - 1
                    ? pw.Alignment.centerRight
                    : (report.includeCancelled && i == 4
                        ? pw.Alignment.center
                        : pw.Alignment.centerLeft),
                child: pw.Text(
                  trxHeaders[i],
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
      for (var rowIdx = 0; rowIdx < report.transactions.length; rowIdx++)
        () {
          final t = report.transactions[rowIdx];
          final isActive = isTransactionActive(t);
          final textColor = isActive ? PdfColors.black : muted;
          final cells = <String>[
            _formatTrxId(t.id),
            DateFormatter.formatDateTimeId(t.tanggalTransaksi),
            _pdfSafe(
              (t.namaKasir != null && t.namaKasir!.trim().isNotEmpty)
                  ? t.namaKasir!.trim()
                  : '-',
            ),
            _paymentLabel(t.metodePembayaran),
            if (report.includeCancelled) (isActive ? 'Selesai' : 'Dibatalkan'),
            CurrencyFormatter.formatRupiah(t.totalHarga),
          ];
          return pw.TableRow(
            decoration: rowIdx.isOdd
                ? const pw.BoxDecoration(color: rowAlt)
                : null,
            children: [
              for (var col = 0; col < cells.length; col++)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: pw.Align(
                    alignment: col == cells.length - 1
                        ? pw.Alignment.centerRight
                        : (report.includeCancelled && col == 4
                            ? pw.Alignment.center
                            : pw.Alignment.centerLeft),
                    child: pw.Text(
                      cells[col],
                      style: pw.TextStyle(
                        fontSize: 8.2,
                        color: (report.includeCancelled && col == 4 && !isActive)
                            ? danger
                            : textColor,
                        fontWeight:
                            (report.includeCancelled && col == 4 && !isActive)
                                ? pw.FontWeight.bold
                                : pw.FontWeight.normal,
                        decoration:
                            (!isActive && col == cells.length - 1)
                                ? pw.TextDecoration.lineThrough
                                : pw.TextDecoration.none,
                      ),
                    ),
                  ),
                ),
            ],
          );
        }(),
    ];

    final detailRows = <List<String>>[];
    if (report.includeItemDetails) {
      for (final t in report.transactions) {
        final items = report.detailsByTransactionId[t.id] ?? const [];
        final isActive = isTransactionActive(t);
        for (final item in items) {
          detailRows.add([
            _formatTrxId(t.id),
            DateFormatter.formatDateTimeId(t.tanggalTransaksi),
            _pdfSafe(item.nama),
            item.detail.kuantitas.toString(),
            CurrencyFormatter.formatRupiah(item.detail.hargaSatuan),
            CurrencyFormatter.formatRupiah(item.detail.subtotal),
            if (report.includeCancelled) (isActive ? 'Selesai' : 'Dibatalkan'),
          ]);
        }
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 32),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 8),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: border, width: 0.5)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                _pdfSafe(
                  '${report.store.namaToko} - Laporan Penjualan (${report.periodLabel})',
                ),
                style: const pw.TextStyle(fontSize: 8, color: slate),
              ),
              pw.Text(
                'Halaman ${context.pageNumber} / ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: slate),
              ),
            ],
          ),
        ),
        build: (context) => [
          // Header toko & metadata laporan
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      _pdfSafe(report.store.namaToko),
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    if (report.store.alamat.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        _pdfSafe(report.store.alamat.trim()),
                        style: const pw.TextStyle(fontSize: 8.5, color: slate),
                      ),
                    ],
                    if (report.store.telepon.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 1),
                      pw.Text(
                        _pdfSafe('Telp: ${report.store.telepon.trim()}'),
                        style: const pw.TextStyle(fontSize: 8.5, color: slate),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                flex: 2,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'LAPORAN PENJUALAN',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _pdfSafe('Periode: ${report.periodLabel}'),
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 8.5, color: slate),
                    ),
                    pw.SizedBox(height: 1),
                    pw.Text(
                      'Dibuat: ${DateFormatter.formatDateTimeId(report.generatedAt)}',
                      textAlign: pw.TextAlign.right,
                      style: const pw.TextStyle(fontSize: 8.5, color: slate),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: navy, thickness: 1.2, height: 1),
          pw.SizedBox(height: 12),

          // Kartu ringkasan
          pw.Row(
            children: [
              pw.Expanded(
                child: _pdfMetricCard(
                  label: 'Total Omzet (Aktif)',
                  value: CurrencyFormatter.formatRupiah(report.totalRevenue),
                  valueColor: success,
                  borderColor: border,
                  labelColor: slate,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfMetricCard(
                  label: 'Transaksi Aktif',
                  value: report.activeCount.toString(),
                  sublabel: report.totalCancelledInPeriod > 0
                      ? '${report.totalCancelledInPeriod} dibatalkan'
                      : null,
                  valueColor: navy,
                  borderColor: border,
                  labelColor: slate,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfMetricCard(
                  label: 'Tunai',
                  value: CurrencyFormatter.formatRupiah(breakdown.tunai),
                  valueColor: navy,
                  borderColor: border,
                  labelColor: slate,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _pdfMetricCard(
                  label: 'QRIS / Transfer',
                  value: CurrencyFormatter.formatRupiah(breakdown.qris),
                  sublabel: breakdown.lainnya > 0
                      ? 'Lainnya: ${CurrencyFormatter.formatRupiah(breakdown.lainnya)}'
                      : null,
                  valueColor: navy,
                  borderColor: border,
                  labelColor: slate,
                ),
              ),
            ],
          ),

          if (report.totalTax > 0) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              'Subtotal Aktif: ${CurrencyFormatter.formatRupiah(report.totalSubtotal)}'
              '   |   Total Pajak: ${CurrencyFormatter.formatRupiah(report.totalTax)}',
              style: const pw.TextStyle(fontSize: 8.5, color: slate),
            ),
          ],

          pw.SizedBox(height: 14),
          pw.Text(
            'Daftar Transaksi (${report.transactions.length})',
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: border, width: 0.5),
            columnWidths: report.includeCancelled
                ? {
                    0: const pw.FixedColumnWidth(66),
                    1: const pw.FixedColumnWidth(96),
                    2: const pw.FlexColumnWidth(1.2),
                    3: const pw.FixedColumnWidth(68),
                    4: const pw.FixedColumnWidth(58),
                    5: const pw.FixedColumnWidth(76),
                  }
                : {
                    0: const pw.FixedColumnWidth(72),
                    1: const pw.FixedColumnWidth(104),
                    2: const pw.FlexColumnWidth(1.4),
                    3: const pw.FixedColumnWidth(76),
                    4: const pw.FixedColumnWidth(84),
                  },
            children: trxTableRows,
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const pw.BoxDecoration(
              color: rowAlt,
              border: pw.Border(
                left: pw.BorderSide(color: border, width: 0.5),
                right: pw.BorderSide(color: border, width: 0.5),
                bottom: pw.BorderSide(color: border, width: 0.5),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'TOTAL OMZET AKTIF (${report.activeCount} transaksi)',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: navy,
                  ),
                ),
                pw.Text(
                  CurrencyFormatter.formatRupiah(report.totalRevenue),
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    color: success,
                  ),
                ),
              ],
            ),
          ),
          if (report.includeCancelled && report.totalCancelledInPeriod > 0) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              '* Transaksi berstatus Dibatalkan tidak dihitung dalam Total Omzet Aktif.',
              style: const pw.TextStyle(fontSize: 7.5, color: slate),
            ),
          ],

          if (detailRows.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'Rincian Item Terjual (${detailRows.length} baris)',
              style: pw.TextStyle(
                fontSize: 10.5,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: [
                'No. Nota',
                'Tanggal',
                'Nama Barang',
                'Qty',
                'Harga',
                'Subtotal',
                if (report.includeCancelled) 'Status',
              ],
              data: detailRows,
              headerStyle: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: navy),
              cellStyle: const pw.TextStyle(fontSize: 7.8),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 5,
                vertical: 4,
              ),
              oddRowDecoration: const pw.BoxDecoration(color: rowAlt),
              border: pw.TableBorder.all(color: border, width: 0.5),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerLeft,
                3: pw.Alignment.centerRight,
                4: pw.Alignment.centerRight,
                5: pw.Alignment.centerRight,
                if (report.includeCancelled) 6: pw.Alignment.center,
              },
              columnWidths: report.includeCancelled
                  ? {
                      0: const pw.FixedColumnWidth(58),
                      1: const pw.FixedColumnWidth(84),
                      2: const pw.FlexColumnWidth(1.6),
                      3: const pw.FixedColumnWidth(28),
                      4: const pw.FixedColumnWidth(62),
                      5: const pw.FixedColumnWidth(66),
                      6: const pw.FixedColumnWidth(50),
                    }
                  : {
                      0: const pw.FixedColumnWidth(62),
                      1: const pw.FixedColumnWidth(90),
                      2: const pw.FlexColumnWidth(1.8),
                      3: const pw.FixedColumnWidth(32),
                      4: const pw.FixedColumnWidth(68),
                      5: const pw.FixedColumnWidth(72),
                    },
            ),
          ],
        ],
      ),
    );

    return Uint8List.fromList(await doc.save());
  }

  pw.Widget _pdfMetricCard({
    required String label,
    required String value,
    String? sublabel,
    required PdfColor valueColor,
    required PdfColor borderColor,
    required PdfColor labelColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 0.6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 7.5, color: labelColor),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: valueColor,
            ),
          ),
          if (sublabel != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              sublabel,
              style: pw.TextStyle(fontSize: 7, color: labelColor),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================================
  // Excel (.xlsx) Generator
  // =========================================================================

  Uint8List _buildExcel(SalesExportReport report) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Ringkasan') {
      excel.rename(defaultSheet, 'Ringkasan');
    }

    final boldStyle = CellStyle(bold: true);
    final breakdown = report.paymentBreakdown;

    // Sheet 1: Ringkasan
    final summarySheet = excel['Ringkasan'];
    final summaryRows = <List<CellValue>>[
      [TextCellValue('LAPORAN PENJUALAN'), TextCellValue('')],
      [TextCellValue('Nama Toko'), TextCellValue(report.store.namaToko)],
      [TextCellValue('Alamat'), TextCellValue(report.store.alamat)],
      [TextCellValue('Telepon'), TextCellValue(report.store.telepon)],
      [TextCellValue('Periode'), TextCellValue(report.periodLabel)],
      [
        TextCellValue('Tanggal Ekspor'),
        TextCellValue(DateFormatter.formatDateTimeId(report.generatedAt)),
      ],
      [TextCellValue(''), TextCellValue('')],
      [TextCellValue('Metrik'), TextCellValue('Nilai')],
      [
        TextCellValue('Total Omzet (Aktif)'),
        IntCellValue(report.totalRevenue),
      ],
      [TextCellValue('Subtotal (Aktif)'), IntCellValue(report.totalSubtotal)],
      [TextCellValue('Total Pajak (Aktif)'), IntCellValue(report.totalTax)],
      [TextCellValue('Transaksi Aktif'), IntCellValue(report.activeCount)],
      [
        TextCellValue('Transaksi Dibatalkan'),
        IntCellValue(report.totalCancelledInPeriod),
      ],
      [TextCellValue('Pembayaran Tunai'), IntCellValue(breakdown.tunai)],
      [
        TextCellValue('Pembayaran QRIS / Transfer'),
        IntCellValue(breakdown.qris),
      ],
      if (breakdown.lainnya > 0)
        [
          TextCellValue('Pembayaran Lainnya'),
          IntCellValue(breakdown.lainnya),
        ],
    ];
    for (final row in summaryRows) {
      summarySheet.appendRow(row);
    }
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
        .cellStyle = boldStyle;
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 7))
        .cellStyle = boldStyle;
    summarySheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 7))
        .cellStyle = boldStyle;

    // Sheet 2: Transaksi
    final trxSheet = excel['Transaksi'];
    final trxHeaders = [
      'No. Nota',
      'Tanggal',
      'Kasir',
      'Metode Pembayaran',
      'Status',
      'Subtotal',
      'Pajak',
      'Total',
      'Dibayar',
      'Kembalian',
    ];
    trxSheet.appendRow(trxHeaders.map(TextCellValue.new).toList());
    for (var col = 0; col < trxHeaders.length; col++) {
      trxSheet
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
          .cellStyle = boldStyle;
    }

    for (final t in report.transactions) {
      trxSheet.appendRow([
        TextCellValue(_formatTrxId(t.id)),
        TextCellValue(DateFormatter.formatDateTimeId(t.tanggalTransaksi)),
        TextCellValue(
          (t.namaKasir != null && t.namaKasir!.trim().isNotEmpty)
              ? t.namaKasir!.trim()
              : '-',
        ),
        TextCellValue(_paymentLabel(t.metodePembayaran)),
        TextCellValue(isTransactionActive(t) ? 'Selesai' : 'Dibatalkan'),
        IntCellValue(t.subtotal ?? t.totalHarga),
        IntCellValue(t.pajak ?? 0),
        IntCellValue(t.totalHarga),
        IntCellValue(t.nominalBayar ?? t.totalHarga),
        IntCellValue(t.kembalian ?? 0),
      ]);
    }

    // Sheet 3: Rincian Item (opsional)
    if (report.includeItemDetails) {
      final detailSheet = excel['Rincian Item'];
      final detailHeaders = [
        'No. Nota',
        'Tanggal',
        'Status',
        'Nama Barang',
        'Kuantitas',
        'Harga Satuan',
        'Subtotal Item',
      ];
      detailSheet.appendRow(detailHeaders.map(TextCellValue.new).toList());
      for (var col = 0; col < detailHeaders.length; col++) {
        detailSheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
            .cellStyle = boldStyle;
      }

      for (final t in report.transactions) {
        final items = report.detailsByTransactionId[t.id] ?? const [];
        final status = isTransactionActive(t) ? 'Selesai' : 'Dibatalkan';
        final dateText = DateFormatter.formatDateTimeId(t.tanggalTransaksi);
        final trxId = _formatTrxId(t.id);
        for (final item in items) {
          detailSheet.appendRow([
            TextCellValue(trxId),
            TextCellValue(dateText),
            TextCellValue(status),
            TextCellValue(item.nama),
            IntCellValue(item.detail.kuantitas),
            IntCellValue(item.detail.hargaSatuan),
            IntCellValue(item.detail.subtotal),
          ]);
        }
      }
    }

    final encoded = excel.encode();
    if (encoded == null || encoded.isEmpty) {
      throw const SalesExportException('Gagal membuat berkas Excel (.xlsx).');
    }
    return Uint8List.fromList(encoded);
  }

  // =========================================================================
  // CSV Generator (UTF-8 with BOM + RFC 4180 escaping)
  // =========================================================================

  Uint8List _buildCsv(SalesExportReport report) {
    final buffer = StringBuffer();

    if (report.includeItemDetails) {
      buffer.writeln(
        _csvRow([
          'No. Nota',
          'Tanggal',
          'Kasir',
          'Metode Pembayaran',
          'Status',
          'Nama Barang',
          'Kuantitas',
          'Harga Satuan',
          'Subtotal Item',
          'Total Transaksi',
        ]),
      );

      for (final t in report.transactions) {
        final trxId = _formatTrxId(t.id);
        final dateText = DateFormatter.formatDateTimeId(t.tanggalTransaksi);
        final kasir = (t.namaKasir != null && t.namaKasir!.trim().isNotEmpty)
            ? t.namaKasir!.trim()
            : '-';
        final metode = _paymentLabel(t.metodePembayaran);
        final status = isTransactionActive(t) ? 'Selesai' : 'Dibatalkan';
        final items = report.detailsByTransactionId[t.id] ?? const [];

        if (items.isEmpty) {
          buffer.writeln(
            _csvRow([
              trxId,
              dateText,
              kasir,
              metode,
              status,
              '-',
              '0',
              '0',
              '0',
              t.totalHarga.toString(),
            ]),
          );
        } else {
          for (final item in items) {
            buffer.writeln(
              _csvRow([
                trxId,
                dateText,
                kasir,
                metode,
                status,
                item.nama,
                item.detail.kuantitas.toString(),
                item.detail.hargaSatuan.toString(),
                item.detail.subtotal.toString(),
                t.totalHarga.toString(),
              ]),
            );
          }
        }
      }
    } else {
      buffer.writeln(
        _csvRow([
          'No. Nota',
          'Tanggal',
          'Kasir',
          'Metode Pembayaran',
          'Status',
          'Subtotal',
          'Pajak',
          'Total',
          'Dibayar',
          'Kembalian',
        ]),
      );

      for (final t in report.transactions) {
        buffer.writeln(
          _csvRow([
            _formatTrxId(t.id),
            DateFormatter.formatDateTimeId(t.tanggalTransaksi),
            (t.namaKasir != null && t.namaKasir!.trim().isNotEmpty)
                ? t.namaKasir!.trim()
                : '-',
            _paymentLabel(t.metodePembayaran),
            isTransactionActive(t) ? 'Selesai' : 'Dibatalkan',
            (t.subtotal ?? t.totalHarga).toString(),
            (t.pajak ?? 0).toString(),
            t.totalHarga.toString(),
            (t.nominalBayar ?? t.totalHarga).toString(),
            (t.kembalian ?? 0).toString(),
          ]),
        );
      }
    }

    // UTF-8 BOM agar Excel langsung membaca UTF-8 tanpa karakter rusak.
    final utf8Bytes = utf8.encode(buffer.toString());
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8Bytes]);
  }

  static String _csvRow(List<String> fields) =>
      fields.map(_csvEscape).join(',');

  static String _csvEscape(String value) {
    var safe = value;
    // Lindungi sel dari formula injection saat dibuka di Excel/Sheets.
    if (safe.isNotEmpty &&
        (safe.startsWith('=') ||
            safe.startsWith('+') ||
            safe.startsWith('@'))) {
      safe = "'$safe";
    }
    if (safe.contains(',') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  static String _formatTrxId(int id) => '#TRX-${id.toString().padLeft(4, '0')}';

  static String _paymentLabel(String? method) {
    final normalized = method?.toLowerCase().trim();
    if (normalized == 'qris') return 'QRIS / Transfer';
    if (normalized == null || normalized.isEmpty || normalized == 'tunai') {
      return 'Tunai';
    }
    return method!.trim();
  }

  /// Normalisasi karakter di luar rentang Latin-1 agar font standar Helvetica
  /// pada PDF tidak gagal merender (misalnya emoji pada nama toko/barang).
  static String _pdfSafe(String input) {
    final normalized = input
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u00B7', '|');
    final buf = StringBuffer();
    for (final rune in normalized.runes) {
      if ((rune >= 0x20 && rune <= 0x7E) || (rune >= 0xA0 && rune <= 0xFF)) {
        buf.writeCharCode(rune);
      }
    }
    return buf.toString();
  }
}

final salesExportServiceProvider = Provider<SalesExportService>((ref) {
  return const SalesExportService();
});
