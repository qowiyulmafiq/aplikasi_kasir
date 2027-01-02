import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/database/app_database.dart';
import 'database_provider.dart';

part 'history_provider.g.dart';

enum DateFilter { today, yesterday, last7Days, thisMonth, custom, all }

class PaymentBreakdown {
  final int tunai;
  final int qris;
  final int lainnya;

  const PaymentBreakdown({
    this.tunai = 0,
    this.qris = 0,
    this.lainnya = 0,
  });

  bool get hasAny => tunai > 0 || qris > 0 || lainnya > 0;
}

bool isTransactionActive(TransaksiData t) => t.status != 'dibatalkan';

bool matchesDateFilter(
  DateTime date,
  DateFilter filter, {
  DateTime? now,
  DateTimeRange? customRange,
}) {
  final ref = now ?? DateTime.now();
  final today = DateTime(ref.year, ref.month, ref.day);
  final target = DateTime(date.year, date.month, date.day);

  switch (filter) {
    case DateFilter.today:
      return target == today;
    case DateFilter.yesterday:
      final yesterday = today.subtract(const Duration(days: 1));
      return target == yesterday;
    case DateFilter.last7Days:
      final diff = today.difference(target).inDays;
      return diff >= 0 && diff < 7;
    case DateFilter.thisMonth:
      return date.year == ref.year && date.month == ref.month;
    case DateFilter.custom:
      if (customRange == null) return true;
      final start = DateTime(
        customRange.start.year,
        customRange.start.month,
        customRange.start.day,
      );
      final end = DateTime(
        customRange.end.year,
        customRange.end.month,
        customRange.end.day,
      );
      return !target.isBefore(start) && !target.isAfter(end);
    case DateFilter.all:
      return true;
  }
}

@riverpod
class HistorySearchQuery extends _$HistorySearchQuery {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }
}

@riverpod
class HistoryDateFilter extends _$HistoryDateFilter {
  @override
  DateFilter build() => DateFilter.today;

  void setFilter(DateFilter filter) {
    state = filter;
  }
}

@riverpod
class HistoryCustomDateRange extends _$HistoryCustomDateRange {
  @override
  DateTimeRange? build() => null;

  void setRange(DateTimeRange? range) {
    state = range;
  }
}

@riverpod
Stream<List<TransaksiData>> transactionsStream(TransactionsStreamRef ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchAllTransaksi();
}

@riverpod
List<TransaksiData> filteredTransactions(FilteredTransactionsRef ref) {
  final transactions = ref.watch(transactionsStreamProvider).valueOrNull ?? [];
  final searchQuery =
      ref.watch(historySearchQueryProvider).trim().toLowerCase();
  final dateFilter = ref.watch(historyDateFilterProvider);
  final customRange = ref.watch(historyCustomDateRangeProvider);

  final now = DateTime.now();

  final result = transactions.where((t) {
    // Jika sedang melakukan pencarian ID, cari di semua tanggal
    final bool dateMatch = searchQuery.isNotEmpty
        ? true
        : matchesDateFilter(
            t.tanggalTransaksi,
            dateFilter,
            now: now,
            customRange: customRange,
          );

    // Filter berdasarkan Pencarian ID Transaksi
    bool searchMatch = true;
    if (searchQuery.isNotEmpty) {
      final rawId = t.id.toString();
      final paddedId = rawId.padLeft(4, '0');
      final formattedId = '#trx-$paddedId';
      final formattedIdNoHash = 'trx-$paddedId';

      final cleanNumberQuery = searchQuery
          .replaceAll('#', '')
          .replaceAll('trx', '')
          .replaceAll('-', '')
          .trim();

      searchMatch = rawId.contains(searchQuery) ||
          paddedId.contains(searchQuery) ||
          formattedId.contains(searchQuery) ||
          formattedIdNoHash.contains(searchQuery) ||
          (cleanNumberQuery.isNotEmpty && rawId.contains(cleanNumberQuery)) ||
          (cleanNumberQuery.isNotEmpty && paddedId.contains(cleanNumberQuery));
    }

    return dateMatch && searchMatch;
  }).toList();

  // Selalu urutkan kronologis terbaru agar transaksi lama yang di-pull dari
  // Cloudflare D1 (dengan ID lokal baru) tetap berada di hari & urutan yang benar.
  result.sort((a, b) {
    final cmp = b.tanggalTransaksi.compareTo(a.tanggalTransaksi);
    return cmp != 0 ? cmp : b.id.compareTo(a.id);
  });
  return result;
}

@riverpod
int filteredRevenue(FilteredRevenueRef ref) {
  final transactions = ref.watch(filteredTransactionsProvider);
  return transactions
      .where(isTransactionActive)
      .fold(0, (sum, t) => sum + t.totalHarga);
}

@riverpod
int filteredTransactionCount(FilteredTransactionCountRef ref) {
  final transactions = ref.watch(filteredTransactionsProvider);
  return transactions.where(isTransactionActive).length;
}

@riverpod
PaymentBreakdown filteredPaymentBreakdown(FilteredPaymentBreakdownRef ref) {
  final transactions = ref.watch(filteredTransactionsProvider);
  int tunai = 0;
  int qris = 0;
  int lainnya = 0;

  for (final t in transactions) {
    if (!isTransactionActive(t)) continue;
    final method = t.metodePembayaran?.toLowerCase().trim();
    if (method == 'qris') {
      qris += t.totalHarga;
    } else if (method == 'tunai' || method == null || method.isEmpty) {
      tunai += t.totalHarga;
    } else {
      lainnya += t.totalHarga;
    }
  }

  return PaymentBreakdown(tunai: tunai, qris: qris, lainnya: lainnya);
}

/// Menghitung estimasi laba kotor `(hargaJual - hargaModal) * qty` dari
/// transaksi aktif yang sudah memiliki snapshot HPP (`hargaModal`).
/// Mengembalikan `null` jika belum ada item dengan HPP pada periode terpilih.
final filteredGrossProfitProvider =
    FutureProvider.autoDispose<({int grossProfit, int hppItemsCount})?>(
        (ref) async {
  final transactions = ref.watch(filteredTransactionsProvider);
  final activeIds =
      transactions.where(isTransactionActive).map((t) => t.id).toList();
  if (activeIds.isEmpty) return null;

  final db = ref.watch(appDatabaseProvider);
  final grouped = await db.getDetailTransaksiByTransaksiIds(activeIds);
  var profit = 0;
  var countWithHpp = 0;
  for (final trx in transactions) {
    if (!isTransactionActive(trx)) continue;
    final items = grouped[trx.id] ?? const [];
    for (final row in items) {
      final hpp = row.detail.hargaModal ?? row.barang?.hargaModal;
      if (hpp == null) continue;
      countWithHpp += row.detail.kuantitas;
      profit += (row.detail.hargaSatuan - hpp) * row.detail.kuantitas;
    }
    if (countWithHpp > 0) {
      profit -= (trx.diskon ?? 0);
    }
  }
  if (countWithHpp == 0) return null;
  return (grossProfit: profit, hppItemsCount: countWithHpp);
});
