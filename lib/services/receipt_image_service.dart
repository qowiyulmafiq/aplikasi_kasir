import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database/app_database.dart';
import '../providers/database_provider.dart';
import '../providers/store_settings_provider.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_formatter.dart';

typedef ShareReceiptFileFn = Future<void> Function({
  required String filePath,
  required String mimeType,
  required String subject,
  required String chooserTitle,
  required String text,
});

/// Membuat struk digital berformat gambar PNG siap kirim (WhatsApp, dll.)
/// menggunakan engine `dart:ui` bawaan Flutter tanpa dependency eksternal.
class ReceiptImageService {
  static const MethodChannel _shareChannel =
      MethodChannel('aplikasi_kasir/file_share');

  static const double _canvasWidth = 640;
  static const double _horizontalPad = 36;
  static const double _verticalPad = 36;
  static const double _contentWidth = _canvasWidth - (_horizontalPad * 2);

  static const Color _bgColor = Color(0xFFFFFFFF);
  static const Color _inkPrimary = Color(0xFF0F172A);
  static const Color _inkMuted = Color(0xFF475569);
  static const Color _dividerColor = Color(0xFFCBD5E1);
  static const Color _accentSuccess = Color(0xFF147A4C);
  static const Color _accentError = Color(0xFFBA1A1A);
  static const Color _cancelBadgeBg = Color(0xFFFFDAD6);

  final ShareReceiptFileFn? _shareOverride;
  final Future<Directory> Function()? _tempDirOverride;

  const ReceiptImageService({
    ShareReceiptFileFn? shareOverride,
    Future<Directory> Function()? tempDirOverride,
  })  : _shareOverride = shareOverride,
        _tempDirOverride = tempDirOverride;

  Future<Uint8List> buildReceiptPng({
    required TransaksiData trx,
    required List<DetailTransaksiWithBarang> details,
    required StoreSettings store,
  }) async {
    final ops = <_DrawOp>[];
    final isQris = (trx.metodePembayaran ?? '').toLowerCase() == 'qris';
    final metode = isQris ? 'QRIS / Transfer' : 'Tunai';
    final isCancelled = trx.status == 'dibatalkan';
    final trxCode = '#TRX-${trx.id.toString().padLeft(4, '0')}';

    // 1. Header Toko
    final storeName = store.namaToko.trim().isEmpty
        ? 'KASIR KULO'
        : store.namaToko.trim().toUpperCase();
    ops.add(_TextBlockOp.centered(
      storeName,
      const TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: _inkPrimary,
        height: 1.2,
      ),
      bottomGap: 6,
    ));

    if (store.alamat.trim().isNotEmpty) {
      ops.add(_TextBlockOp.centered(
        store.alamat.trim(),
        const TextStyle(fontSize: 18, color: _inkMuted, height: 1.3),
        bottomGap: 2,
      ));
    }
    if (store.telepon.trim().isNotEmpty) {
      ops.add(_TextBlockOp.centered(
        store.telepon.trim(),
        const TextStyle(fontSize: 18, color: _inkMuted, height: 1.3),
        bottomGap: 4,
      ));
    }

    if (isCancelled) {
      ops.add(const _BadgeOp(
        label: 'TRANSAKSI DIBATALKAN',
        background: _cancelBadgeBg,
        foreground: _accentError,
      ));
    }

    ops.add(const _DashedDividerOp());

    // 2. Info Transaksi
    const metaStyle = TextStyle(fontSize: 19, color: _inkMuted, height: 1.35);
    const metaValStyle = TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w600,
      color: _inkPrimary,
      height: 1.35,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    ops.add(_RowOp('No. Nota', trxCode, metaStyle, metaValStyle, bottomGap: 4));
    ops.add(_RowOp(
      'Tanggal',
      DateFormatter.formatDateTimeId(trx.tanggalTransaksi),
      metaStyle,
      metaValStyle,
      bottomGap: 4,
    ));
    if (store.tampilkanNamaKasir &&
        trx.namaKasir != null &&
        trx.namaKasir!.trim().isNotEmpty) {
      ops.add(_RowOp(
        'Kasir',
        trx.namaKasir!.trim(),
        metaStyle,
        metaValStyle,
        bottomGap: 4,
      ));
    }
    ops.add(_RowOp('Metode', metode, metaStyle, metaValStyle, bottomGap: 2));

    ops.add(const _DashedDividerOp());

    // 3. Daftar Item
    const itemNameStyle = TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      color: _inkPrimary,
      height: 1.3,
    );
    const itemQtyStyle = TextStyle(
      fontSize: 18,
      color: _inkMuted,
      height: 1.3,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    const itemSubStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: _inkPrimary,
      height: 1.3,
      fontFeatures: [FontFeature.tabularFigures()],
    );

    for (final item in details) {
      ops.add(_TextBlockOp.left(item.nama, itemNameStyle, bottomGap: 2));
      ops.add(_RowOp(
        '${item.detail.kuantitas} x ${CurrencyFormatter.formatRupiah(item.detail.hargaSatuan)}',
        CurrencyFormatter.formatRupiah(item.detail.subtotal),
        itemQtyStyle,
        itemSubStyle,
        bottomGap: 12,
      ));
    }

    ops.add(const _DashedDividerOp());

    // 4. Ringkasan Total & Pembayaran
    if (trx.subtotal != null &&
        ((trx.diskon ?? 0) > 0 || (trx.pajak ?? 0) > 0)) {
      ops.add(_RowOp(
        'Subtotal',
        CurrencyFormatter.formatRupiah(trx.subtotal!),
        metaStyle,
        metaValStyle,
        bottomGap: 6,
      ));
    }
    if ((trx.diskon ?? 0) > 0) {
      ops.add(_RowOp(
        'Diskon',
        '-${CurrencyFormatter.formatRupiah(trx.diskon!)}',
        metaStyle,
        metaValStyle.copyWith(color: _accentError),
        bottomGap: 6,
      ));
    }
    if ((trx.pajak ?? 0) > 0) {
      ops.add(_RowOp(
        'Pajak',
        CurrencyFormatter.formatRupiah(trx.pajak!),
        metaStyle,
        metaValStyle,
        bottomGap: 6,
      ));
    }

    const totalStyle = TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: _inkPrimary,
      height: 1.25,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    ops.add(_RowOp(
      'TOTAL',
      CurrencyFormatter.formatRupiah(trx.totalHarga),
      totalStyle,
      totalStyle,
      bottomGap: 10,
    ));

    ops.add(_RowOp(
      'Dibayar ($metode)',
      CurrencyFormatter.formatRupiah(trx.nominalBayar ?? trx.totalHarga),
      metaStyle,
      metaValStyle,
      bottomGap: 6,
    ));

    if (!isQris && trx.kembalian != null) {
      ops.add(_RowOp(
        'Kembalian',
        CurrencyFormatter.formatRupiah(trx.kembalian!),
        metaStyle.copyWith(fontWeight: FontWeight.w600),
        metaValStyle.copyWith(
          fontWeight: FontWeight.w700,
          color: _accentSuccess,
        ),
        bottomGap: 6,
      ));
    }

    if (trx.catatan != null && trx.catatan!.trim().isNotEmpty) {
      ops.add(_TextBlockOp.left(
        'Catatan: ${trx.catatan!.trim()}',
        const TextStyle(
          fontSize: 18,
          fontStyle: FontStyle.italic,
          color: _inkMuted,
          height: 1.35,
        ),
        topGap: 8,
        bottomGap: 4,
      ));
    }

    // 5. Footer
    if (store.pesanFooter.trim().isNotEmpty) {
      ops.add(const _DashedDividerOp());
      ops.add(_TextBlockOp.centered(
        store.pesanFooter.trim(),
        const TextStyle(
          fontSize: 19,
          fontStyle: FontStyle.italic,
          color: _inkMuted,
          height: 1.35,
        ),
        bottomGap: 4,
      ));
    }

    // Pass 1: Hitung tinggi persis seluruh elemen
    var totalHeight = _verticalPad;
    for (final op in ops) {
      totalHeight += op.measure(_contentWidth);
    }
    totalHeight += _verticalPad;

    final imgWidth = _canvasWidth.ceil();
    final imgHeight = totalHeight.ceil().clamp(160, 8192);

    // Pass 2: Gambar ke Canvas lalu encode PNG
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, imgWidth.toDouble(), imgHeight.toDouble()),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, imgWidth.toDouble(), imgHeight.toDouble()),
      Paint()..color = _bgColor,
    );

    var y = _verticalPad;
    for (final op in ops) {
      y += op.draw(canvas, _horizontalPad, y, _contentWidth);
    }

    final picture = recorder.endRecording();
    ui.Image? image;
    try {
      image = await picture.toImage(imgWidth, imgHeight);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Gagal mengonversi gambar struk ke PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image?.dispose();
      picture.dispose();
    }
  }

  Future<String> shareReceiptImage({
    required AppDatabase db,
    required int transactionId,
    required StoreSettings store,
  }) async {
    final trx = await db.getTransaksiById(transactionId);
    if (trx == null) {
      throw Exception('Data transaksi tidak ditemukan.');
    }
    final details = await db.getDetailTransaksi(transactionId);
    final bytes = await buildReceiptPng(
      trx: trx,
      details: details,
      store: store,
    );

    final trxCode = '#TRX-${trx.id.toString().padLeft(4, '0')}';
    final fileName = 'struk_trx_${trx.id.toString().padLeft(4, '0')}.png';

    final tempDir = _tempDirOverride != null
        ? await _tempDirOverride()
        : await getTemporaryDirectory();
    final exportDir = Directory(p.join(tempDir.path, 'exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    final file = File(p.join(exportDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    final summary = 'Struk Pembelian ${store.namaToko}\n'
        'Nota: $trxCode\n'
        'Total: ${CurrencyFormatter.formatRupiah(trx.totalHarga)}';

    if (_shareOverride != null) {
      await _shareOverride(
        filePath: file.path,
        mimeType: 'image/png',
        subject: 'Struk $trxCode - ${store.namaToko}',
        chooserTitle: 'Bagikan Struk Gambar',
        text: summary,
      );
    } else {
      await _shareChannel.invokeMethod<void>('shareFile', {
        'filePath': file.path,
        'mimeType': 'image/png',
        'subject': 'Struk $trxCode - ${store.namaToko}',
        'chooserTitle': 'Bagikan Struk Gambar',
        'text': summary,
      });
    }
    return fileName;
  }
}

sealed class _DrawOp {
  const _DrawOp();
  double measure(double maxWidth);
  double draw(Canvas canvas, double x, double y, double maxWidth);
}

class _TextBlockOp extends _DrawOp {
  final String text;
  final TextStyle style;
  final TextAlign align;
  final double topGap;
  final double bottomGap;
  TextPainter? _painter;

  _TextBlockOp._(
    this.text,
    this.style,
    this.align, {
    this.topGap = 0,
    this.bottomGap = 0,
  });

  factory _TextBlockOp.centered(
    String text,
    TextStyle style, {
    double topGap = 0,
    double bottomGap = 0,
  }) =>
      _TextBlockOp._(
        text,
        style,
        TextAlign.center,
        topGap: topGap,
        bottomGap: bottomGap,
      );

  factory _TextBlockOp.left(
    String text,
    TextStyle style, {
    double topGap = 0,
    double bottomGap = 0,
  }) =>
      _TextBlockOp._(
        text,
        style,
        TextAlign.left,
        topGap: topGap,
        bottomGap: bottomGap,
      );

  TextPainter _layout(double maxWidth) {
    return _painter ??= TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
  }

  @override
  double measure(double maxWidth) => topGap + _layout(maxWidth).height + bottomGap;

  @override
  double draw(Canvas canvas, double x, double y, double maxWidth) {
    final tp = _layout(maxWidth);
    tp.paint(canvas, Offset(x, y + topGap));
    return topGap + tp.height + bottomGap;
  }
}

class _RowOp extends _DrawOp {
  final String left;
  final String right;
  final TextStyle leftStyle;
  final TextStyle rightStyle;
  final double bottomGap;
  TextPainter? _leftPainter;
  TextPainter? _rightPainter;

  _RowOp(
    this.left,
    this.right,
    this.leftStyle,
    this.rightStyle, {
    this.bottomGap = 4,
  });

  void _ensureLayout(double maxWidth) {
    if (_leftPainter != null && _rightPainter != null) return;
    final rp = TextPainter(
      text: TextSpan(text: right, style: rightStyle),
      textAlign: TextAlign.right,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth * 0.6);

    final leftMax = (maxWidth - rp.width - 16).clamp(80.0, maxWidth);
    final lp = TextPainter(
      text: TextSpan(text: left, style: leftStyle),
      textAlign: TextAlign.left,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: leftMax);

    _rightPainter = rp;
    _leftPainter = lp;
  }

  @override
  double measure(double maxWidth) {
    _ensureLayout(maxWidth);
    final h = _leftPainter!.height > _rightPainter!.height
        ? _leftPainter!.height
        : _rightPainter!.height;
    return h + bottomGap;
  }

  @override
  double draw(Canvas canvas, double x, double y, double maxWidth) {
    _ensureLayout(maxWidth);
    final lp = _leftPainter!;
    final rp = _rightPainter!;
    lp.paint(canvas, Offset(x, y));
    rp.paint(canvas, Offset(x + maxWidth - rp.width, y));
    final h = lp.height > rp.height ? lp.height : rp.height;
    return h + bottomGap;
  }
}

class _DashedDividerOp extends _DrawOp {
  const _DashedDividerOp();

  static const double _pad = 16;

  @override
  double measure(double maxWidth) => _pad * 2 + 2;

  @override
  double draw(Canvas canvas, double x, double y, double maxWidth) {
    final paint = Paint()
      ..color = ReceiptImageService._dividerColor
      ..strokeWidth = 2;
    final lineY = y + _pad + 1;
    const dash = 10.0;
    const gap = 8.0;
    var cur = x;
    final end = x + maxWidth;
    while (cur < end) {
      final segEnd = (cur + dash < end) ? cur + dash : end;
      canvas.drawLine(Offset(cur, lineY), Offset(segEnd, lineY), paint);
      cur += dash + gap;
    }
    return _pad * 2 + 2;
  }
}

class _BadgeOp extends _DrawOp {
  final String label;
  final Color background;
  final Color foreground;

  const _BadgeOp({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  double measure(double maxWidth) => 48;

  @override
  double draw(Canvas canvas, double x, double y, double maxWidth) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: foreground,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth - 32);

    final pillW = tp.width + 28;
    final pillH = tp.height + 12;
    final left = x + (maxWidth - pillW) / 2;
    final top = y + 8;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, pillW, pillH),
        const Radius.circular(8),
      ),
      Paint()..color = background,
    );
    tp.paint(canvas, Offset(left + 14, top + 6));
    return 48;
  }
}

final receiptImageServiceProvider = Provider<ReceiptImageService>((ref) {
  return const ReceiptImageService();
});

Future<String> shareTransactionReceiptImage({
  required WidgetRef ref,
  required int transactionId,
}) async {
  final db = ref.read(appDatabaseProvider);
  final store =
      await ref.read(storeSettingsNotifierProvider.notifier).ensureLoaded();
  return ref.read(receiptImageServiceProvider).shareReceiptImage(
        db: db,
        transactionId: transactionId,
        store: store,
      );
}
