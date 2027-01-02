import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import 'cart_provider.dart';

/// Pesanan yang ditahan sementara (*Hold / Park Order*) agar kasir bisa
/// melayani antrean berikutnya tanpa kehilangan isi keranjang.
class HeldOrderItem {
  final int barangId;
  final String nama;
  final String kategori;
  final int harga;
  final int? hargaModal;
  final int stok;
  final int stokMinimal;
  final bool kelolaStok;
  final int kuantitas;

  const HeldOrderItem({
    required this.barangId,
    required this.nama,
    required this.kategori,
    required this.harga,
    this.hargaModal,
    required this.stok,
    required this.stokMinimal,
    required this.kelolaStok,
    required this.kuantitas,
  });

  factory HeldOrderItem.fromCartItem(CartItem item) => HeldOrderItem(
        barangId: item.barang.id,
        nama: item.barang.nama,
        kategori: item.barang.kategori,
        harga: item.barang.harga,
        hargaModal: item.barang.hargaModal,
        stok: item.barang.stok,
        stokMinimal: item.barang.stokMinimal,
        kelolaStok: item.barang.kelolaStok,
        kuantitas: item.kuantitas,
      );

  CartItem toCartItem() => CartItem(
        barang: BarangData(
          id: barangId,
          nama: nama,
          kategori: kategori,
          harga: harga,
          hargaModal: hargaModal,
          stok: stok,
          stokMinimal: stokMinimal,
          kelolaStok: kelolaStok,
          isSynced: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        kuantitas: kuantitas,
      );

  int get subtotal => harga * kuantitas;

  Map<String, dynamic> toJson() => {
        'barangId': barangId,
        'nama': nama,
        'kategori': kategori,
        'harga': harga,
        'hargaModal': hargaModal,
        'stok': stok,
        'stokMinimal': stokMinimal,
        'kelolaStok': kelolaStok,
        'kuantitas': kuantitas,
      };

  factory HeldOrderItem.fromJson(Map<String, dynamic> json) => HeldOrderItem(
        barangId: (json['barangId'] as num?)?.toInt() ?? 0,
        nama: json['nama']?.toString() ?? '',
        kategori: json['kategori']?.toString() ?? 'Umum',
        harga: (json['harga'] as num?)?.toInt() ?? 0,
        hargaModal: (json['hargaModal'] as num?)?.toInt(),
        stok: (json['stok'] as num?)?.toInt() ?? 0,
        stokMinimal: (json['stokMinimal'] as num?)?.toInt() ?? 5,
        kelolaStok: json['kelolaStok'] != false,
        kuantitas: (json['kuantitas'] as num?)?.toInt() ?? 1,
      );
}

class HeldOrder {
  final String id;
  final String label;
  final DateTime createdAt;
  final List<HeldOrderItem> items;

  const HeldOrder({
    required this.id,
    required this.label,
    required this.createdAt,
    required this.items,
  });

  int get totalItems => items.fold(0, (sum, e) => sum + e.kuantitas);
  int get subtotal => items.fold(0, (sum, e) => sum + e.subtotal);

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'createdAt': createdAt.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory HeldOrder.fromJson(Map<String, dynamic> json) => HeldOrder(
        id: json['id']?.toString() ?? '',
        label: json['label']?.toString() ?? 'Pesanan Ditahan',
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
                DateTime.now(),
        items: (json['items'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(HeldOrderItem.fromJson)
            .toList(),
      );
}

class HeldOrdersNotifier extends StateNotifier<List<HeldOrder>> {
  static const _kPrefsKey = 'held_orders_v1';
  SharedPreferences? _prefs;
  bool _hasMutation = false;

  HeldOrdersNotifier() : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (!mounted || _hasMutation) return;
    final raw = prefs.getString(_kPrefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        state = decoded
            .whereType<Map<String, dynamic>>()
            .map(HeldOrder.fromJson)
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _persist(List<HeldOrder> snapshot) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(
      _kPrefsKey,
      jsonEncode(snapshot.map((e) => e.toJson()).toList()),
    );
  }

  /// Menyimpan keranjang saat ini sebagai pesanan tertahan.
  Future<HeldOrder> holdCart(
    List<CartItem> cart, {
    String? label,
  }) async {
    _hasMutation = true;
    final trimmed = label?.trim() ?? '';
    final order = HeldOrder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      label: trimmed.isEmpty ? 'Antrean #${state.length + 1}' : trimmed,
      createdAt: DateTime.now(),
      items: cart.map(HeldOrderItem.fromCartItem).toList(),
    );
    final next = [order, ...state];
    state = next;
    await _persist(next);
    return order;
  }

  /// Mengambil dan menghapus satu pesanan tertahan dari daftar.
  HeldOrder? takeOrder(String id) {
    final idx = state.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    _hasMutation = true;
    final order = state[idx];
    final next = [...state]..removeAt(idx);
    state = next;
    _persist(next);
    return order;
  }

  /// Menghapus pesanan tertahan tanpa memasukkannya ke keranjang.
  Future<void> removeOrder(String id) async {
    _hasMutation = true;
    final next = state.where((e) => e.id != id).toList();
    state = next;
    await _persist(next);
  }
}

final heldOrdersProvider =
    StateNotifierProvider<HeldOrdersNotifier, List<HeldOrder>>((ref) {
  return HeldOrdersNotifier();
});
