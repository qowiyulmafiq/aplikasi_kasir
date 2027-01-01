import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/database/app_database.dart';
import 'cart_provider.dart';
import 'database_provider.dart';

part 'inventory_provider.g.dart';

@riverpod
class Inventory extends _$Inventory {
  @override
  Stream<List<BarangData>> build() {
    // Membaca stream dari database.
    // Setiap ada perubahan (tambah/edit/hapus/sync), UI dan keranjang aktif otomatis sinkron.
    final db = ref.watch(appDatabaseProvider);
    return db.watchAllBarang().map((items) {
      if (ref.exists(cartProvider)) {
        Future.microtask(() {
          if (ref.exists(cartProvider)) {
            ref.read(cartProvider.notifier).syncWithInventory(items);
          }
        });
      }
      return items;
    });
  }

  // Fungsi untuk menambah barang
  Future<void> addBarang(BarangCompanion barang) async {
    final db = ref.read(appDatabaseProvider);
    await db.insertBarang(barang);
  }

  // Fungsi untuk menambah banyak barang sekaligus dari Excel
  Future<void> batchAddBarang(List<BarangCompanion> listBarang) async {
    final db = ref.read(appDatabaseProvider);
    await db.batchInsertBarang(listBarang);
  }

  // Fungsi untuk mengedit barang
  Future<void> updateBarang(BarangData barang) async {
    final db = ref.read(appDatabaseProvider);
    await db.updateBarang(barang);
  }

  // Fungsi untuk menghapus barang
  Future<void> deleteBarang(BarangData barang) async {
    final db = ref.read(appDatabaseProvider);
    await db.deleteBarang(barang);
  }
}

enum ProductSortOption {
  namaAsc('Nama (A - Z)'),
  namaDesc('Nama (Z - A)'),
  hargaAsc('Harga (Termurah)'),
  hargaDesc('Harga (Termahal)'),
  stokAsc('Stok (Paling Sedikit)'),
  stokDesc('Stok (Paling Banyak)');

  final String label;
  const ProductSortOption(this.label);
}

// Helper generik untuk memfilter dan mengurutkan katalog barang
AsyncValue<List<BarangData>> _filterAndSortCatalog(
  AsyncValue<List<BarangData>> inventoryState,
  String searchQuery,
  String selectedCategory,
  ProductSortOption sortOption,
) {
  final query = searchQuery.toLowerCase();
  return inventoryState.whenData((daftarBarang) {
    final filtered = daftarBarang.where((barang) {
      final matchKategori =
          selectedCategory == 'Semua' || barang.kategori == selectedCategory;
      final matchPencarian = barang.nama.toLowerCase().contains(query);
      return matchKategori && matchPencarian;
    }).toList();

    _sortBarang(filtered, sortOption);
    return filtered;
  });
}

// --- STATE KASIR (POS) ---
final posSearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final posSelectedCategoryProvider = StateProvider.autoDispose<String>((ref) => 'Semua');
final posSortOptionProvider = StateProvider.autoDispose<ProductSortOption>((ref) => ProductSortOption.namaAsc);

final filteredPosCatalogProvider = Provider.autoDispose<AsyncValue<List<BarangData>>>((ref) {
  return _filterAndSortCatalog(
    ref.watch(inventoryProvider),
    ref.watch(posSearchQueryProvider),
    ref.watch(posSelectedCategoryProvider),
    ref.watch(posSortOptionProvider),
  );
});

// --- STATE INVENTARIS ---
final inventorySearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final inventorySelectedCategoryProvider = StateProvider.autoDispose<String>((ref) => 'Semua');
final inventorySortOptionProvider = StateProvider.autoDispose<ProductSortOption>((ref) => ProductSortOption.namaAsc);

final filteredInventoryProvider = Provider.autoDispose<AsyncValue<List<BarangData>>>((ref) {
  return _filterAndSortCatalog(
    ref.watch(inventoryProvider),
    ref.watch(inventorySearchQueryProvider),
    ref.watch(inventorySelectedCategoryProvider),
    ref.watch(inventorySortOptionProvider),
  );
});


void _sortBarang(List<BarangData> list, ProductSortOption option) {
  switch (option) {
    case ProductSortOption.namaAsc:
      list.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
      break;
    case ProductSortOption.namaDesc:
      list.sort((a, b) => b.nama.toLowerCase().compareTo(a.nama.toLowerCase()));
      break;
    case ProductSortOption.hargaAsc:
      list.sort((a, b) => a.harga.compareTo(b.harga));
      break;
    case ProductSortOption.hargaDesc:
      list.sort((a, b) => b.harga.compareTo(a.harga));
      break;
    case ProductSortOption.stokAsc:
      list.sort((a, b) => a.stok.compareTo(b.stok));
      break;
    case ProductSortOption.stokDesc:
      list.sort((a, b) => b.stok.compareTo(a.stok));
      break;
  }
}
