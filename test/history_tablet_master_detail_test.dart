import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/providers/history_provider.dart';
import 'package:pos_mobile_app/screens/history/history_screen.dart';
import 'package:pos_mobile_app/utils/date_formatter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> seedTwoTransactions() async {
    final b1 = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Kopi Hitam',
        kategori: 'Minuman',
        harga: 10000,
        stok: const Value(20),
      ),
    );
    final b2 = await db.insertBarang(
      BarangCompanion.insert(
        nama: 'Roti Bakar',
        kategori: 'Makanan',
        harga: 18000,
        stok: const Value(20),
      ),
    );

    await db.simpanTransaksi(
      totalHarga: 10000,
      subtotal: 10000,
      pajak: 0,
      persentasePajak: 0,
      metodePembayaran: 'tunai',
      nominalBayar: 20000,
      kembalian: 10000,
      namaKasir: 'Andi',
      rincianKeranjang: [
        DetailTransaksiCompanion(
          idBarang: Value(b1),
          namaBarang: const Value('Kopi Hitam'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(10000),
          subtotal: const Value(10000),
        ),
      ],
    );

    await db.simpanTransaksi(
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
          namaBarang: const Value('Roti Bakar'),
          kuantitas: const Value(1),
          hargaSatuan: const Value(18000),
          subtotal: const Value(18000),
        ),
      ],
    );
  }

  Future<void> pumpHistory(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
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
  }

  Future<void> cleanup(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  }

  test('matchesDateFilter supports yesterday and custom date range', () {
    final now = DateTime(2026, 12, 28, 15, 0);
    final todayDate = DateTime(2026, 12, 28, 9, 0);
    final yesterdayDate = DateTime(2026, 12, 27, 23, 59);
    final olderDate = DateTime(2026, 12, 20, 10, 0);

    expect(
      matchesDateFilter(yesterdayDate, DateFilter.yesterday, now: now),
      isTrue,
    );
    expect(
      matchesDateFilter(todayDate, DateFilter.yesterday, now: now),
      isFalse,
    );

    final range = DateTimeRange(
      start: DateTime(2026, 12, 20),
      end: DateTime(2026, 12, 27),
    );
    expect(
      matchesDateFilter(olderDate, DateFilter.custom,
          now: now, customRange: range),
      isTrue,
    );
    expect(
      matchesDateFilter(yesterdayDate, DateFilter.custom,
          now: now, customRange: range),
      isTrue,
    );
    expect(
      matchesDateFilter(todayDate, DateFilter.custom,
          now: now, customRange: range),
      isFalse,
    );
  });

  test('DateFormatter formats Indonesian month abbreviations', () {
    expect(DateFormatter.formatDateId(DateTime(2026, 12, 28)), '28 Des 2026');
    expect(DateFormatter.formatDateId(DateTime(2026, 5, 1)), '01 Mei 2026');
    expect(DateFormatter.formatDateId(DateTime(2026, 8, 17)), '17 Agu 2026');
    expect(DateFormatter.formatDateId(DateTime(2026, 10, 5)), '05 Okt 2026');
  });

  testWidgets(
      'tablet landscape shows 2-pane master-detail, payment breakdown, and cancels transaction excluding it from omzet',
      (tester) async {
    await seedTwoTransactions();
    await pumpHistory(tester, const Size(1280, 800));

    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('Roti Bakar'), findsOneWidget);
    expect(find.text('QRIS / Transfer'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    // Total Omzet = 10.000 + 18.000 = Rp 28.000 (also day subtotal).
    expect(find.byKey(const ValueKey('historyHeroSummaryCard')), findsOneWidget);
    expect(find.byKey(const ValueKey('historyPaymentRatioBar')), findsOneWidget);
    expect(find.text('2 transaksi'), findsOneWidget);
    expect(find.text('Rp 28.000'), findsAtLeastNWidgets(2));
    expect(find.text('Tunai: '), findsOneWidget);
    expect(find.text('QRIS/Transfer: '), findsOneWidget);

    // Receipt card in right pane is centered and capped at maxWidth 500.
    final receiptCard = find.byKey(const ValueKey('historyDetailCard'));
    expect(receiptCard, findsOneWidget);
    expect(tester.getSize(receiptCard).width, lessThanOrEqualTo(500));

    // Cancel #TRX-0002 (Rp 18.000) via confirmation dialog.
    await tester.tap(find.text('Batalkan Transaksi'));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Kembalikan stok barang (restock)'), findsOneWidget);

    await tester.tap(find.text('Ya, Batalkan'));
    await tester.pumpAndSettle();

    // Cancelled transaction remains in history with Dibatalkan badge,
    // Batalkan button is hidden, and Total Omzet drops to Rp 10.000.
    expect(find.text('Dibatalkan'), findsAtLeastNWidgets(1));
    expect(find.text('Batalkan Transaksi'), findsNothing);
    expect(find.text('Rp 10.000'), findsAtLeastNWidgets(2));

    // Tap older active transaction (#TRX-0001) to switch right pane.
    await tester.tap(find.text('#TRX-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Hitam'), findsOneWidget);
    expect(find.text('Tunai'), findsOneWidget);
    expect(find.text('Andi'), findsOneWidget);
    expect(find.text('Batalkan Transaksi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });

  testWidgets('search empty state shows Reset Pencarian and restores list',
      (tester) async {
    await seedTwoTransactions();
    await pumpHistory(tester, const Size(1280, 800));

    await tester.enterText(find.byType(TextField), '9999');
    await tester.pumpAndSettle();

    expect(find.text('Transaksi tidak ditemukan'), findsOneWidget);
    expect(find.text('Reset Pencarian'), findsOneWidget);

    await tester.tap(find.text('Reset Pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('#TRX-0002'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });

  testWidgets(
      'tablet shows empty list and empty detail prompt when no transactions exist',
      (tester) async {
    await pumpHistory(tester, const Size(1280, 800));

    expect(find.byType(VerticalDivider), findsOneWidget);
    expect(find.byKey(const ValueKey('historyHeroSummaryCard')), findsOneWidget);
    expect(find.byKey(const ValueKey('historyPaymentRatioBar')), findsNothing);
    expect(find.text('0 transaksi'), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsOneWidget);
    expect(find.text('Pilih transaksi untuk melihat rincian'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });

  testWidgets('phone (<800dp) stays single-column and opens detail bottom sheet',
      (tester) async {
    await seedTwoTransactions();
    await pumpHistory(tester, const Size(400, 800));

    expect(find.byType(VerticalDivider), findsNothing);
    expect(find.text('Detail Transaksi'), findsNothing);

    await tester.tap(find.text('#TRX-0002'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('Roti Bakar'), findsOneWidget);
    expect(find.text('Batalkan Transaksi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });
}
