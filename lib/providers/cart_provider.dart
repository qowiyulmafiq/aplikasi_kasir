import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../data/database/app_database.dart';
import 'database_provider.dart';
import 'operational_settings_provider.dart';

part 'cart_provider.g.dart';

// Model lokal khusus untuk menampung item di keranjang
class CartItem {
  final BarangData barang;
  final int kuantitas;

  CartItem({required this.barang, this.kuantitas = 1});

  // Kalkulasi subtotal per item
  int get subtotal => barang.harga * kuantitas;

  // Fungsi pembantu untuk memanipulasi data yang immutable
  CartItem copyWith({BarangData? barang, int? kuantitas}) {
    return CartItem(
      barang: barang ?? this.barang,
      kuantitas: kuantitas ?? this.kuantitas,
    );
  }
}

@Riverpod(keepAlive: true)
class Cart extends _$Cart {
  @override
  List<CartItem> build() {
    return []; // Keranjang selalu kosong saat pertama kali dibuka
  }

  /// Memperbarui snapshot [BarangData] di keranjang dengan data terbaru dari
  /// inventaris tanpa menghapus item sintetis (agar aman untuk unit/widget test).
  void syncWithInventory(List<BarangData> latestInventory) {
    if (state.isEmpty || latestInventory.isEmpty) return;
    final byId = <int, BarangData>{
      for (final b in latestInventory) b.id: b,
    };
    var changed = false;
    final updated = state.map((item) {
      final fresh = byId[item.barang.id];
      if (fresh != null && fresh != item.barang) {
        changed = true;
        return item.copyWith(barang: fresh);
      }
      return item;
    }).toList();
    if (changed) {
      state = updated;
    }
  }

  // Mendapatkan subtotal (sebelum pajak)
  int get subtotal {
    return state.fold(0, (total, item) => total + item.subtotal);
  }

  // Menghitung nominal pajak berdasarkan Operasional Settings (setelah diskon)
  int getTaxAmount(OperationalSettings settings, {int diskon = 0}) {
    if (!settings.enableTax || settings.taxPercentage <= 0) return 0;
    final taxable = (subtotal - diskon).clamp(0, subtotal);
    return (taxable * (settings.taxPercentage / 100)).round();
  }

  // Mendapatkan grand total dengan memperhitungkan diskon & pajak jika aktif
  int getGrandTotal(OperationalSettings settings, {int diskon = 0}) {
    final safeDiskon = diskon.clamp(0, subtotal);
    final afterDiskon = (subtotal - safeDiskon).clamp(0, subtotal);
    return afterDiskon + getTaxAmount(settings, diskon: safeDiskon);
  }

  // Getter grandTotal bawaan (mengambil setting operasional aktif)
  int get grandTotal {
    final settings = ref.read(operationalSettingsNotifierProvider);
    return getGrandTotal(settings);
  }

  // Menambahkan barang ke keranjang
  void addItem(BarangData barang) {
    // Cek apakah barang sudah ada di keranjang
    final existingIndex =
        state.indexWhere((item) => item.barang.id == barang.id);

    if (existingIndex >= 0) {
      // Jika sudah ada, tambahkan kuantitasnya +1 dan segarkan data barangnya
      final newState = [...state];
      final existingItem = newState[existingIndex];
      newState[existingIndex] = existingItem.copyWith(
        barang: barang,
        kuantitas: existingItem.kuantitas + 1,
      );
      state = newState;
    } else {
      // Jika belum ada, masukkan sebagai item baru
      state = [...state, CartItem(barang: barang)];
    }
  }

  // Mengurangi kuantitas barang
  void decreaseItem(BarangData barang) {
    final existingIndex =
        state.indexWhere((item) => item.barang.id == barang.id);
    if (existingIndex >= 0) {
      final existingItem = state[existingIndex];
      if (existingItem.kuantitas > 1) {
        // Kurangi kuantitas jika lebih dari 1
        final newState = [...state];
        newState[existingIndex] =
            existingItem.copyWith(kuantitas: existingItem.kuantitas - 1);
        state = newState;
      } else {
        // Hapus item jika kuantitas mencapai 0
        removeItem(barang);
      }
    }
  }

  // Menghapus barang sepenuhnya dari keranjang
  void removeItem(BarangData barang) {
    state = state.where((item) => item.barang.id != barang.id).toList();
  }

  // Membersihkan keranjang (misal saat batal transaksi)
  void clearCart() {
    state = [];
  }

  // Mengganti seluruh isi keranjang (dipakai saat melanjutkan pesanan tertahan)
  void replaceCart(List<CartItem> items) {
    state = [...items];
  }

  // Eksekusi penyimpanan ke database saat checkout.
  // Mengembalikan ID transaksi yang tersimpan, atau null bila keranjang kosong.
  Future<int?> checkout(
    OperationalSettings settings, {
    required String metodePembayaran,
    required int nominalBayar,
    required int kembalian,
    String? namaKasir,
    int diskon = 0,
    String? catatan,
  }) async {
    if (state.isEmpty) return null;

    final safeDiskon = diskon.clamp(0, subtotal);
    final totalTransaksi = getGrandTotal(settings, diskon: safeDiskon);
    final subtotalTransaksi = subtotal;
    final pajak = getTaxAmount(settings, diskon: safeDiskon);
    final cleanCatatan = (catatan?.trim().isNotEmpty == true)
        ? catatan!.trim()
        : null;
    final db = ref.read(appDatabaseProvider);

    // Mapping format CartItem lokal kita menjadi format Drift DetailTransaksi
    final rincian = state.map((item) {
      return DetailTransaksiCompanion(
        idBarang: Value(item.barang.id),
        namaBarang: Value(item.barang.nama), // Snapshot nama untuk cetak ulang
        kuantitas: Value(item.kuantitas),
        hargaSatuan: Value(item.barang.harga), // Bekukan harga saat ini
        hargaModal: Value(item.barang.hargaModal), // Snapshot HPP untuk laba kotor
        subtotal: Value(item.subtotal),
      );
    }).toList();

    // Simpan header + detail + snapshot pembayaran dalam satu transaksi DB
    final idTransaksi = await db.simpanTransaksi(
      totalHarga: totalTransaksi,
      rincianKeranjang: rincian,
      subtotal: subtotalTransaksi,
      diskon: safeDiskon > 0 ? safeDiskon : null,
      pajak: pajak,
      persentasePajak:
          settings.enableTax && settings.taxPercentage > 0 ? settings.taxPercentage : 0,
      metodePembayaran: metodePembayaran,
      nominalBayar: nominalBayar,
      kembalian: kembalian,
      namaKasir: namaKasir,
      catatan: cleanCatatan,
      kurangiStok: settings.enableStockManagement,
      cekStokTersedia:
          settings.enableStockManagement && !settings.allowZeroStockSales,
    );

    // Kosongkan keranjang setelah transaksi berhasil disimpan
    clearCart();
    return idTransaksi;
  }
}
