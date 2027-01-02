import 'dart:convert';

import 'package:intl/intl.dart';

import '../../utils/currency_formatter.dart';

enum ReceiptPaperSize {
  mm58(32),
  mm80(48);

  const ReceiptPaperSize(this.columns);

  /// Jumlah karakter Font A per baris.
  final int columns;

  static ReceiptPaperSize fromSetting(String ukuranKertas) {
    return ukuranKertas.trim() == '80mm'
        ? ReceiptPaperSize.mm80
        : ReceiptPaperSize.mm58;
  }
}

class ReceiptItem {
  final String nama;
  final int kuantitas;
  final int hargaSatuan;
  final int subtotal;

  const ReceiptItem({
    required this.nama,
    required this.kuantitas,
    required this.hargaSatuan,
    required this.subtotal,
  });
}

class ReceiptData {
  final int? nomorTransaksi;
  final DateTime tanggal;
  final String namaToko;
  final String alamat;
  final String telepon;
  final String pesanFooter;
  final bool tampilkanNamaKasir;
  final String? namaKasir;
  final List<ReceiptItem> items;
  final int subtotal;
  final int diskon;
  final int pajak;
  final double persentasePajak;
  final int total;
  final String? metodePembayaran;
  final int? nominalBayar;
  final int? kembalian;
  final String? catatan;
  final ReceiptPaperSize paperSize;

  const ReceiptData({
    this.nomorTransaksi,
    required this.tanggal,
    required this.namaToko,
    this.alamat = '',
    this.telepon = '',
    this.pesanFooter = '',
    this.tampilkanNamaKasir = true,
    this.namaKasir,
    required this.items,
    required this.subtotal,
    this.diskon = 0,
    required this.pajak,
    this.persentasePajak = 0,
    required this.total,
    this.metodePembayaran,
    this.nominalBayar,
    this.kembalian,
    this.catatan,
    this.paperSize = ReceiptPaperSize.mm58,
  });

  /// Membangun data struk dari snapshot transaksi yang tersimpan.
  ///
  /// Transaksi lama (sebelum schema v5) tidak punya `subtotal`/`pajak`;
  /// nilainya diturunkan dari rincian item dan selisih total.
  factory ReceiptData.fromStoredTransaction({
    required int id,
    required DateTime tanggal,
    required int totalHarga,
    int? subtotal,
    int? diskon,
    int? pajak,
    double? persentasePajak,
    String? metodePembayaran,
    int? nominalBayar,
    int? kembalian,
    String? namaKasir,
    String? catatan,
    required List<ReceiptItem> items,
    required String namaToko,
    String alamat = '',
    String telepon = '',
    String pesanFooter = '',
    bool tampilkanNamaKasir = true,
    String ukuranKertas = '58mm',
  }) {
    final derivedSubtotal =
        subtotal ?? items.fold<int>(0, (sum, item) => sum + item.subtotal);
    final selisih = totalHarga - derivedSubtotal;
    final derivedPajak = pajak ?? (selisih > 0 ? selisih : 0);

    return ReceiptData(
      nomorTransaksi: id,
      tanggal: tanggal,
      namaToko: namaToko,
      alamat: alamat,
      telepon: telepon,
      pesanFooter: pesanFooter,
      tampilkanNamaKasir: tampilkanNamaKasir,
      namaKasir: namaKasir,
      items: items,
      subtotal: derivedSubtotal,
      diskon: diskon ?? 0,
      pajak: derivedPajak,
      persentasePajak: persentasePajak ?? 0,
      total: totalHarga,
      metodePembayaran: metodePembayaran,
      nominalBayar: nominalBayar,
      kembalian: kembalian,
      catatan: catatan,
      paperSize: ReceiptPaperSize.fromSetting(ukuranKertas),
    );
  }
}

/// Menghasilkan byte ESC/POS untuk satu struk.
///
/// Dipisah dari transport (Bluetooth/USB) agar deterministik dan mudah diuji.
/// Tidak memakai perintah potong kertas — printer 58 mm umumnya tanpa cutter;
/// kertas ditarik dengan feed 4 baris di akhir.
List<int> buildReceiptBytes(ReceiptData data) {
  final writer = _EscPosWriter();
  final columns = data.paperSize.columns;
  final divider = '-' * columns;

  writer.init();

  writer.alignCenter();
  final namaToko = _sanitize(data.namaToko.trim()).toUpperCase();
  writer.bold = true;
  for (final line in _wrapText(namaToko, columns)) {
    writer.line(line);
  }
  writer.bold = false;
  for (final info in [data.alamat, data.telepon]) {
    for (final line in _wrapText(info, columns)) {
      writer.line(line);
    }
  }

  writer.alignLeft();
  writer.line(divider);
  writer.line(DateFormat('dd/MM/yyyy HH:mm').format(data.tanggal));
  if (data.nomorTransaksi != null) {
    writer.line('#TRX-${data.nomorTransaksi!.toString().padLeft(4, '0')}');
  }
  final kasir = data.namaKasir?.trim() ?? '';
  if (data.tampilkanNamaKasir && kasir.isNotEmpty) {
    for (final line in _wrapText('Kasir: $kasir', columns)) {
      writer.line(line);
    }
  }
  writer.line(divider);

  for (final item in data.items) {
    writer.bold = true;
    for (final line in _wrapText(item.nama, columns)) {
      writer.line(line);
    }
    writer.bold = false;
    final qtyHarga =
        '${item.kuantitas} x ${CurrencyFormatter.formatRupiah(item.hargaSatuan)}';
    final itemSubtotal = CurrencyFormatter.formatRupiah(item.subtotal);
    for (final line in _twoColumns(qtyHarga, itemSubtotal, columns)) {
      writer.line(line);
    }
  }

  writer.line(divider);

  if (data.pajak > 0 || data.diskon > 0) {
    for (final line in _twoColumns(
      'Subtotal',
      CurrencyFormatter.formatRupiah(data.subtotal),
      columns,
    )) {
      writer.line(line);
    }
  }

  if (data.diskon > 0) {
    for (final line in _twoColumns(
      'Diskon',
      '-${CurrencyFormatter.formatRupiah(data.diskon)}',
      columns,
    )) {
      writer.line(line);
    }
  }

  if (data.pajak > 0) {
    final labelPajak = data.persentasePajak > 0
        ? 'Pajak (${_formatPercent(data.persentasePajak)}%)'
        : 'Pajak';
    for (final line in _twoColumns(
      labelPajak,
      CurrencyFormatter.formatRupiah(data.pajak),
      columns,
    )) {
      writer.line(line);
    }
  }

  writer.bold = true;
  for (final line in _twoColumns(
    'TOTAL',
    CurrencyFormatter.formatRupiah(data.total),
    columns,
  )) {
    writer.line(line);
  }
  writer.bold = false;

  final metode = data.metodePembayaran?.trim() ?? '';
  if (metode.isNotEmpty) {
    final nominal = data.nominalBayar ?? data.total;
    for (final line in _twoColumns(
      _paymentLabel(metode),
      CurrencyFormatter.formatRupiah(nominal),
      columns,
    )) {
      writer.line(line);
    }
    if (_isCash(metode) && data.kembalian != null) {
      for (final line in _twoColumns(
        'Kembalian',
        CurrencyFormatter.formatRupiah(data.kembalian!),
        columns,
      )) {
        writer.line(line);
      }
    }
  }

  final catatan = data.catatan?.trim() ?? '';
  if (catatan.isNotEmpty) {
    writer.line(divider);
    for (final line in _wrapText('Catatan: $catatan', columns)) {
      writer.line(line);
    }
  }

  if (_sanitize(data.pesanFooter.trim()).isNotEmpty) {
    writer.line(divider);
    writer.alignCenter();
    for (final line in _wrapText(data.pesanFooter, columns)) {
      writer.line(line);
    }
    writer.alignLeft();
  }

  writer.feed(4);
  return writer.bytes;
}

/// Struk singkat untuk tombol "Tes Cetak" di pengaturan printer.
List<int> buildTestPrintBytes({
  required String namaToko,
  String alamat = '',
  String telepon = '',
  String pesanFooter = '',
  String ukuranKertas = '58mm',
  DateTime? waktu,
}) {
  final columns = ReceiptPaperSize.fromSetting(ukuranKertas).columns;
  final divider = '-' * columns;
  final writer = _EscPosWriter();

  writer.init();
  writer.alignCenter();
  writer.bold = true;
  for (final line in _wrapText(namaToko.trim().toUpperCase(), columns)) {
    writer.line(line);
  }
  writer.bold = false;
  for (final info in [alamat, telepon]) {
    for (final line in _wrapText(info, columns)) {
      writer.line(line);
    }
  }

  writer.alignLeft();
  writer.line(divider);
  writer.alignCenter();
  writer.line('TES CETAK BERHASIL');
  writer.line(DateFormat('dd/MM/yyyy HH:mm').format(waktu ?? DateTime.now()));

  if (_sanitize(pesanFooter.trim()).isNotEmpty) {
    writer.alignLeft();
    writer.line(divider);
    writer.alignCenter();
    for (final line in _wrapText(pesanFooter, columns)) {
      writer.line(line);
    }
  }

  writer.feed(4);
  return writer.bytes;
}

String _paymentLabel(String metode) {
  switch (metode.toLowerCase()) {
    case 'tunai':
    case 'cash':
      return 'Tunai';
    case 'qris':
      return 'QRIS';
    case 'debit':
      return 'Debit';
    case 'kredit':
      return 'Kredit';
    case 'transfer':
      return 'Transfer';
    default:
      return _sanitize(metode);
  }
}

bool _isCash(String metode) {
  final lower = metode.toLowerCase();
  return lower == 'tunai' || lower == 'cash';
}

String _formatPercent(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .replaceAll('.', ',');
}

/// Memecah teks menjadi baris selebar [width] karakter (word wrap).
List<String> _wrapText(String input, int width) {
  final text = _sanitize(input).trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text.isEmpty) return const [];

  final lines = <String>[];
  var current = '';

  for (final word in text.split(' ')) {
    if (word.length > width) {
      if (current.isNotEmpty) {
        lines.add(current);
        current = '';
      }
      var rest = word;
      while (rest.length > width) {
        lines.add(rest.substring(0, width));
        rest = rest.substring(width);
      }
      current = rest;
      continue;
    }

    if (current.isEmpty) {
      current = word;
    } else if (current.length + 1 + word.length <= width) {
      current = '$current $word';
    } else {
      lines.add(current);
      current = word;
    }
  }

  if (current.isNotEmpty) lines.add(current);
  return lines;
}

/// Label rata kiri, nominal rata kanan. Jika tidak muat dalam satu baris,
/// nominal turun ke baris berikutnya (tetap rata kanan).
List<String> _twoColumns(String left, String right, int width) {
  final safeLeft = _sanitize(left).trim();
  final safeRight = _sanitize(right).trim();

  if (safeLeft.length + 1 + safeRight.length <= width) {
    final gap = width - safeLeft.length - safeRight.length;
    return ['$safeLeft${' ' * gap}$safeRight'];
  }

  final result = <String>[..._wrapText(safeLeft, width)];
  for (final line in _wrapText(safeRight, width)) {
    result.add('${' ' * (width - line.length)}$line');
  }
  return result;
}

/// ESC/POS printer hanya andal untuk karakter Latin-1; karakter lain
/// (emoji, aksara non-Latin) diganti '?' agar tidak error saat encode.
String _sanitize(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune == 0x0A || rune == 0x0D || rune == 0x09) {
      buffer.write(' ');
    } else if ((rune >= 0x20 && rune <= 0x7E) ||
        (rune >= 0xA0 && rune <= 0xFF)) {
      buffer.writeCharCode(rune);
    } else {
      buffer.write('?');
    }
  }
  return buffer.toString();
}

class _EscPosWriter {
  final List<int> _bytes = [];
  bool _bold = false;
  int _align = 0;

  List<int> get bytes => _bytes;

  void init() {
    _bytes.addAll(const [0x1B, 0x40]); // ESC @
    _bold = false;
    _align = 0;
  }

  void setAlign(int align) {
    if (_align == align) return;
    _align = align;
    _bytes.addAll([0x1B, 0x61, align]); // ESC a n
  }

  void alignLeft() => setAlign(0);

  void alignCenter() => setAlign(1);

  set bold(bool value) {
    if (_bold == value) return;
    _bold = value;
    _bytes.addAll([0x1B, 0x45, value ? 1 : 0]); // ESC E n
  }

  void line(String text) {
    _bytes.addAll(latin1.encode(text));
    _bytes.add(0x0A);
  }

  void feed(int lines) {
    _bytes.addAll([0x1B, 0x64, lines]); // ESC d n
  }
}
