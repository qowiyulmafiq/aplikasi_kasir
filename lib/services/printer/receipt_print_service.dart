import '../../data/database/app_database.dart';
import '../../providers/store_settings_provider.dart';
import 'printer_device.dart';
import 'printer_service.dart';
import 'receipt_builder.dart';

/// Mencetak struk dari snapshot transaksi yang tersimpan di database.
///
/// Dipakai oleh auto-print setelah checkout, tombol "Cetak Struk" pada dialog
/// sukses, dan cetak ulang dari riwayat. Dengan begitu struk tidak bergantung
/// pada isi keranjang atau data barang yang mungkin sudah berubah/dihapus.
class ReceiptPrintService {
  const ReceiptPrintService({
    required this.db,
    required this.printerService,
  });

  final AppDatabase db;
  final PrinterService printerService;

  Future<ReceiptData> buildReceiptData({
    required int transactionId,
    required StoreSettings store,
  }) async {
    final trx = await db.getTransaksiById(transactionId);
    if (trx == null) {
      throw const PrinterException('Data transaksi tidak ditemukan.');
    }

    final details = await db.getDetailTransaksi(transactionId);
    return ReceiptData.fromStoredTransaction(
      id: trx.id,
      tanggal: trx.tanggalTransaksi,
      totalHarga: trx.totalHarga,
      subtotal: trx.subtotal,
      diskon: trx.diskon,
      pajak: trx.pajak,
      persentasePajak: trx.persentasePajak,
      metodePembayaran: trx.metodePembayaran,
      nominalBayar: trx.nominalBayar,
      kembalian: trx.kembalian,
      namaKasir: trx.namaKasir,
      catatan: trx.catatan,
      items: details
          .map(
            (row) => ReceiptItem(
              nama: row.nama,
              kuantitas: row.detail.kuantitas,
              hargaSatuan: row.detail.hargaSatuan,
              subtotal: row.detail.subtotal,
            ),
          )
          .toList(),
      namaToko: store.namaToko,
      alamat: store.alamat,
      telepon: store.telepon,
      pesanFooter: store.pesanFooter,
      tampilkanNamaKasir: store.tampilkanNamaKasir,
      ukuranKertas: store.ukuranKertas,
    );
  }

  Future<void> printTransaction({
    required int transactionId,
    required PrinterDevice? printer,
    required StoreSettings store,
  }) async {
    if (printer == null) {
      throw const PrinterException(
        'Belum ada printer dipilih. Pilih printer di Pengaturan > Operasional '
        '> Printer Struk.',
      );
    }

    final receipt = await buildReceiptData(
      transactionId: transactionId,
      store: store,
    );
    final bytes = buildReceiptBytes(receipt);
    await printerService.printBytes(printer, bytes);
  }
}
