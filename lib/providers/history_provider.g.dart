// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$transactionsStreamHash() =>
    r'ad882105ca81aa6d7d5568f25843cd87eb8e54b1';

/// See also [transactionsStream].
@ProviderFor(transactionsStream)
final transactionsStreamProvider =
    AutoDisposeStreamProvider<List<TransaksiData>>.internal(
  transactionsStream,
  name: r'transactionsStreamProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$transactionsStreamHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef TransactionsStreamRef
    = AutoDisposeStreamProviderRef<List<TransaksiData>>;
String _$filteredTransactionsHash() =>
    r'0bc10d51ff112caa6d81f97dbe466ead8d37c21a';

/// See also [filteredTransactions].
@ProviderFor(filteredTransactions)
final filteredTransactionsProvider =
    AutoDisposeProvider<List<TransaksiData>>.internal(
  filteredTransactions,
  name: r'filteredTransactionsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$filteredTransactionsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FilteredTransactionsRef = AutoDisposeProviderRef<List<TransaksiData>>;
String _$filteredRevenueHash() => r'485a1a27bbdfd71a9e6ce8257ca475d1e4863859';

/// See also [filteredRevenue].
@ProviderFor(filteredRevenue)
final filteredRevenueProvider = AutoDisposeProvider<int>.internal(
  filteredRevenue,
  name: r'filteredRevenueProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$filteredRevenueHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FilteredRevenueRef = AutoDisposeProviderRef<int>;
String _$filteredTransactionCountHash() =>
    r'ede6d7288b95acf531448e8e932f80d4e536f1bf';

/// See also [filteredTransactionCount].
@ProviderFor(filteredTransactionCount)
final filteredTransactionCountProvider = AutoDisposeProvider<int>.internal(
  filteredTransactionCount,
  name: r'filteredTransactionCountProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$filteredTransactionCountHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FilteredTransactionCountRef = AutoDisposeProviderRef<int>;
String _$filteredPaymentBreakdownHash() =>
    r'9eed0db6b2c2fc4e36603d583948c6a5809d89d5';

/// See also [filteredPaymentBreakdown].
@ProviderFor(filteredPaymentBreakdown)
final filteredPaymentBreakdownProvider =
    AutoDisposeProvider<PaymentBreakdown>.internal(
  filteredPaymentBreakdown,
  name: r'filteredPaymentBreakdownProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$filteredPaymentBreakdownHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef FilteredPaymentBreakdownRef = AutoDisposeProviderRef<PaymentBreakdown>;
String _$historySearchQueryHash() =>
    r'a76709602f61260636caf3585090762954b6bd26';

/// See also [HistorySearchQuery].
@ProviderFor(HistorySearchQuery)
final historySearchQueryProvider =
    AutoDisposeNotifierProvider<HistorySearchQuery, String>.internal(
  HistorySearchQuery.new,
  name: r'historySearchQueryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$historySearchQueryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$HistorySearchQuery = AutoDisposeNotifier<String>;
String _$historyDateFilterHash() => r'ac19ad0a13f5ef2602839cd664743f55da4d8b8b';

/// See also [HistoryDateFilter].
@ProviderFor(HistoryDateFilter)
final historyDateFilterProvider =
    AutoDisposeNotifierProvider<HistoryDateFilter, DateFilter>.internal(
  HistoryDateFilter.new,
  name: r'historyDateFilterProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$historyDateFilterHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$HistoryDateFilter = AutoDisposeNotifier<DateFilter>;
String _$historyCustomDateRangeHash() =>
    r'3c7f2128a35825bd7bf8bd804fc1656605287036';

/// See also [HistoryCustomDateRange].
@ProviderFor(HistoryCustomDateRange)
final historyCustomDateRangeProvider = AutoDisposeNotifierProvider<
    HistoryCustomDateRange, DateTimeRange?>.internal(
  HistoryCustomDateRange.new,
  name: r'historyCustomDateRangeProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$historyCustomDateRangeHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$HistoryCustomDateRange = AutoDisposeNotifier<DateTimeRange?>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
