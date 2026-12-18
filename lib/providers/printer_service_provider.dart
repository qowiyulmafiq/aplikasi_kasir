import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/printer/printer_service.dart';

part 'printer_service_provider.g.dart';

@Riverpod(keepAlive: true)
PrinterService printerService(PrinterServiceRef ref) {
  return PrinterService();
}
