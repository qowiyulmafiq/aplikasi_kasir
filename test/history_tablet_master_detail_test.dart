import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_mobile_app/data/database/app_database.dart';
import 'package:pos_mobile_app/providers/database_provider.dart';
import 'package:pos_mobile_app/screens/history/history_screen.dart';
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

  testWidgets(
      'tablet landscape shows 2-pane master-detail, auto-selects latest, and switches selection',
      (tester) async {
    await seedTwoTransactions();
    await pumpHistory(tester, const Size(1280, 800));

    expect(find.byType(VerticalDivider), findsOneWidget);
    // Latest transaction (#TRX-0002) is auto-selected on the right pane.
    expect(find.text('Detail Transaksi'), findsOneWidget);
    expect(find.text('Roti Bakar'), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Budi'), findsOneWidget);

    // Receipt card in right pane is centered and capped at maxWidth 500.
    final receiptCard = find.byKey(const ValueKey('historyDetailCard'));
    expect(receiptCard, findsOneWidget);
    expect(tester.getSize(receiptCard).width, lessThanOrEqualTo(500));

    // Left list rows hide the redundant trash icon in tablet 2-pane mode
    // (only the detail pane's Hapus button has Icons.delete_outline).
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    // Tap older transaction (#TRX-0001) to switch right pane.
    await tester.tap(find.text('#TRX-0001'));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Hitam'), findsOneWidget);
    expect(find.text('Tunai'), findsOneWidget);
    expect(find.text('Andi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });

  testWidgets(
      'tablet shows empty detail prompt when no transactions exist',
      (tester) async {
    await pumpHistory(tester, const Size(1280, 800));

    expect(find.byType(VerticalDivider), findsOneWidget);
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
    expect(tester.takeException(), isNull);

    await cleanup(tester);
  });
}
