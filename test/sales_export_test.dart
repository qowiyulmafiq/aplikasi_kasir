import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/history_provider.dart';
import 'package:pos_mobile_app/providers/store_settings_provider.dart';
import 'package:pos_mobile_app/screens/history/history_screen.dart';
import 'package:pos_mobile_app/services/sales_export_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> cleanupWidgetTest(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  Future<void> seedSampleTransactions() async {
    final b1 = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Kopi Hitam, Panas ☕',
        kategori: 'Minuman',
        harga: 12000,
        stok: const Value(20),
      ),
    );
    final b2 = await db.insertBarang(
      BarangCompanion.insert(
        nama: '=Roti Bakar "Keju"',
        kategori: 'Makanan',
        harga: 18000,
        stok: const Value(20),
      ),
    );

    await db.simpanTransaksi(
      totalHarga: 24000,
      subtotal: 24000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'tunai',
      nominalBayar: 30000,
      kembalian: 6000,
      namaKasir: 'Andi',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(b1),
          namaBarang: const Value('Kopi Hitam, Panas ☕'),
          kuantitas: const Value(2),
          hargaSatuan: const Value(12000),
          subtotal: const Value(24000),
        ),
      ],
    );

    final trx2 = await db.simpanTransaksi(
      totalHarga: 18000,
      subtotal: 18000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'qris',
      nominalBayar: 18000,
      kembalian: 0,
      namaKasir: 'Budi',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(b2),
          namaBarang: const Value('=Roti Bakar "Keju"'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(18000),
          subtotal: const Value(18000),
        ),
      ],
    );

    // Batalkan transaksi ke-2 untuk menguji pengecualian omzet & toggle batal.
    await db.batalkanTransaksi(trx2, kembalikanStok: true);
  }

  test(
      'generates valid PDF, Excel (.xlsx), and CSV with accurate active totals',
      () async {
    await seedSampleTransactions();
    final all = await db.watchAllTransaksi().first;
    final store = StoreSettings(
      namaToko: 'Kopi Berkah ☕',
      alamat: 'Jl. Merdeka No. 1',
      telepon: '0812-0000-1111',
    );
    const service = SalesExportService();
    final now = DateTime.now();

    final report = await service.loadReport(
      db: db,
      allTransactions: all,
      store: store,
      dateFilter: DateFilter.today,
      includeCancelled: true,
      includeItemDetails: true,
      now: now,
    );

    // 2 transaksi tercatat, tetapi hanya 1 aktif (Rp 24.000).
    expect(report.transactions.length, 2);
    expect(report.activeCount, 1);
    expect(report.totalCancelledInPeriod, 1);
    expect(report.totalRevenue, 24000);
    expect(report.paymentBreakdown.tunai, 24000);
    expect(report.paymentBreakdown.qris, 0);
    expect(report.detailsByTransactionId.length, 2);

    // 1. PDF bytes valid (%PDF-) dan tidak gagal karena emoji ☕.
    final pdfBytes = await service.generateBytes(report, SalesExportFormat.pdf);
    expect(pdfBytes.length, greaterThan(500));
    expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');

    // 2. Excel (.xlsx) valid dengan 3 sheet & angka IntCellValue.
    final xlsxBytes =
        await service.generateBytes(report, SalesExportFormat.excel);
    final decodedExcel = Excel.decodeBytes(xlsxBytes);
    expect(
      decodedExcel.tables.keys,
      containsAll(['Ringkasan', 'Transaksi', 'Rincian Item']),
    );
    expect(decodedExcel.tables['Transaksi']!.maxRows, 3); // header + 2 trx
    expect(decodedExcel.tables['Rincian Item']!.maxRows, 3); // header + 2 item

    // Tanpa rincian item -> sheet 'Rincian Item' tidak dibuat.
    final summaryOnlyReport = await service.loadReport(
      db: db,
      allTransactions: all,
      store: store,
      dateFilter: DateFilter.today,
      includeCancelled: false,
      includeItemDetails: false,
      now: now,
    );
    expect(summaryOnlyReport.transactions.length, 1);
    expect(summaryOnlyReport.detailsByTransactionId, isEmpty);
    final xlsxNoDetail = Excel.decodeBytes(
      await service.generateBytes(summaryOnlyReport, SalesExportFormat.excel),
    );
    expect(xlsxNoDetail.tables.keys, isNot(contains('Rincian Item')));

    // 3. CSV valid: UTF-8 BOM, escaping koma/kutip, & guard formula injection.
    final csvBytes = await service.generateBytes(report, SalesExportFormat.csv);
    expect(csvBytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
    final csvText = utf8.decode(csvBytes.sublist(3));
    expect(csvText, contains('"Kopi Hitam, Panas ☕"'));
    expect(csvText, contains('"\'=Roti Bakar ""Keju"""'));
    expect(csvText, contains('Dibatalkan'));

    await db.close();
  });

  test('suggestedFileName formats custom range and single day cleanly', () async {
    final store = StoreSettings();
    final now = DateTime(2026, 12, 30, 11, 0);
    final report = SalesExportService.buildReport(
      allTransactions: const [],
      store: store,
      dateFilter: DateFilter.custom,
      customRange: DateTimeRange(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 15),
      ),
      now: now,
    );

    expect(
      report.suggestedFileName(SalesExportFormat.pdf),
      'laporan_penjualan_2026-12-01_sd_2026-12-15.pdf',
    );
    expect(
      report.suggestedFileName(SalesExportFormat.excel),
      'laporan_penjualan_2026-12-01_sd_2026-12-15.xlsx',
    );
    expect(
      report.suggestedFileName(SalesExportFormat.csv),
      'laporan_penjualan_2026-12-01_sd_2026-12-15.csv',
    );

    await db.close();
  });

  testWidgets(
      'tablet opens export Dialog, selects Excel, and saves via FilePicker callback',
      (tester) async {
    await seedSampleTransactions();
    String? savedFileName;
    Uint8List? savedBytes;
    SalesExportFormat? savedFormat;

    final fakeService = SalesExportService(
      saveFileOverride: ({
        required String fileName,
        required Uint8List bytes,
        required SalesExportFormat format,
      }) async {
        savedFileName = fileName;
        savedBytes = bytes;
        savedFormat = format;
        return '/downloads/$fileName';
      },
    );

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          salesExportServiceProvider.overrideWithValue(fakeService),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('historyExportButton')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Ekspor Laporan Penjualan'), findsOneWidget);
    expect(find.byKey(const ValueKey('exportPreviewFileName')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('exportPreviewFileName')))
          .data,
      endsWith('.pdf'),
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('exportFormat_excel')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('exportPreviewFileName')))
          .data,
      endsWith('.xlsx'),
    );

    await tester.tap(find.byKey(const ValueKey('exportSaveButton')));
    await tester.pumpAndSettle();

    expect(savedFormat, SalesExportFormat.excel);
    expect(savedFileName, endsWith('.xlsx'));
    expect(savedBytes, isNotNull);
    expect(Excel.decodeBytes(savedBytes!).tables.keys, contains('Transaksi'));
    expect(find.textContaining('Laporan disimpan:'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanupWidgetTest(tester);
  });

  testWidgets(
      'phone opens export bottom sheet and shares PDF via native share callback',
      (tester) async {
    await seedSampleTransactions();
    final tempDir = Directory.systemTemp.createTempSync('kasir_export_test_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    String? sharedPath;
    String? sharedMime;
    String? sharedText;
    final sharedCompleter = Completer<void>();

    final fakeService = SalesExportService(
      tempDirOverride: () async => tempDir,
      shareFileOverride: ({
        required String filePath,
        required String mimeType,
        required String subject,
        required String text,
      }) async {
        sharedPath = filePath;
        sharedMime = mimeType;
        sharedText = text;
        if (!sharedCompleter.isCompleted) {
          sharedCompleter.complete();
        }
      },
    );

    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          salesExportServiceProvider.overrideWithValue(fakeService),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('historyExportButton')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Ekspor Laporan Penjualan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('exportShareButton')));
    for (var i = 0; i < 30 && !sharedCompleter.isCompleted; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pumpAndSettle();

    expect(sharedMime, 'application/pdf');
    expect(sharedPath, isNotNull);
    expect(File(sharedPath!).existsSync(), isTrue);
    expect(sharedText, contains('Rp 24.000'));
    expect(find.textContaining('Laporan siap dibagikan:'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanupWidgetTest(tester);
  });

  testWidgets('empty period disables Simpan and Bagikan buttons',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('historyExportButton')));
    await tester.pumpAndSettle();

    final saveBtn = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('exportSaveButton')),
    );
    final shareBtn = tester.widget<FilledButton>(
      find.byKey(const ValueKey('exportShareButton')),
    );
    expect(saveBtn.onPressed, isNull);
    expect(shareBtn.onPressed, isNull);

    await cleanupWidgetTest(tester);
  });
}
