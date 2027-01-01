import 'dart:io';
import 'package:drift/drift.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import '../data/database/app_database.dart';

/// Class penampung hasil ekstraksi Excel
class ExcelImportResult {
  final List<BarangCompanion> items;
  final int totalBaris;
  final int sukses;
  final int dilewati;
  final String? error;

  ExcelImportResult({
    required this.items,
    required this.totalBaris,
    required this.sukses,
    required this.dilewati,
    this.error,
  });

  bool get isSuccess => error == null && items.isNotEmpty;
}

class ExcelImportService {
  /// Membuka file picker dan mengurai file Excel yang dipilih
  static Future<ExcelImportResult> pickAndParseExcel() async {
    try {
      // 1. Buka File Picker secara aman untuk Android SAF
      final FilePickerResult? pickerResult = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (pickerResult == null || pickerResult.files.isEmpty) {
        return ExcelImportResult(
          items: [],
          totalBaris: 0,
          sukses: 0,
          dilewati: 0,
          error: 'Pemilihan file dibatalkan.',
        );
      }

      final file = pickerResult.files.first;
      final fileName = file.name.toLowerCase();

      // Validasi ekstensi file secara manual agar tidak diblokir oleh MIME type provider Android
      if (!fileName.endsWith('.xlsx') && !fileName.endsWith('.xls')) {
        return ExcelImportResult(
          items: [],
          totalBaris: 0,
          sukses: 0,
          dilewati: 0,
          error: 'File yang dipilih bukan file Excel (.xlsx atau .xls).',
        );
      }

      List<int>? bytes = file.bytes;

      // Baca byte file secara aman dari path lokal Android/Desktop
      if ((bytes == null || bytes.isEmpty) && file.path != null) {
        final ioFile = File(file.path!);
        if (await ioFile.exists()) {
          bytes = await ioFile.readAsBytes();
        }
      }

      if (bytes == null || bytes.isEmpty) {
        return ExcelImportResult(
          items: [],
          totalBaris: 0,
          sukses: 0,
          dilewati: 0,
          error: 'Gagal membaca isi file Excel. Pastikan file tidak rusak.',
        );
      }

      return parseExcelBytes(bytes);
    } catch (e) {
      return ExcelImportResult(
        items: [],
        totalBaris: 0,
        sukses: 0,
        dilewati: 0,
        error: 'Terjadi kesalahan saat mengurai Excel: $e',
      );
    }
  }

  /// Mengurai byte file Excel menjadi daftar [BarangCompanion] valid.
  /// Dipisah dari FilePicker agar mudah diuji secara deterministik.
  static ExcelImportResult parseExcelBytes(List<int> bytes) {
    try {
      final excel = Excel.decodeBytes(bytes);
      if (excel.tables.isEmpty) {
        return ExcelImportResult(
          items: [],
          totalBaris: 0,
          sukses: 0,
          dilewati: 0,
          error: 'File Excel tidak memiliki lembar kerja (sheet).',
        );
      }

      // Ambil sheet pertama yang berisi data
      final String sheetName = excel.tables.keys.first;
      final Sheet? table = excel.tables[sheetName];

      if (table == null || table.maxRows <= 1) {
        return ExcelImportResult(
          items: [],
          totalBaris: 0,
          sukses: 0,
          dilewati: 0,
          error: 'Lembar kerja Excel kosong atau tidak memiliki data.',
        );
      }

      final List<BarangCompanion> parsedItems = [];
      int skippedCount = 0;

      // Cari indeks kolom berdasarkan nama header (baris pertama)
      int nameColIndex = 0;
      int categoryColIndex = 1;
      int priceColIndex = 2;
      int stockColIndex = -1;
      int minStockColIndex = -1;

      final headerRow = table.rows.first;
      for (int i = 0; i < headerRow.length; i++) {
        final cellValue = _getCellValueString(headerRow[i]).toLowerCase();
        if (cellValue.contains('nama') ||
            cellValue.contains('barang') ||
            cellValue.contains('item')) {
          nameColIndex = i;
        } else if (cellValue.contains('kategori') ||
            cellValue.contains('category')) {
          categoryColIndex = i;
        } else if (cellValue.contains('harga') || cellValue.contains('price')) {
          priceColIndex = i;
        } else if (cellValue.contains('stok_min') ||
            cellValue.contains('min_stok') ||
            cellValue.contains('minimal')) {
          minStockColIndex = i;
        } else if (cellValue.contains('stok') ||
            cellValue.contains('stock') ||
            cellValue.contains('qty')) {
          stockColIndex = i;
        }
      }

      // Iterasi setiap baris data (mulai dari baris ke-2 / indeks 1)
      for (int rowIndex = 1; rowIndex < table.maxRows; rowIndex++) {
        final row = table.rows[rowIndex];
        if (row.isEmpty) {
          skippedCount++;
          continue;
        }

        final rawNama = nameColIndex < row.length
            ? _getCellValueString(row[nameColIndex]).trim()
            : '';
        final rawKategori = categoryColIndex < row.length
            ? _getCellValueString(row[categoryColIndex]).trim()
            : '';
        final hargaVal = priceColIndex < row.length
            ? _parseNumberCell(row[priceColIndex])
            : null;
        final stokRaw = (stockColIndex >= 0 && stockColIndex < row.length)
            ? _parseNumberCell(row[stockColIndex])
            : 0;
        final stokMinRaw =
            (minStockColIndex >= 0 && minStockColIndex < row.length)
                ? _parseNumberCell(row[minStockColIndex])
                : 5;

        // Validasi: nama wajib diisi & harga tidak boleh negatif.
        if (rawNama.isEmpty || hargaVal == null || hargaVal < 0) {
          skippedCount++;
          continue;
        }

        // Batasi panjang sesuai skema Drift (Barang.nama <= 255, Kategori.nama <= 100).
        final namaFix =
            rawNama.length > 255 ? rawNama.substring(0, 255) : rawNama;
        final kategoriTrimmed =
            rawKategori.isEmpty ? 'Umum' : rawKategori;
        final kategoriFix = kategoriTrimmed.length > 100
            ? kategoriTrimmed.substring(0, 100)
            : kategoriTrimmed;
        final stokVal = (stokRaw ?? 0) < 0 ? 0 : (stokRaw ?? 0);
        final stokMinVal = (stokMinRaw ?? 5) < 0 ? 0 : (stokMinRaw ?? 5);

        parsedItems.add(
          BarangCompanion.insert(
            nama: namaFix,
            kategori: kategoriFix,
            harga: hargaVal,
            gambarPath: const Value.absent(),
            stok: Value(stokVal),
            stokMinimal: Value(stokMinVal),
            kelolaStok: const Value(true),
          ),
        );
      }

      return ExcelImportResult(
        items: parsedItems,
        totalBaris: table.maxRows - 1,
        sukses: parsedItems.length,
        dilewati: skippedCount,
      );
    } catch (e) {
      return ExcelImportResult(
        items: [],
        totalBaris: 0,
        sukses: 0,
        dilewati: 0,
        error: 'Terjadi kesalahan saat mengurai Excel: $e',
      );
    }
  }

  /// Helper untuk mengambil nilai sel sebagai String
  static String _getCellValueString(Data? cell) {
    if (cell == null || cell.value == null) return '';
    return cell.value.toString();
  }

  /// Mengonversi nilai angka sel Excel ke integer (rupiah).
  static int? _parseNumberCell(Data? cell) {
    if (cell == null || cell.value == null) return 0;
    final val = cell.value;
    if (val is IntCellValue) {
      return val.value;
    } else if (val is DoubleCellValue) {
      return val.value.round();
    } else {
      return parsePriceText(_getCellValueString(cell));
    }
  }

  /// Mengurai teks nominal/angka rupiah dengan aman terhadap format desimal
  /// Indonesia maupun internasional (mis. `"Rp 15.000,00"`, `"15000.00"`,
  /// `"15.000"`, `"15,000"`, `"15000"`).
  static int? parsePriceText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 0;

    final isNegative = trimmed.startsWith('-') ||
        (trimmed.startsWith('(') && trimmed.endsWith(')'));

    // Sisakan digit, titik, dan koma saja.
    final cleaned = trimmed.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (cleaned.isEmpty) return 0;

    final hasDot = cleaned.contains('.');
    final hasComma = cleaned.contains(',');

    String integerPart;
    double? decimalValue;

    if (hasDot && hasComma) {
      // Pemisah terakhir adalah desimal (mis. "15.000,50" atau "15,000.50").
      final lastDot = cleaned.lastIndexOf('.');
      final lastComma = cleaned.lastIndexOf(',');
      final decIdx = lastDot > lastComma ? lastDot : lastComma;
      final before = cleaned.substring(0, decIdx).replaceAll(RegExp(r'[.,]'), '');
      final after = cleaned.substring(decIdx + 1).replaceAll(RegExp(r'[.,]'), '');
      if (after.length <= 2) {
        decimalValue = double.tryParse('$before.$after');
      }
      integerPart = before;
    } else if (hasDot || hasComma) {
      final sep = hasDot ? '.' : ',';
      final parts = cleaned.split(sep);
      // Jika hanya ada 1 pemisah dan di belakangnya 1-2 digit (mis. "15000.00"
      // atau "15000,5"), perlakukan sebagai desimal; bila 3 digit ("15.000")
      // atau pemisah ganda ("1.500.000"), perlakukan sebagai pemisah ribuan.
      if (parts.length == 2 && parts[1].isNotEmpty && parts[1].length <= 2) {
        decimalValue = double.tryParse('${parts[0]}.${parts[1]}');
        integerPart = parts[0];
      } else {
        integerPart = cleaned.replaceAll(sep, '');
      }
    } else {
      integerPart = cleaned;
    }

    final parsed = decimalValue != null
        ? decimalValue.round()
        : int.tryParse(integerPart);
    if (parsed == null) return null;
    return isNegative ? -parsed : parsed;
  }
}
