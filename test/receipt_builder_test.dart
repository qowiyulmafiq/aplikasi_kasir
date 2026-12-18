import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/services/printer/receipt_builder.dart';

class _DecodedLine {
  final String text;
  final bool bold;
  final int align;

  const _DecodedLine(this.text, this.bold, this.align);
}

class _DecodedReceipt {
  final List<_DecodedLine> lines;
  final int feedLines;

  const _DecodedReceipt(this.lines, this.feedLines);

  List<String> get texts => lines.map((l) => l.text).toList();
}

/// Decoder minimal untuk test: mengumpulkan teks per baris beserta style
/// (bold/align) dan jumlah feed di akhir, mengabaikan perintah ESC/POS lain.
_DecodedReceipt _decode(List<int> bytes) {
  final lines = <_DecodedLine>[];
  final current = <int>[];
  var bold = false;
  var align = 0;
  var feed = 0;

  void flush() {
    lines.add(_DecodedLine(latin1.decode(current), bold, align));
    current.clear();
  }

  var i = 0;
  while (i < bytes.length) {
    final b = bytes[i];
    if (b == 0x1B && i + 1 < bytes.length) {
      final cmd = bytes[i + 1];
      if (cmd == 0x40) {
        bold = false;
        align = 0;
        i += 2;
        continue;
      }
      if (cmd == 0x61 && i + 2 < bytes.length) {
        align = bytes[i + 2];
        i += 3;
        continue;
      }
      if (cmd == 0x45 && i + 2 < bytes.length) {
        bold = bytes[i + 2] != 0;
        i += 3;
        continue;
      }
      if (cmd == 0x64 && i + 2 < bytes.length) {
        feed = bytes[i + 2];
        i += 3;
        continue;
      }
    }
    if (b == 0x0A) {
      flush();
      i++;
      continue;
    }
    current.add(b);
    i++;
  }
  if (current.isNotEmpty) flush();
  return _DecodedReceipt(lines, feed);
}

ReceiptData _sampleData({
  ReceiptPaperSize paperSize = ReceiptPaperSize.mm58,
  int pajak = 4200,
  double persentasePajak = 10,
  String? metodePembayaran = 'tunai',
  int? nominalBayar = 50000,
  int? kembalian = 3800,
  String? namaKasir = 'Budi',
  bool tampilkanNamaKasir = true,
  String alamat = 'Jl. Merdeka No. 45',
  String telepon = '0812-3456-7890',
  String pesanFooter = 'Terima kasih atas kunjungan Anda!',
  List<ReceiptItem>? items,
}) {
  return ReceiptData(
    nomorTransaksi: 1,
    tanggal: DateTime(2026, 12, 17, 14, 5),
    namaToko: 'Toko Kopi Berkah',
    alamat: alamat,
    telepon: telepon,
    pesanFooter: pesanFooter,
    tampilkanNamaKasir: tampilkanNamaKasir,
    namaKasir: namaKasir,
    items: items ??
        const [
          ReceiptItem(
            nama: 'Kopi Susu',
            kuantitas: 2,
            hargaSatuan: 15000,
            subtotal: 30000,
          ),
          ReceiptItem(
            nama: 'Roti Bakar',
            kuantitas: 1,
            hargaSatuan: 12000,
            subtotal: 12000,
          ),
        ],
    subtotal: 42000,
    pajak: pajak,
    persentasePajak: persentasePajak,
    total: 42000 + pajak,
    metodePembayaran: metodePembayaran,
    nominalBayar: nominalBayar,
    kembalian: kembalian,
    paperSize: paperSize,
  );
}

void main() {
  test('struk 58mm lengkap: header, item, pajak, tunai, footer, feed', () {
    final bytes = buildReceiptBytes(_sampleData());
    final receipt = _decode(bytes);
    final lines = receipt.lines;

    // Inisialisasi ESC @ dan tidak ada perintah cut (GS V).
    expect(bytes.sublist(0, 2), [0x1B, 0x40]);
    expect(_containsSequence(bytes, [0x1D, 0x56]), isFalse);

    // Semua baris maksimal 32 karakter (Font A 58 mm).
    for (final line in lines) {
      expect(line.text.length, lessThanOrEqualTo(32),
          reason: 'Baris terlalu lebar: "${line.text}"');
    }

    // Header toko: huruf besar, bold, rata tengah.
    final header = lines.firstWhere((l) => l.text == 'TOKO KOPI BERKAH');
    expect(header.bold, isTrue);
    expect(header.align, 1);
    expect(lines.any((l) => l.text == 'Jl. Merdeka No. 45' && l.align == 1),
        isTrue);
    expect(lines.any((l) => l.text == '0812-3456-7890' && l.align == 1),
        isTrue);
    expect(lines.where((l) => l.text == '-' * 32), isNotEmpty);

    final texts = receipt.texts;
    final dateIndex = texts.indexWhere(
        (t) => RegExp(r'^\d{2}/\d{2}/\d{4} \d{2}:\d{2}$').hasMatch(t));
    expect(dateIndex, greaterThan(0));
    expect(texts[dateIndex], '17/12/2026 14:05');
    expect(texts[dateIndex + 1], '#TRX-0001');
    expect(texts[dateIndex + 2], 'Kasir: Budi');

    // Item: nama bold, lalu "qty x harga" kiri dan subtotal kanan (32 kolom).
    final itemName = lines.firstWhere((l) => l.text == 'Kopi Susu');
    expect(itemName.bold, isTrue);
    final itemRow = lines.firstWhere((l) => l.text.startsWith('2 x Rp 15.000'));
    expect(itemRow.text.length, 32);
    expect(itemRow.text.endsWith('Rp 30.000'), isTrue);

    // Rincian pajak & total.
    final subtotalRow = lines.firstWhere((l) => l.text.startsWith('Subtotal'));
    expect(subtotalRow.text.length, 32);
    expect(subtotalRow.text.endsWith('Rp 42.000'), isTrue);
    final taxRow = lines.firstWhere((l) => l.text.startsWith('Pajak (10%)'));
    expect(taxRow.text.length, 32);
    expect(taxRow.text.endsWith('Rp 4.200'), isTrue);
    final totalRow = lines.firstWhere((l) => l.text.startsWith('TOTAL'));
    expect(totalRow.bold, isTrue);
    expect(totalRow.text.length, 32);
    expect(totalRow.text.endsWith('Rp 46.200'), isTrue);

    // Pembayaran tunai.
    final cashRow = lines.firstWhere((l) => l.text.startsWith('Tunai'));
    expect(cashRow.text.endsWith('Rp 50.000'), isTrue);
    final changeRow = lines.firstWhere((l) => l.text.startsWith('Kembalian'));
    expect(changeRow.text.endsWith('Rp 3.800'), isTrue);
    expect(changeRow.text.length, 32);

    // Footer rata tengah (di-wrap jika perlu) dan feed 4 baris.
    final footerLines = lines.where((l) => l.align == 1).skip(3).toList();
    expect(footerLines.map((l) => l.text).join(' '),
        'Terima kasih atas kunjungan Anda!');
    expect(receipt.feedLines, 4);
  });

  test('struk 80mm memakai 48 kolom', () {
    final bytes = buildReceiptBytes(_sampleData(paperSize: ReceiptPaperSize.mm80));
    final receipt = _decode(bytes);

    for (final line in receipt.lines) {
      expect(line.text.length, lessThanOrEqualTo(48));
    }
    expect(receipt.texts, contains('-' * 48));
    expect(receipt.texts.where((t) => t == '-' * 32), isEmpty);

    final totalRow = receipt.lines.firstWhere((l) => l.text.startsWith('TOTAL'));
    expect(totalRow.text.length, 48);
    expect(totalRow.text.endsWith('Rp 46.200'), isTrue);

    final itemRow =
        receipt.lines.firstWhere((l) => l.text.startsWith('2 x Rp 15.000'));
    expect(itemRow.text.length, 48);
    expect(itemRow.text.endsWith('Rp 30.000'), isTrue);
  });

  test('nama barang panjang di-wrap tanpa terpotong', () {
    const namaPanjang =
        'Kopi Susu Gula Aren Spesial Ukuran Besar Sekali';
    final bytes = buildReceiptBytes(_sampleData(
      items: const [
        ReceiptItem(
          nama: namaPanjang,
          kuantitas: 1,
          hargaSatuan: 25000,
          subtotal: 25000,
        ),
      ],
      pajak: 0,
      persentasePajak: 0,
    ));
    final receipt = _decode(bytes);
    final lines = receipt.lines;

    expect(lines.where((l) => l.text.startsWith('Kopi')).every((l) => l.bold),
        isTrue);
    final nameLines = lines
        .where((l) =>
            l.bold &&
            l.text != 'TOKO KOPI BERKAH' &&
            !l.text.startsWith('TOTAL'))
        .map((l) => l.text)
        .toList();
    expect(nameLines.length, greaterThan(1));
    expect(nameLines.join(' '), namaPanjang);
    for (final line in lines) {
      expect(line.text.length, lessThanOrEqualTo(32));
    }
    // Baris harga tetap muncul tepat setelah nama.
    final lastNamaIndex = lines.lastIndexWhere((l) => l.bold && nameLines.contains(l.text));
    expect(lines[lastNamaIndex + 1].text, startsWith('1 x Rp 25.000'));
  });

  test('tanpa pajak & QRIS: tidak menampilkan Subtotal/Pajak/Kembalian', () {
    final bytes = buildReceiptBytes(_sampleData(
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'qris',
      nominalBayar: 42000,
      kembalian: 0,
    ));
    final texts = _decode(bytes).texts;

    expect(texts.where((t) => t.startsWith('Subtotal')), isEmpty);
    expect(texts.where((t) => t.startsWith('Pajak')), isEmpty);
    expect(texts.where((t) => t.startsWith('Kembalian')), isEmpty);
    expect(texts.any((t) => t.startsWith('QRIS') && t.endsWith('Rp 42.000')),
        isTrue);
    expect(texts.any((t) => t.startsWith('TOTAL') && t.endsWith('Rp 42.000')),
        isTrue);
  });

  test('transaksi lama tanpa snapshot: fallback subtotal/pajak, tanpa pembayaran', () {
    final data = ReceiptData.fromStoredTransaction(
      id: 7,
      tanggal: DateTime(2026, 1, 2, 3, 4),
      totalHarga: 10000,
      subtotal: null,
      pajak: null,
      persentasePajak: null,
      metodePembayaran: null,
      nominalBayar: null,
      kembalian: null,
      namaKasir: null,
      items: const [
        ReceiptItem(
          nama: 'Teh Manis',
          kuantitas: 2,
          hargaSatuan: 4000,
          subtotal: 8000,
        ),
      ],
      namaToko: 'Toko Lama',
      tampilkanNamaKasir: true,
      ukuranKertas: '58mm',
    );

    expect(data.subtotal, 8000);
    expect(data.pajak, 2000);
    expect(data.persentasePajak, 0);

    final receipt = _decode(buildReceiptBytes(data));
    final texts = receipt.texts;
    expect(texts, contains('#TRX-0007'));
    expect(texts.any((t) => t.startsWith('Subtotal') && t.endsWith('Rp 8.000')),
        isTrue);
    expect(texts.any((t) => t.startsWith('Pajak') && t.endsWith('Rp 2.000')),
        isTrue);
    expect(texts.any((t) => t.startsWith('TOTAL') && t.endsWith('Rp 10.000')),
        isTrue);
    expect(texts.where((t) => t.startsWith('Kasir:')), isEmpty);
    expect(texts.where((t) => t.startsWith('Tunai')), isEmpty);
    expect(texts.where((t) => t.startsWith('QRIS')), isEmpty);
    expect(texts.where((t) => t.startsWith('Kembalian')), isEmpty);
  });

  test('transaksi lama tanpa pajak tidak menampilkan Subtotal/Pajak', () {
    final data = ReceiptData.fromStoredTransaction(
      id: 8,
      tanggal: DateTime(2026, 1, 2, 3, 4),
      totalHarga: 8000,
      items: const [
        ReceiptItem(
          nama: 'Teh Manis',
          kuantitas: 2,
          hargaSatuan: 4000,
          subtotal: 8000,
        ),
      ],
      namaToko: 'Toko Lama',
    );
    final texts = _decode(buildReceiptBytes(data)).texts;
    expect(texts.where((t) => t.startsWith('Subtotal')), isEmpty);
    expect(texts.where((t) => t.startsWith('Pajak')), isEmpty);
    expect(texts.where((t) => t.startsWith('TOTAL')), hasLength(1));
  });

  test('opsional: sembunyikan kasir dan lewati alamat/telepon/footer kosong', () {
    final data = _sampleData(
      tampilkanNamaKasir: false,
      namaKasir: 'Budi',
      alamat: '',
      telepon: '',
      pesanFooter: '',
      pajak: 0,
      persentasePajak: 0,
    );
    final receipt = _decode(buildReceiptBytes(data));
    final texts = receipt.texts;

    expect(texts.where((t) => t.startsWith('Kasir:')), isEmpty);
    // Tiga divider (header atas, bawah header, sebelum total), tanpa divider footer.
    expect(texts.where((t) => t == '-' * 32), hasLength(3));
    // Baris teks terakhir adalah Kembalian (tanpa footer).
    expect(receipt.lines.last.text.startsWith('Kembalian'), isTrue);
    expect(receipt.feedLines, 4);
  });

  test('persentase pajak desimal dan karakter non Latin-1 tidak error', () {
    final bytes = buildReceiptBytes(_sampleData(
      pajak: 4125,
      persentasePajak: 11.5,
      items: const [
        ReceiptItem(
          nama: 'Kopi 🚀 Enak',
          kuantitas: 1,
          hargaSatuan: 35000,
          subtotal: 35000,
        ),
      ],
    ));
    final texts = _decode(bytes).texts;
    expect(texts.any((t) => t.startsWith('Pajak (11,5%)')), isTrue);
    expect(texts, contains('Kopi ? Enak'));
  });

  test('buildTestPrintBytes: header toko, teks tes, 32 kolom, feed 4', () {
    final bytes = buildTestPrintBytes(
      namaToko: 'Toko Kopi Berkah',
      alamat: 'Jl. Merdeka No. 45',
      telepon: '0812-3456-7890',
      pesanFooter: 'Terima kasih',
      ukuranKertas: '58mm',
      waktu: DateTime(2026, 12, 17, 14, 5),
    );
    final receipt = _decode(bytes);
    for (final line in receipt.lines) {
      expect(line.text.length, lessThanOrEqualTo(32));
    }
    final texts = receipt.texts;
    expect(texts, contains('TOKO KOPI BERKAH'));
    expect(texts, contains('Jl. Merdeka No. 45'));
    expect(texts, contains('0812-3456-7890'));
    expect(texts, contains('TES CETAK BERHASIL'));
    expect(texts, contains('17/12/2026 14:05'));
    expect(texts, contains('Terima kasih'));
    expect(receipt.feedLines, 4);
  });

  test('ReceiptPaperSize.fromSetting memetakan 58mm/80mm', () {
    expect(ReceiptPaperSize.fromSetting('58mm').columns, 32);
    expect(ReceiptPaperSize.fromSetting('80mm').columns, 48);
    expect(ReceiptPaperSize.fromSetting('lainnya').columns, 32);
  });
}

bool _containsSequence(List<int> data, List<int> pattern) {
  for (var i = 0; i + pattern.length <= data.length; i++) {
    var match = true;
    for (var j = 0; j < pattern.length; j++) {
      if (data[i + j] != pattern[j]) {
        match = false;
        break;
      }
    }
    if (match) return true;
  }
  return false;
}
