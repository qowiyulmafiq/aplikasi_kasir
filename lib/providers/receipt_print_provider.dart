import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/printer/receipt_print_service.dart';
import 'database_provider.dart';
import 'printer_service_provider.dart';

/// Layanan cetak struk dari snapshot transaksi tersimpan.
final receiptPrintServiceProvider = Provider<ReceiptPrintService>((ref) {
  return ReceiptPrintService(
    db: ref.watch(appDatabaseProvider),
    printerService: ref.watch(printerServiceProvider),
  );
});
