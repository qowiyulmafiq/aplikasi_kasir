import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../data/database/app_database.dart';

class CloudflareSyncResult {
  final bool success;
  final String message;
  final String? serverTime;
  final int pushedBarang;
  final int pushedTransaksi;
  final int pushedDeleted;
  final bool pushedStoreProfile;
  final int pulledKategori;
  final int pulledBarang;
  final int pulledBarangDeleted;
  final int pulledTransaksi;
  final bool pulledStoreProfile;

  const CloudflareSyncResult({
    required this.success,
    required this.message,
    this.serverTime,
    this.pushedBarang = 0,
    this.pushedTransaksi = 0,
    this.pushedDeleted = 0,
    this.pushedStoreProfile = false,
    this.pulledKategori = 0,
    this.pulledBarang = 0,
    this.pulledBarangDeleted = 0,
    this.pulledTransaksi = 0,
    this.pulledStoreProfile = false,
  });
}

class CloudflareSyncService {
  static const Duration _requestTimeout = Duration(seconds: 25);
  static const int _masterChunkSize = 100;
  static const int _transaksiChunkSize = 40;
  static const int _pullPageLimit = 200;
  static const int _maxPullPages = 100;
  static final RegExp _storeIdPattern = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');

  final http.Client? _client;

  const CloudflareSyncService({http.Client? client}) : _client = client;

  static const Set<String> _localHttpHosts = {
    'localhost',
    '127.0.0.1',
    '::1',
    '10.0.2.2',
  };

  /// Normalisasi URL Worker (hapus spasi & slash akhir) dan wajibkan `https://`
  /// (kecuali host loopback lokal saat pengembangan).
  static String? normalizeWorkerUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) {
      return null;
    }
    if (uri.scheme == 'https') return trimmed;
    if (uri.scheme == 'http' &&
        _localHttpHosts.contains(uri.host.toLowerCase())) {
      return trimmed;
    }
    return null;
  }

  /// Normalisasi Store ID (kosong menjadi `'default'`).
  static String? normalizeStoreId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'default';
    if (!_storeIdPattern.hasMatch(trimmed)) return null;
    return trimmed;
  }

  /// Format UTC ISO-8601 presisi milidetik (`YYYY-MM-DDTHH:mm:ss.mmmZ`) agar
  /// konsisten dengan `new Date().toISOString()` di Cloudflare Worker.
  static String formatSyncTimestamp(DateTime dt) {
    final utc = dt.toUtc();
    return DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
      utc.millisecond,
    ).toIso8601String();
  }

  Future<CloudflareSyncResult> testConnection({
    required String workerUrl,
    required String apiToken,
  }) async {
    final baseUrl = normalizeWorkerUrl(workerUrl);
    if (baseUrl == null) {
      return const CloudflareSyncResult(
        success: false,
        message: 'URL Worker tidak valid. Wajib menggunakan awalan https://',
      );
    }
    final token = apiToken.trim();
    if (token.isEmpty) {
      return const CloudflareSyncResult(
        success: false,
        message: 'API Token belum diisi.',
      );
    }

    final ownsClient = _client == null;
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(
            Uri.parse('$baseUrl/health'),
            headers: _headers(token),
          )
          .timeout(_requestTimeout);

      final parsed = _decodeJsonMap(response.body);
      if (response.statusCode == 200 && parsed?['ok'] == true) {
        final dbName = parsed?['database']?.toString() ?? 'kasir-kulo-db';
        final serverTime = parsed?['serverTime']?.toString();
        return CloudflareSyncResult(
          success: true,
          message: 'Terhubung ke Cloudflare D1 ($dbName).',
          serverTime: serverTime,
        );
      }

      return CloudflareSyncResult(
        success: false,
        message: _errorMessageFromResponse(response, parsed),
      );
    } on TimeoutException {
      return const CloudflareSyncResult(
        success: false,
        message: 'Koneksi timeout. Periksa jaringan internet Anda.',
      );
    } on SocketException {
      return const CloudflareSyncResult(
        success: false,
        message: 'Tidak dapat terhubung ke server Cloudflare. Periksa internet Anda.',
      );
    } on http.ClientException catch (e) {
      return CloudflareSyncResult(
        success: false,
        message: 'Gagal menghubungi Worker: ${e.message}',
      );
    } catch (e) {
      return CloudflareSyncResult(
        success: false,
        message: 'Gagal memeriksa koneksi: $e',
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  /// Sinkronisasi 2-arah (Push bertahap dengan ACK per batch -> Delta Pull).
  Future<CloudflareSyncResult> performSync({
    required String workerUrl,
    required String apiToken,
    required String storeId,
    required AppDatabase db,
    String? lastSyncCursor,
  }) async {
    final baseUrl = normalizeWorkerUrl(workerUrl);
    if (baseUrl == null) {
      return const CloudflareSyncResult(
        success: false,
        message: 'URL Worker tidak valid. Wajib menggunakan awalan https://',
      );
    }
    final token = apiToken.trim();
    if (token.isEmpty) {
      return const CloudflareSyncResult(
        success: false,
        message: 'API Token belum diisi.',
      );
    }
    final cleanStoreId = normalizeStoreId(storeId);
    if (cleanStoreId == null) {
      return const CloudflareSyncResult(
        success: false,
        message: 'ID Toko hanya boleh huruf, angka, tanda hubung (-), atau garis bawah (_).',
      );
    }

    final ownsClient = _client == null;
    final client = _client ?? http.Client();

    var pushedBarang = 0;
    var pushedTransaksi = 0;
    var pushedDeleted = 0;
    var pushedStoreProfile = false;

    try {
      // 1. Siapkan data lokal untuk PUSH
      final localStoreProfile = await db.getStoreProfile();
      final allKategori = await db.getAllKategori();
      final allBarang = await db.getAllBarang();
      final barangSyncIdByLocalId = <int, String>{
        for (final b in allBarang)
          if (b.syncId != null && b.syncId!.isNotEmpty) b.id: b.syncId!,
      };

      final unsyncedBarang = allBarang
          .where((b) => !b.isSynced && (b.syncId ?? '').isNotEmpty)
          .toList();
      final pendingDeltas = await db.getPendingStockDeltas();
      final deletedEntries = await db.getDeletedBarangEntries();
      final deletedSyncIds = deletedEntries
          .map((d) => d.syncId?.trim() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final deletedKatEntries = await db.getDeletedKategoriEntries();
      final deletedKatSyncIds = deletedKatEntries
          .map((d) => d.syncId?.trim() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final unsyncedTransaksi = (await db.getUnsyncedTransaksi())
          .where((t) => (t.syncId ?? '').isNotEmpty)
          .toList();

      final kategoriPayload = allKategori
          .where((k) => (k.syncId ?? '').isNotEmpty)
          .map(
            (k) => <String, dynamic>{
              'syncId': k.syncId!,
              'nama': k.nama,
              'updatedAt': formatSyncTimestamp(k.updatedAt ?? DateTime.now()),
            },
          )
          .toList();

      // Barang yang punya pendingStockDelta juga ikut dikirim walau isSynced sempat true.
      final barangToPushBySyncId = <String, BarangData>{
        for (final b in unsyncedBarang) b.syncId!: b,
      };
      for (final b in allBarang) {
        final sid = b.syncId;
        if (sid != null && sid.isNotEmpty && pendingDeltas.containsKey(sid)) {
          barangToPushBySyncId[sid] = b;
        }
      }

      final barangPayload = barangToPushBySyncId.values.map((b) {
        final deltaEntry = pendingDeltas[b.syncId!];
        return <String, dynamic>{
          'syncId': b.syncId!,
          'nama': b.nama,
          'kategori': b.kategori,
          'harga': b.harga,
          'hargaModal': b.hargaModal,
          'stok': b.stok,
          'stokMinimal': b.stokMinimal,
          'kelolaStok': b.kelolaStok,
          'createdAt': formatSyncTimestamp(b.createdAt),
          'updatedAt': formatSyncTimestamp(b.updatedAt),
          if (deltaEntry != null && deltaEntry.delta != 0) ...{
            'stockDelta': deltaEntry.delta,
            'stockDeltaId': deltaEntry.deltaId,
          },
        };
      }).toList();

      // Push profil toko lokal bila ada perubahan belum tersinkron (ukuranKertas tetap per perangkat)
      if (localStoreProfile != null &&
          !localStoreProfile.isSynced &&
          localStoreProfile.namaToko.trim().isNotEmpty) {
        final err = await _pushChunk(
          client: client,
          baseUrl: baseUrl,
          token: token,
          db: db,
          body: {
            'storeId': cleanStoreId,
            'storeProfile': {
              'namaToko': localStoreProfile.namaToko,
              'alamat': localStoreProfile.alamat,
              'telepon': localStoreProfile.telepon,
              'pesanFooter': localStoreProfile.pesanFooter,
              'tampilkanNamaKasir': localStoreProfile.tampilkanNamaKasir,
              'updatedAt': formatSyncTimestamp(localStoreProfile.updatedAt),
            },
          },
          onAck: (ack) {
            if (ack.storeProfileSynced) pushedStoreProfile = true;
          },
        );
        if (err != null) return err;
      }

      // Push kategori per batch
      for (final chunk in _chunkList(kategoriPayload, _masterChunkSize)) {
        final err = await _pushChunk(
          client: client,
          baseUrl: baseUrl,
          token: token,
          db: db,
          body: {'storeId': cleanStoreId, 'kategori': chunk},
        );
        if (err != null) return err;
      }

      // Push soft-delete kategori per batch + bersihkan outbox setelah ACK
      for (final chunk in _chunkList(deletedKatSyncIds, _masterChunkSize)) {
        final err = await _pushChunk(
          client: client,
          baseUrl: baseUrl,
          token: token,
          db: db,
          body: {'storeId': cleanStoreId, 'deletedKategoriSyncIds': chunk},
        );
        if (err != null) return err;
      }

      // Push barang baru/terubah per batch + tandai synced segera setelah ACK
      for (final chunk in _chunkList(barangPayload, _masterChunkSize)) {
        final err = await _pushChunk(
          client: client,
          baseUrl: baseUrl,
          token: token,
          db: db,
          body: {'storeId': cleanStoreId, 'barang': chunk},
          onAck: (ack) {
            pushedBarang += ack.barangCount;
          },
        );
        if (err != null) return err;
      }

      // Push soft-delete barang per batch + hapus outbox setelah ACK
      for (final chunk in _chunkList(deletedSyncIds, _masterChunkSize)) {
        final err = await _pushChunk(
          client: client,
          baseUrl: baseUrl,
          token: token,
          db: db,
          body: {'storeId': cleanStoreId, 'deletedBarangSyncIds': chunk},
          onAck: (ack) {
            pushedDeleted += ack.deletedCount;
          },
        );
        if (err != null) return err;
      }

      // Push transaksi + detailnya per batch
      if (unsyncedTransaksi.isNotEmpty) {
        final detailsByTrxId = await db.getDetailTransaksiByTransaksiIds(
          unsyncedTransaksi.map((t) => t.id).toList(),
        );

        final transaksiPayload = unsyncedTransaksi.map((t) {
          final details = detailsByTrxId[t.id] ?? const [];
          return <String, dynamic>{
            'syncId': t.syncId!,
            'localId': t.id,
            'totalHarga': t.totalHarga,
            'subtotal': t.subtotal,
            'diskon': t.diskon,
            'pajak': t.pajak,
            'persentasePajak': t.persentasePajak,
            'metodePembayaran': t.metodePembayaran,
            'nominalBayar': t.nominalBayar,
            'kembalian': t.kembalian,
            'namaKasir': t.namaKasir,
            'catatan': t.catatan,
            'status': t.status,
            'tanggalTransaksi': formatSyncTimestamp(t.tanggalTransaksi),
            'dibatalkanPada': t.dibatalkanPada != null
                ? formatSyncTimestamp(t.dibatalkanPada!)
                : null,
            'updatedAt':
                formatSyncTimestamp(t.updatedAt ?? t.tanggalTransaksi),
            'details': details
                .map(
                  (d) => <String, dynamic>{
                    'barangSyncId': barangSyncIdByLocalId[d.detail.idBarang],
                    'idBarangLokal': d.detail.idBarang,
                    'namaBarang': d.nama,
                    'kuantitas': d.detail.kuantitas,
                    'hargaSatuan': d.detail.hargaSatuan,
                    'hargaModal': d.detail.hargaModal,
                    'subtotal': d.detail.subtotal,
                  },
                )
                .toList(),
          };
        }).toList();

        for (final chunk in _chunkList(transaksiPayload, _transaksiChunkSize)) {
          final err = await _pushChunk(
            client: client,
            baseUrl: baseUrl,
            token: token,
            db: db,
            body: {'storeId': cleanStoreId, 'transaksi': chunk},
            onAck: (ack) {
              pushedTransaksi += ack.transaksiCount;
            },
          );
          if (err != null) return err;
        }
      }

      // 2. DELTA PULL bertahap (paginasi cursor) dari Cloudflare D1
      final sinceCursor = lastSyncCursor?.trim();
      String? pageCursor;
      String? firstPageServerTime;
      var totalPulledKategori = 0;
      var totalPulledBarang = 0;
      var totalPulledBarangDeleted = 0;
      var totalPulledTransaksi = 0;
      var totalPulledStoreProfile = false;

      for (var page = 0; page < _maxPullPages; page++) {
        final pullParams = <String, String>{
          'storeId': cleanStoreId,
          'limit': '$_pullPageLimit',
        };
        if (sinceCursor != null && sinceCursor.isNotEmpty) {
          pullParams['since'] = sinceCursor;
        }
        if (pageCursor != null && pageCursor.isNotEmpty) {
          pullParams['cursor'] = pageCursor;
        }
        final pullUri = Uri.parse('$baseUrl/sync/pull')
            .replace(queryParameters: pullParams);

        final pullResp = await client
            .get(pullUri, headers: _headers(token))
            .timeout(_requestTimeout);
        final pullJson = _decodeJsonMap(pullResp.body);

        if (pullResp.statusCode != 200 || pullJson?['ok'] != true) {
          return CloudflareSyncResult(
            success: false,
            message: _errorMessageFromResponse(pullResp, pullJson),
            pushedBarang: pushedBarang,
            pushedTransaksi: pushedTransaksi,
            pushedDeleted: pushedDeleted,
          );
        }

        firstPageServerTime ??= pullJson?['serverTime']?.toString();

        final pulledStoreProfile =
            _parsePulledStoreProfile(pullJson?['storeProfile']);
        final pulledKategori = _parsePulledKategori(pullJson?['kategori']);
        final pulledBarang = _parsePulledBarang(pullJson?['barang']);
        final pulledTransaksi = _parsePulledTransaksi(pullJson?['transaksi']);

        final applied = await db.applyCloudflarePull(
          pulledKategori: pulledKategori,
          pulledBarang: pulledBarang,
          pulledTransaksi: pulledTransaksi,
          pulledStoreProfile: pulledStoreProfile,
        );
        totalPulledKategori += applied.kategoriApplied;
        totalPulledBarang += applied.barangApplied;
        totalPulledBarangDeleted += applied.barangDeleted;
        totalPulledTransaksi += applied.transaksiApplied;
        if (applied.storeProfileApplied) totalPulledStoreProfile = true;

        final hasMore = pullJson?['hasMore'] == true;
        final nextCursor = pullJson?['nextCursor']?.toString().trim();
        if (!hasMore || nextCursor == null || nextCursor.isEmpty || nextCursor == pageCursor) {
          break;
        }
        pageCursor = nextCursor;
      }

      final serverTime =
          firstPageServerTime ?? formatSyncTimestamp(DateTime.now());

      final parts = <String>[];
      if (pushedStoreProfile) parts.add('info toko dikirim');
      if (pushedBarang > 0) parts.add('$pushedBarang barang dikirim');
      if (pushedDeleted > 0) parts.add('$pushedDeleted hapus dikirim');
      if (pushedTransaksi > 0) parts.add('$pushedTransaksi transaksi dikirim');
      if (totalPulledStoreProfile) parts.add('info toko diperbarui');
      if (totalPulledBarang > 0) {
        parts.add('$totalPulledBarang barang diperbarui');
      }
      if (totalPulledBarangDeleted > 0) {
        parts.add('$totalPulledBarangDeleted barang dihapus');
      }
      if (totalPulledTransaksi > 0) {
        parts.add('$totalPulledTransaksi transaksi ditarik');
      }

      final summary = parts.isEmpty
          ? 'Data sudah sinkron dengan Cloudflare D1.'
          : 'Sinkronisasi berhasil (${parts.join(', ')}).';

      return CloudflareSyncResult(
        success: true,
        message: summary,
        serverTime: serverTime,
        pushedBarang: pushedBarang,
        pushedTransaksi: pushedTransaksi,
        pushedDeleted: pushedDeleted,
        pushedStoreProfile: pushedStoreProfile,
        pulledKategori: totalPulledKategori,
        pulledBarang: totalPulledBarang,
        pulledBarangDeleted: totalPulledBarangDeleted,
        pulledTransaksi: totalPulledTransaksi,
        pulledStoreProfile: totalPulledStoreProfile,
      );
    } on TimeoutException {
      return CloudflareSyncResult(
        success: false,
        message: 'Sinkronisasi timeout. Data lokal tetap aman, silakan coba lagi.',
        pushedBarang: pushedBarang,
        pushedTransaksi: pushedTransaksi,
        pushedDeleted: pushedDeleted,
      );
    } on SocketException {
      return CloudflareSyncResult(
        success: false,
        message: 'Tidak ada koneksi internet. Data lokal tetap tersimpan aman.',
        pushedBarang: pushedBarang,
        pushedTransaksi: pushedTransaksi,
        pushedDeleted: pushedDeleted,
      );
    } on http.ClientException catch (e) {
      return CloudflareSyncResult(
        success: false,
        message: 'Gangguan jaringan saat sinkronisasi: ${e.message}',
        pushedBarang: pushedBarang,
        pushedTransaksi: pushedTransaksi,
        pushedDeleted: pushedDeleted,
      );
    } catch (e) {
      return CloudflareSyncResult(
        success: false,
        message: 'Terjadi kesalahan saat sinkronisasi: $e',
        pushedBarang: pushedBarang,
        pushedTransaksi: pushedTransaksi,
        pushedDeleted: pushedDeleted,
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<CloudflareSyncResult?> _pushChunk({
    required http.Client client,
    required String baseUrl,
    required String token,
    required AppDatabase db,
    required Map<String, dynamic> body,
    void Function(
            ({
              int barangCount,
              int transaksiCount,
              int deletedCount,
              bool storeProfileSynced,
            }))?
        onAck,
  }) async {
    final response = await client
        .post(
          Uri.parse('$baseUrl/sync/push'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(_requestTimeout);

    final parsed = _decodeJsonMap(response.body);
    if (response.statusCode != 200 || parsed?['ok'] != true) {
      return CloudflareSyncResult(
        success: false,
        message: _errorMessageFromResponse(response, parsed),
      );
    }

    final ack = parsed?['ack'];
    if (ack is Map<String, dynamic>) {
      final ackBarang = _asStringList(ack['barangSyncIds']);
      final ackTrx = _asStringList(ack['transaksiSyncIds']);
      final ackDel = _asStringList(ack['deletedBarangSyncIds']);
      final ackDelKat = _asStringList(ack['deletedKategoriSyncIds']);
      final rawAppliedDeltas = ack['appliedStockDeltas'];
      final ackedDeltas = <String, String>{};
      if (rawAppliedDeltas is Map) {
        for (final entry in rawAppliedDeltas.entries) {
          final k = entry.key?.toString().trim() ?? '';
          final v = entry.value?.toString().trim() ?? '';
          if (k.isNotEmpty && v.isNotEmpty) {
            ackedDeltas[k] = v;
          }
        }
      } else {
        // Fallback kompatibel dengan Worker lama yang belum mengembalikan appliedStockDeltas.
        final pushedBarangList = body['barang'];
        if (pushedBarangList is List) {
          final ackSet = ackBarang.toSet();
          for (final item in pushedBarangList) {
            if (item is Map) {
              final sid = item['syncId']?.toString().trim() ?? '';
              final did = item['stockDeltaId']?.toString().trim() ?? '';
              if (sid.isNotEmpty && did.isNotEmpty && ackSet.contains(sid)) {
                ackedDeltas[sid] = did;
              }
            }
          }
        }
      }

      final ackStoreProfile = ack['storeProfileSynced'] == true;
      await db.markBarangAsSyncedBySyncIds(ackBarang);
      await db.markTransaksiAsSyncedBySyncIds(ackTrx);
      await db.clearDeletedBarangBySyncIds(ackDel);
      await db.clearDeletedKategoriBySyncIds(ackDelKat);
      await db.clearPendingStockDeltas(ackedDeltas);
      if (ackStoreProfile) {
        await db.markStoreProfileAsSynced();
      }

      onAck?.call((
        barangCount: ackBarang.length,
        transaksiCount: ackTrx.length,
        deletedCount: ackDel.length,
        storeProfileSynced: ackStoreProfile,
      ));
    }
    return null;
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
      };

  static Map<String, dynamic>? _decodeJsonMap(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static String _errorMessageFromResponse(
    http.Response response,
    Map<String, dynamic>? parsed,
  ) {
    final serverError = parsed?['error']?.toString().trim();
    if (response.statusCode == 401) {
      return serverError?.isNotEmpty == true
          ? 'Autentikasi gagal: $serverError'
          : 'API Token tidak sesuai atau ditolak oleh server.';
    }
    if (response.statusCode == 404) {
      return 'Endpoint sync tidak ditemukan. Periksa kembali URL Worker Anda.';
    }
    if (serverError != null && serverError.isNotEmpty) {
      return 'Server (${response.statusCode}): $serverError';
    }
    return 'Server mengembalikan status HTTP ${response.statusCode}.';
  }

  static List<String> _asStringList(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static List<List<T>> _chunkList<T>(List<T> items, int chunkSize) {
    if (items.isEmpty) return const [];
    final chunks = <List<T>>[];
    for (var i = 0; i < items.length; i += chunkSize) {
      final end = (i + chunkSize > items.length) ? items.length : i + chunkSize;
      chunks.add(items.sublist(i, end));
    }
    return chunks;
  }

  static DateTime _parseDateTime(dynamic raw, DateTime fallback) {
    if (raw is String && raw.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed != null) return parsed.toUtc();
    }
    return fallback.toUtc();
  }

  static DateTime? _parseNullableDateTime(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw.trim())?.toUtc();
    }
    return null;
  }

  static int? _parseNullableInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static double? _parseNullableDouble(dynamic raw) {
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.trim());
    return null;
  }

  static List<CloudflarePulledKategori> _parsePulledKategori(dynamic raw) {
    if (raw is! List) return const [];
    final now = DateTime.now().toUtc();
    final result = <CloudflarePulledKategori>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) continue;
      final syncId = entry['syncId']?.toString().trim() ?? '';
      final nama = entry['nama']?.toString().trim() ?? '';
      if (syncId.isEmpty || nama.isEmpty) continue;
      result.add(
        CloudflarePulledKategori(
          syncId: syncId,
          nama: nama,
          updatedAt: _parseDateTime(entry['updatedAt'], now),
          deletedAt: _parseNullableDateTime(entry['deletedAt']),
        ),
      );
    }
    return result;
  }

  static List<CloudflarePulledBarang> _parsePulledBarang(dynamic raw) {
    if (raw is! List) return const [];
    final now = DateTime.now().toUtc();
    final result = <CloudflarePulledBarang>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) continue;
      final syncId = entry['syncId']?.toString().trim() ?? '';
      final nama = entry['nama']?.toString().trim() ?? '';
      final kategori = entry['kategori']?.toString().trim() ?? 'Umum';
      final harga = _parseNullableInt(entry['harga']);
      final stok = _parseNullableInt(entry['stok']);
      if (syncId.isEmpty || nama.isEmpty || harga == null || stok == null) {
        continue;
      }
      final kelolaRaw = entry['kelolaStok'];
      final kelolaStok = kelolaRaw is bool
          ? kelolaRaw
          : (kelolaRaw is num ? kelolaRaw != 0 : true);
      result.add(
        CloudflarePulledBarang(
          syncId: syncId,
          nama: nama,
          kategori: kategori.isEmpty ? 'Umum' : kategori,
          harga: harga,
          hargaModal: _parseNullableInt(entry['hargaModal']),
          stok: stok,
          stokMinimal: _parseNullableInt(entry['stokMinimal']) ?? 5,
          kelolaStok: kelolaStok,
          createdAt: _parseDateTime(entry['createdAt'], now),
          updatedAt: _parseDateTime(entry['updatedAt'], now),
          deletedAt: _parseNullableDateTime(entry['deletedAt']),
        ),
      );
    }
    return result;
  }

  static List<CloudflarePulledTransaksi> _parsePulledTransaksi(dynamic raw) {
    if (raw is! List) return const [];
    final now = DateTime.now().toUtc();
    final result = <CloudflarePulledTransaksi>[];
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) continue;
      final syncId = entry['syncId']?.toString().trim() ?? '';
      final totalHarga = _parseNullableInt(entry['totalHarga']);
      if (syncId.isEmpty || totalHarga == null) continue;

      final rawDetails = entry['details'];
      final details = <CloudflarePulledDetailTransaksi>[];
      if (rawDetails is List) {
        for (final d in rawDetails) {
          if (d is! Map<String, dynamic>) continue;
          final namaBarang = d['namaBarang']?.toString().trim() ?? '';
          final qty = _parseNullableInt(d['kuantitas']);
          final hargaSatuan = _parseNullableInt(d['hargaSatuan']);
          final subtotal = _parseNullableInt(d['subtotal']);
          if (namaBarang.isEmpty ||
              qty == null ||
              hargaSatuan == null ||
              subtotal == null) {
            continue;
          }
          details.add(
            CloudflarePulledDetailTransaksi(
              barangSyncId: d['barangSyncId']?.toString().trim(),
              idBarangLokal: _parseNullableInt(d['idBarangLokal']),
              namaBarang: namaBarang,
              kuantitas: qty,
              hargaSatuan: hargaSatuan,
              hargaModal: _parseNullableInt(d['hargaModal']),
              subtotal: subtotal,
            ),
          );
        }
      }

      final tanggal = _parseDateTime(entry['tanggalTransaksi'], now);
      result.add(
        CloudflarePulledTransaksi(
          syncId: syncId,
          localId: _parseNullableInt(entry['localId']),
          totalHarga: totalHarga,
          subtotal: _parseNullableInt(entry['subtotal']),
          diskon: _parseNullableInt(entry['diskon']),
          pajak: _parseNullableInt(entry['pajak']),
          persentasePajak: _parseNullableDouble(entry['persentasePajak']),
          metodePembayaran: entry['metodePembayaran']?.toString(),
          nominalBayar: _parseNullableInt(entry['nominalBayar']),
          kembalian: _parseNullableInt(entry['kembalian']),
          namaKasir: entry['namaKasir']?.toString(),
          catatan: entry['catatan']?.toString(),
          status: entry['status']?.toString() ?? 'selesai',
          tanggalTransaksi: tanggal,
          dibatalkanPada: _parseNullableDateTime(entry['dibatalkanPada']),
          updatedAt: _parseDateTime(entry['updatedAt'], tanggal),
          details: details,
        ),
      );
    }
    return result;
  }

  static CloudflarePulledStoreProfile? _parsePulledStoreProfile(dynamic raw) {
    if (raw is! Map<String, dynamic>) return null;
    final namaToko = raw['namaToko']?.toString().trim() ?? '';
    if (namaToko.isEmpty) return null;
    final now = DateTime.now().toUtc();
    return CloudflarePulledStoreProfile(
      namaToko: namaToko,
      alamat: raw['alamat']?.toString() ?? '',
      telepon: raw['telepon']?.toString() ?? '',
      pesanFooter: raw['pesanFooter']?.toString() ?? '',
      tampilkanNamaKasir: raw['tampilkanNamaKasir'] != false,
      updatedAt: _parseDateTime(raw['updatedAt'], now),
    );
  }
}
