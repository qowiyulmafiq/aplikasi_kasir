export interface SyncEnv extends Env {
  API_TOKEN?: string;
}

interface KategoriInput {
  syncId: string;
  nama: string;
  updatedAt: string;
  deletedAt?: string | null;
}

interface BarangInput {
  syncId: string;
  nama: string;
  kategori: string;
  harga: number;
  hargaModal?: number | null;
  stok: number;
  stokMinimal?: number;
  kelolaStok?: boolean;
  createdAt?: string;
  updatedAt: string;
  deletedAt?: string | null;
  stockDelta?: number;
  stockDeltaId?: string | null;
}

interface DetailTransaksiInput {
  barangSyncId?: string | null;
  idBarangLokal?: number | null;
  namaBarang: string;
  kuantitas: number;
  hargaSatuan: number;
  hargaModal?: number | null;
  subtotal: number;
}

interface TransaksiInput {
  syncId: string;
  localId?: number | null;
  totalHarga: number;
  subtotal?: number | null;
  diskon?: number | null;
  pajak?: number | null;
  persentasePajak?: number | null;
  metodePembayaran?: string | null;
  nominalBayar?: number | null;
  kembalian?: number | null;
  namaKasir?: string | null;
  catatan?: string | null;
  status?: string;
  tanggalTransaksi: string;
  dibatalkanPada?: string | null;
  updatedAt: string;
  details?: DetailTransaksiInput[];
}

interface StoreProfileInput {
  namaToko: string;
  alamat?: string | null;
  telepon?: string | null;
  pesanFooter?: string | null;
  tampilkanNamaKasir?: boolean;
  updatedAt: string;
}

interface PushPayload {
  storeId?: string;
  storeProfile?: StoreProfileInput | null;
  kategori?: KategoriInput[];
  deletedKategoriSyncIds?: string[];
  barang?: BarangInput[];
  deletedBarangSyncIds?: string[];
  transaksi?: TransaksiInput[];
}

const MAX_BATCH_ITEMS = 500;
const MAX_BODY_BYTES = 1024 * 1024; // 1 MiB
const MAX_STATEMENTS = 1000;
const DEFAULT_PULL_LIMIT = 200;
const MAX_PULL_LIMIT = 500;
const STORE_ID_PATTERN = /^[a-zA-Z0-9_-]{1,64}$/;

export default {
  async fetch(request: Request, env: SyncEnv): Promise<Response> {
    const authError = await verifyBearerAuth(request, env);
    if (authError) return authError;

    const url = new URL(request.url);
    try {
      if (request.method === 'GET' && url.pathname === '/health') {
        return await handleHealth(env);
      }
      if (request.method === 'POST' && url.pathname === '/sync/push') {
        return await handlePush(request, env);
      }
      if (request.method === 'GET' && url.pathname === '/sync/pull') {
        return await handlePull(url, env);
      }
      return jsonResponse({ ok: false, error: 'Endpoint tidak ditemukan.' }, 404);
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      console.error(
        JSON.stringify({
          level: 'error',
          path: url.pathname,
          method: request.method,
          error: message,
        }),
      );
      return jsonResponse(
        { ok: false, error: 'Terjadi kesalahan internal pada server sync.' },
        500,
      );
    }
  },
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}

async function verifyBearerAuth(
  request: Request,
  env: SyncEnv,
): Promise<Response | null> {
  const expected = env.API_TOKEN?.trim();
  if (!expected) {
    return jsonResponse(
      { ok: false, error: 'API_TOKEN belum dikonfigurasi pada Worker secret.' },
      500,
    );
  }

  const header = request.headers.get('Authorization') ?? '';
  if (!header.startsWith('Bearer ')) {
    return jsonResponse({ ok: false, error: 'Header Authorization tidak valid.' }, 401);
  }

  const provided = header.slice('Bearer '.length).trim();
  if (!provided) {
    return jsonResponse({ ok: false, error: 'Token kosong.' }, 401);
  }

  const enc = new TextEncoder();
  const [aHash, bHash] = await Promise.all([
    crypto.subtle.digest('SHA-256', enc.encode(provided)),
    crypto.subtle.digest('SHA-256', enc.encode(expected)),
  ]);
  const equal = crypto.subtle.timingSafeEqual(aHash, bHash);
  if (!equal) {
    return jsonResponse({ ok: false, error: 'Token tidak sesuai.' }, 401);
  }
  return null;
}

function parseStoreId(raw: unknown): string | null {
  if (raw === undefined || raw === null || raw === '') return 'default';
  if (typeof raw !== 'string' || !STORE_ID_PATTERN.test(raw)) return null;
  return raw;
}

function isNonEmptyString(v: unknown, maxLen = 255): v is string {
  return typeof v === 'string' && v.trim().length > 0 && v.length <= maxLen;
}

function isFiniteInt(v: unknown): v is number {
  return typeof v === 'number' && Number.isInteger(v) && Number.isFinite(v);
}

async function handleHealth(env: SyncEnv): Promise<Response> {
  await env.kasir_kulo_db.prepare('SELECT 1 AS ok').first();
  return jsonResponse({
    ok: true,
    database: 'kasir-kulo-db',
    serverTime: new Date().toISOString(),
  });
}

async function handlePush(request: Request, env: SyncEnv): Promise<Response> {
  const declaredLen = Number(request.headers.get('Content-Length') ?? '0');
  if (Number.isFinite(declaredLen) && declaredLen > MAX_BODY_BYTES) {
    return jsonResponse(
      { ok: false, error: 'Ukuran payload melebihi batas maksimal 1 MB.' },
      413,
    );
  }

  let payload: PushPayload;
  try {
    const rawBody = await request.text();
    if (new TextEncoder().encode(rawBody).byteLength > MAX_BODY_BYTES) {
      return jsonResponse(
        { ok: false, error: 'Ukuran payload melebihi batas maksimal 1 MB.' },
        413,
      );
    }
    payload = JSON.parse(rawBody) as PushPayload;
  } catch {
    return jsonResponse({ ok: false, error: 'Body JSON tidak valid.' }, 400);
  }

  const storeId = parseStoreId(payload.storeId);
  if (!storeId) {
    return jsonResponse({ ok: false, error: 'Format storeId tidak valid.' }, 400);
  }

  const kategoriList = Array.isArray(payload.kategori) ? payload.kategori : [];
  const deletedKategoriIds = Array.isArray(payload.deletedKategoriSyncIds)
    ? payload.deletedKategoriSyncIds
    : [];
  const barangList = Array.isArray(payload.barang) ? payload.barang : [];
  const deletedBarangIds = Array.isArray(payload.deletedBarangSyncIds)
    ? payload.deletedBarangSyncIds
    : [];
  const transaksiList = Array.isArray(payload.transaksi) ? payload.transaksi : [];

  const totalItems =
    kategoriList.length +
    deletedKategoriIds.length +
    barangList.length +
    deletedBarangIds.length +
    transaksiList.length;
  if (totalItems > MAX_BATCH_ITEMS) {
    return jsonResponse(
      { ok: false, error: `Maksimal ${MAX_BATCH_ITEMS} item per batch sync.` },
      400,
    );
  }

  const serverTime = new Date().toISOString();
  const db = env.kasir_kulo_db;
  const statements: D1PreparedStatement[] = [];

  const ackKategori: string[] = [];
  const ackDeletedKategori: string[] = [];
  const ackBarang: string[] = [];
  const ackDeletedBarang: string[] = [];
  const ackTransaksi: string[] = [];
  const appliedStockDeltas: Record<string, string> = {};
  let storeProfileSynced = false;

  if (payload.storeProfile && typeof payload.storeProfile === 'object') {
    const sp = payload.storeProfile;
    if (!isNonEmptyString(sp.namaToko, 200)) {
      return jsonResponse({ ok: false, error: 'Nama toko tidak valid.' }, 400);
    }
    const alamat = typeof sp.alamat === 'string' ? sp.alamat.slice(0, 500) : '';
    const telepon = typeof sp.telepon === 'string' ? sp.telepon.slice(0, 100) : '';
    const pesanFooter =
      typeof sp.pesanFooter === 'string' ? sp.pesanFooter.slice(0, 500) : '';
    const tampilkanNamaKasir = sp.tampilkanNamaKasir === false ? 0 : 1;
    const updatedAt = isNonEmptyString(sp.updatedAt, 64) ? sp.updatedAt : serverTime;
    statements.push(
      db
        .prepare(
          `INSERT INTO store_profile (
             store_id, nama_toko, alamat, telepon, pesan_footer,
             tampilkan_nama_kasir, updated_at, synced_at
           )
           VALUES (?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT(store_id) DO UPDATE SET
             nama_toko = excluded.nama_toko,
             alamat = excluded.alamat,
             telepon = excluded.telepon,
             pesan_footer = excluded.pesan_footer,
             tampilkan_nama_kasir = excluded.tampilkan_nama_kasir,
             updated_at = excluded.updated_at,
             synced_at = excluded.synced_at
           WHERE excluded.updated_at >= store_profile.updated_at`,
        )
        .bind(
          storeId,
          sp.namaToko.trim(),
          alamat,
          telepon,
          pesanFooter,
          tampilkanNamaKasir,
          updatedAt,
          serverTime,
        ),
    );
    storeProfileSynced = true;
  }

  for (const k of kategoriList) {
    if (!isNonEmptyString(k?.syncId, 64) || !isNonEmptyString(k?.nama, 100)) {
      return jsonResponse({ ok: false, error: 'Data kategori tidak valid.' }, 400);
    }
    const updatedAt = isNonEmptyString(k.updatedAt, 64) ? k.updatedAt : serverTime;
    statements.push(
      db
        .prepare(
          `INSERT INTO kategori (sync_id, store_id, nama, updated_at, synced_at, deleted_at)
           VALUES (?, ?, ?, ?, ?, ?)
           ON CONFLICT(sync_id) DO UPDATE SET
             nama = excluded.nama,
             updated_at = excluded.updated_at,
             synced_at = excluded.synced_at,
             deleted_at = excluded.deleted_at
           WHERE kategori.store_id = excluded.store_id
             AND excluded.updated_at >= kategori.updated_at`,
        )
        .bind(
          k.syncId.trim(),
          storeId,
          k.nama.trim(),
          updatedAt,
          serverTime,
          k.deletedAt ?? null,
        ),
    );
    ackKategori.push(k.syncId.trim());
  }

  for (const rawId of deletedKategoriIds) {
    if (!isNonEmptyString(rawId, 64)) {
      return jsonResponse(
        { ok: false, error: 'deletedKategoriSyncIds tidak valid.' },
        400,
      );
    }
    const syncId = rawId.trim();
    statements.push(
      db
        .prepare(
          `UPDATE kategori
           SET deleted_at = COALESCE(deleted_at, ?), updated_at = ?, synced_at = ?
           WHERE sync_id = ? AND store_id = ? AND LOWER(TRIM(nama)) != 'umum'`,
        )
        .bind(serverTime, serverTime, serverTime, syncId, storeId),
    );
    ackDeletedKategori.push(syncId);
  }

  for (const b of barangList) {
    if (
      !isNonEmptyString(b?.syncId, 64) ||
      !isNonEmptyString(b?.nama, 255) ||
      !isNonEmptyString(b?.kategori, 100) ||
      !isFiniteInt(b?.harga) ||
      b.harga < 0 ||
      !isFiniteInt(b?.stok)
    ) {
      return jsonResponse({ ok: false, error: 'Data barang tidak valid.' }, 400);
    }
    const syncId = b.syncId.trim();
    const createdAt = isNonEmptyString(b.createdAt, 64) ? b.createdAt : serverTime;
    const updatedAt = isNonEmptyString(b.updatedAt, 64) ? b.updatedAt : serverTime;
    const stokMinimal = isFiniteInt(b.stokMinimal) ? b.stokMinimal : 5;
    const kelolaStok = b.kelolaStok === false ? 0 : 1;
    const hargaModal = isFiniteInt(b.hargaModal) && b.hargaModal >= 0 ? b.hargaModal : null;
    const hasStockDelta =
      isFiniteInt(b.stockDelta) &&
      b.stockDelta !== 0 &&
      isNonEmptyString(b.stockDeltaId, 64);

    if (hasStockDelta) {
      const deltaId = b.stockDeltaId!.trim();
      const deltaVal = b.stockDelta!;
      // Terapkan delta stok secara idempoten (aman terhadap retry & penjualan offline bersamaan).
      statements.push(
        db
          .prepare(
            `INSERT INTO barang (
               sync_id, store_id, nama, kategori, harga, harga_modal, stok, stok_minimal,
               kelola_stok, created_at, updated_at, synced_at, deleted_at
             )
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON CONFLICT(sync_id) DO UPDATE SET
               nama = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.nama ELSE barang.nama END,
               kategori = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.kategori ELSE barang.kategori END,
               harga = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.harga ELSE barang.harga END,
               harga_modal = CASE WHEN excluded.updated_at >= barang.updated_at THEN COALESCE(excluded.harga_modal, barang.harga_modal) ELSE barang.harga_modal END,
               stok_minimal = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.stok_minimal ELSE barang.stok_minimal END,
               kelola_stok = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.kelola_stok ELSE barang.kelola_stok END,
               deleted_at = CASE WHEN excluded.updated_at >= barang.updated_at THEN excluded.deleted_at ELSE barang.deleted_at END,
               stok = CASE
                 WHEN EXISTS (SELECT 1 FROM applied_stock_deltas WHERE delta_id = ?) THEN barang.stok
                 ELSE barang.stok + ?
               END,
               updated_at = MAX(barang.updated_at, excluded.updated_at),
               synced_at = excluded.synced_at
             WHERE barang.store_id = excluded.store_id`,
          )
          .bind(
            syncId,
            storeId,
            b.nama.trim(),
            b.kategori.trim(),
            b.harga,
            hargaModal,
            b.stok,
            stokMinimal,
            kelolaStok,
            createdAt,
            updatedAt,
            serverTime,
            b.deletedAt ?? null,
            deltaId,
            deltaVal,
          ),
      );
      statements.push(
        db
          .prepare(
            `INSERT OR IGNORE INTO applied_stock_deltas (delta_id, store_id, barang_sync_id, applied_at)
             VALUES (?, ?, ?, ?)`,
          )
          .bind(deltaId, storeId, syncId, serverTime),
      );
      appliedStockDeltas[syncId] = deltaId;
    } else {
      statements.push(
        db
          .prepare(
            `INSERT INTO barang (
               sync_id, store_id, nama, kategori, harga, harga_modal, stok, stok_minimal,
               kelola_stok, created_at, updated_at, synced_at, deleted_at
             )
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
             ON CONFLICT(sync_id) DO UPDATE SET
               nama = excluded.nama,
               kategori = excluded.kategori,
               harga = excluded.harga,
               harga_modal = COALESCE(excluded.harga_modal, barang.harga_modal),
               stok = excluded.stok,
               stok_minimal = excluded.stok_minimal,
               kelola_stok = excluded.kelola_stok,
               updated_at = excluded.updated_at,
               synced_at = excluded.synced_at,
               deleted_at = excluded.deleted_at
             WHERE barang.store_id = excluded.store_id
               AND excluded.updated_at >= barang.updated_at`,
          )
          .bind(
            syncId,
            storeId,
            b.nama.trim(),
            b.kategori.trim(),
            b.harga,
            hargaModal,
            b.stok,
            stokMinimal,
            kelolaStok,
            createdAt,
            updatedAt,
            serverTime,
            b.deletedAt ?? null,
          ),
      );
    }
    ackBarang.push(syncId);
  }

  for (const rawId of deletedBarangIds) {
    if (!isNonEmptyString(rawId, 64)) {
      return jsonResponse(
        { ok: false, error: 'deletedBarangSyncIds tidak valid.' },
        400,
      );
    }
    const syncId = rawId.trim();
    statements.push(
      db
        .prepare(
          `UPDATE barang
           SET deleted_at = COALESCE(deleted_at, ?), updated_at = ?, synced_at = ?
           WHERE sync_id = ? AND store_id = ?`,
        )
        .bind(serverTime, serverTime, serverTime, syncId, storeId),
    );
    ackDeletedBarang.push(syncId);
  }

  for (const t of transaksiList) {
    if (
      !isNonEmptyString(t?.syncId, 64) ||
      !isFiniteInt(t?.totalHarga) ||
      t.totalHarga < 0 ||
      !isNonEmptyString(t?.tanggalTransaksi, 64)
    ) {
      return jsonResponse({ ok: false, error: 'Data transaksi tidak valid.' }, 400);
    }
    const status = t.status === 'dibatalkan' ? 'dibatalkan' : 'selesai';
    const updatedAt = isNonEmptyString(t.updatedAt, 64) ? t.updatedAt : serverTime;
    const syncId = t.syncId.trim();

    statements.push(
      db
        .prepare(
          `INSERT INTO transaksi (
             sync_id, store_id, local_id, total_harga, subtotal, diskon, pajak,
             persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
             nama_kasir, catatan, status, tanggal_transaksi, dibatalkan_pada, updated_at, synced_at
           )
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT(sync_id) DO UPDATE SET
             status = CASE
               WHEN transaksi.status = 'dibatalkan' THEN 'dibatalkan'
               ELSE excluded.status
             END,
             dibatalkan_pada = COALESCE(transaksi.dibatalkan_pada, excluded.dibatalkan_pada),
             updated_at = MAX(transaksi.updated_at, excluded.updated_at),
             synced_at = excluded.synced_at
           WHERE transaksi.store_id = excluded.store_id`,
        )
        .bind(
          syncId,
          storeId,
          isFiniteInt(t.localId) ? t.localId : null,
          t.totalHarga,
          isFiniteInt(t.subtotal) ? t.subtotal : null,
          isFiniteInt(t.diskon) ? t.diskon : null,
          isFiniteInt(t.pajak) ? t.pajak : null,
          typeof t.persentasePajak === 'number' && Number.isFinite(t.persentasePajak)
            ? t.persentasePajak
            : null,
          typeof t.metodePembayaran === 'string' ? t.metodePembayaran.trim() : null,
          isFiniteInt(t.nominalBayar) ? t.nominalBayar : null,
          isFiniteInt(t.kembalian) ? t.kembalian : null,
          typeof t.namaKasir === 'string' ? t.namaKasir.trim() : null,
          typeof t.catatan === 'string' && t.catatan.trim().length > 0 ? t.catatan.trim() : null,
          status,
          t.tanggalTransaksi.trim(),
          typeof t.dibatalkanPada === 'string' ? t.dibatalkanPada.trim() : null,
          updatedAt,
          serverTime,
        ),
    );

    if (Array.isArray(t.details) && t.details.length > 0) {
      if (statements.length + 1 + t.details.length > MAX_STATEMENTS) {
        return jsonResponse(
          {
            ok: false,
            error: `Jumlah operasi melebihi batas ${MAX_STATEMENTS} per batch sync.`,
          },
          400,
        );
      }
      statements.push(
        db
          .prepare(
            `DELETE FROM detail_transaksi
             WHERE transaksi_sync_id = ?
               AND EXISTS (
                 SELECT 1 FROM transaksi
                 WHERE sync_id = ? AND store_id = ?
               )`,
          )
          .bind(syncId, syncId, storeId),
      );
      for (const d of t.details) {
        if (
          !isNonEmptyString(d?.namaBarang, 255) ||
          !isFiniteInt(d?.kuantitas) ||
          d.kuantitas <= 0 ||
          !isFiniteInt(d?.hargaSatuan) ||
          d.hargaSatuan < 0 ||
          !isFiniteInt(d?.subtotal) ||
          d.subtotal < 0
        ) {
          return jsonResponse(
            { ok: false, error: 'Detail transaksi tidak valid.' },
            400,
          );
        }
        statements.push(
          db
            .prepare(
              `INSERT INTO detail_transaksi (
                 transaksi_sync_id, barang_sync_id, id_barang_lokal,
                 nama_barang, kuantitas, harga_satuan, harga_modal, subtotal
               )
               SELECT ?, ?, ?, ?, ?, ?, ?, ?
               WHERE EXISTS (
                 SELECT 1 FROM transaksi
                 WHERE sync_id = ? AND store_id = ?
               )`,
            )
            .bind(
              syncId,
              isNonEmptyString(d.barangSyncId, 64) ? d.barangSyncId.trim() : null,
              isFiniteInt(d.idBarangLokal) ? d.idBarangLokal : null,
              d.namaBarang.trim(),
              d.kuantitas,
              d.hargaSatuan,
              isFiniteInt(d.hargaModal) && d.hargaModal >= 0 ? d.hargaModal : null,
              d.subtotal,
              syncId,
              storeId,
            ),
        );
      }
    }
    ackTransaksi.push(syncId);
  }

  if (statements.length > MAX_STATEMENTS) {
    return jsonResponse(
      {
        ok: false,
        error: `Jumlah operasi melebihi batas ${MAX_STATEMENTS} per batch sync.`,
      },
      400,
    );
  }

  if (statements.length > 0) {
    await db.batch(statements);
  }

  return jsonResponse({
    ok: true,
    serverTime,
    ack: {
      storeProfileSynced,
      kategoriSyncIds: ackKategori,
      deletedKategoriSyncIds: ackDeletedKategori,
      barangSyncIds: ackBarang,
      deletedBarangSyncIds: ackDeletedBarang,
      transaksiSyncIds: ackTransaksi,
      appliedStockDeltas,
    },
  });
}

function parsePullLimit(raw: string | null): number {
  if (!raw) return DEFAULT_PULL_LIMIT;
  const parsed = Number.parseInt(raw, 10);
  if (!Number.isFinite(parsed) || parsed <= 0) return DEFAULT_PULL_LIMIT;
  return Math.min(parsed, MAX_PULL_LIMIT);
}

function parsePullCursor(raw: string | null): { syncedAt: string; syncId: string } | null {
  if (!raw) return null;
  const idx = raw.indexOf('|');
  if (idx <= 0 || idx >= raw.length - 1) return null;
  const syncedAt = raw.slice(0, idx).trim();
  const syncId = raw.slice(idx + 1).trim();
  if (!syncedAt || !syncId) return null;
  return { syncedAt, syncId };
}

async function handlePull(url: URL, env: SyncEnv): Promise<Response> {
  const storeId = parseStoreId(url.searchParams.get('storeId'));
  if (!storeId) {
    return jsonResponse({ ok: false, error: 'Format storeId tidak valid.' }, 400);
  }

  const sinceRaw = url.searchParams.get('since')?.trim() ?? '';
  const hasSince = sinceRaw.length > 0;
  const limit = parsePullLimit(url.searchParams.get('limit'));
  const cursor = parsePullCursor(url.searchParams.get('cursor'));
  const db = env.kasir_kulo_db;
  const serverTime = new Date().toISOString();

  // Master data (profil toko, kategori & barang) hanya dikirim di halaman pertama (cursor == null).
  let storeProfileRow: Record<string, unknown> | null = null;
  let kategoriRows: Record<string, unknown>[] = [];
  let barangRows: Record<string, unknown>[] = [];

  if (!cursor) {
    const storeRes = hasSince
      ? await db
          .prepare(
            `SELECT nama_toko, alamat, telepon, pesan_footer,
                    tampilkan_nama_kasir, updated_at
             FROM store_profile
             WHERE store_id = ? AND COALESCE(NULLIF(synced_at, ''), updated_at) >= ?
             LIMIT 1`,
          )
          .bind(storeId, sinceRaw)
          .first()
      : await db
          .prepare(
            `SELECT nama_toko, alamat, telepon, pesan_footer,
                    tampilkan_nama_kasir, updated_at
             FROM store_profile
             WHERE store_id = ?
             LIMIT 1`,
          )
          .bind(storeId)
          .first();
    storeProfileRow = (storeRes as Record<string, unknown> | null) ?? null;
    const kategoriResult = hasSince
      ? await db
          .prepare(
            `SELECT sync_id, nama, updated_at, deleted_at
             FROM kategori
             WHERE store_id = ? AND COALESCE(NULLIF(synced_at, ''), updated_at) >= ?
             ORDER BY COALESCE(NULLIF(synced_at, ''), updated_at) ASC`,
          )
          .bind(storeId, sinceRaw)
          .all()
      : await db
          .prepare(
            `SELECT sync_id, nama, updated_at, deleted_at
             FROM kategori
             WHERE store_id = ?
             ORDER BY COALESCE(NULLIF(synced_at, ''), updated_at) ASC`,
          )
          .bind(storeId)
          .all();
    kategoriRows = (kategoriResult.results ?? []) as Record<string, unknown>[];

    const barangResult = hasSince
      ? await db
          .prepare(
            `SELECT sync_id, nama, kategori, harga, harga_modal, stok, stok_minimal,
                    kelola_stok, created_at, updated_at, deleted_at
             FROM barang
             WHERE store_id = ? AND COALESCE(NULLIF(synced_at, ''), updated_at) >= ?
             ORDER BY COALESCE(NULLIF(synced_at, ''), updated_at) ASC`,
          )
          .bind(storeId, sinceRaw)
          .all()
      : await db
          .prepare(
            `SELECT sync_id, nama, kategori, harga, harga_modal, stok, stok_minimal,
                    kelola_stok, created_at, updated_at, deleted_at
             FROM barang
             WHERE store_id = ?
             ORDER BY COALESCE(NULLIF(synced_at, ''), updated_at) ASC`,
          )
          .bind(storeId)
          .all();
    barangRows = (barangResult.results ?? []) as Record<string, unknown>[];
  }

  // Transaksi dipaginasi menggunakan keyset cursor (effective_synced_at, sync_id).
  const fetchLimit = limit + 1;
  const trxQuery = cursor
    ? hasSince
      ? db
          .prepare(
            `SELECT sync_id, local_id, total_harga, subtotal, diskon, pajak,
                    persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                    nama_kasir, catatan, status, tanggal_transaksi, dibatalkan_pada, updated_at,
                    COALESCE(NULLIF(synced_at, ''), updated_at) AS eff_synced_at
             FROM transaksi
             WHERE store_id = ?
               AND COALESCE(NULLIF(synced_at, ''), updated_at) >= ?
               AND (
                 COALESCE(NULLIF(synced_at, ''), updated_at) > ?
                 OR (COALESCE(NULLIF(synced_at, ''), updated_at) = ? AND sync_id > ?)
               )
             ORDER BY eff_synced_at ASC, sync_id ASC
             LIMIT ?`,
          )
          .bind(storeId, sinceRaw, cursor.syncedAt, cursor.syncedAt, cursor.syncId, fetchLimit)
      : db
          .prepare(
            `SELECT sync_id, local_id, total_harga, subtotal, diskon, pajak,
                    persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                    nama_kasir, catatan, status, tanggal_transaksi, dibatalkan_pada, updated_at,
                    COALESCE(NULLIF(synced_at, ''), updated_at) AS eff_synced_at
             FROM transaksi
             WHERE store_id = ?
               AND (
                 COALESCE(NULLIF(synced_at, ''), updated_at) > ?
                 OR (COALESCE(NULLIF(synced_at, ''), updated_at) = ? AND sync_id > ?)
               )
             ORDER BY eff_synced_at ASC, sync_id ASC
             LIMIT ?`,
          )
          .bind(storeId, cursor.syncedAt, cursor.syncedAt, cursor.syncId, fetchLimit)
    : hasSince
      ? db
          .prepare(
            `SELECT sync_id, local_id, total_harga, subtotal, diskon, pajak,
                    persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                    nama_kasir, catatan, status, tanggal_transaksi, dibatalkan_pada, updated_at,
                    COALESCE(NULLIF(synced_at, ''), updated_at) AS eff_synced_at
             FROM transaksi
             WHERE store_id = ? AND COALESCE(NULLIF(synced_at, ''), updated_at) >= ?
             ORDER BY eff_synced_at ASC, sync_id ASC
             LIMIT ?`,
          )
          .bind(storeId, sinceRaw, fetchLimit)
      : db
          .prepare(
            `SELECT sync_id, local_id, total_harga, subtotal, diskon, pajak,
                    persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                    nama_kasir, catatan, status, tanggal_transaksi, dibatalkan_pada, updated_at,
                    COALESCE(NULLIF(synced_at, ''), updated_at) AS eff_synced_at
             FROM transaksi
             WHERE store_id = ?
             ORDER BY eff_synced_at ASC, sync_id ASC
             LIMIT ?`,
          )
          .bind(storeId, fetchLimit);

  const transaksiResult = await trxQuery.all();
  const rawTransaksiRows = (transaksiResult.results ?? []) as Record<string, unknown>[];
  const hasMore = rawTransaksiRows.length > limit;
  const transaksiRows = hasMore ? rawTransaksiRows.slice(0, limit) : rawTransaksiRows;
  const lastRow = transaksiRows.length > 0 ? transaksiRows[transaksiRows.length - 1] : null;
  const nextCursor =
    hasMore && lastRow
      ? `${String(lastRow.eff_synced_at ?? '')}|${String(lastRow.sync_id ?? '')}`
      : null;

  const detailsByTrx = new Map<string, Record<string, unknown>[]>();

  // Chunk query detail per 80 ID agar selalu di bawah batas bind parameter D1.
  const trxIds = transaksiRows
    .map((r) => String(r.sync_id ?? ''))
    .filter((id) => id.length > 0);
  const chunkSize = 80;
  for (let i = 0; i < trxIds.length; i += chunkSize) {
    const chunk = trxIds.slice(i, i + chunkSize);
    const placeholders = chunk.map(() => '?').join(', ');
    const detailRes = await db
      .prepare(
        `SELECT transaksi_sync_id, barang_sync_id, id_barang_lokal,
                nama_barang, kuantitas, harga_satuan, harga_modal, subtotal
         FROM detail_transaksi
         WHERE transaksi_sync_id IN (${placeholders})
         ORDER BY id ASC`,
      )
      .bind(...chunk)
      .all();

    for (const row of detailRes.results ?? []) {
      const parentId = String(row.transaksi_sync_id ?? '');
      const list = detailsByTrx.get(parentId) ?? [];
      list.push({
        barangSyncId: row.barang_sync_id ?? null,
        idBarangLokal: row.id_barang_lokal ?? null,
        namaBarang: row.nama_barang,
        kuantitas: row.kuantitas,
        hargaSatuan: row.harga_satuan,
        hargaModal: row.harga_modal ?? null,
        subtotal: row.subtotal,
      });
      detailsByTrx.set(parentId, list);
    }
  }

  return jsonResponse({
    ok: true,
    serverTime,
    hasMore,
    nextCursor,
    storeProfile: storeProfileRow
      ? {
          namaToko: storeProfileRow.nama_toko,
          alamat: storeProfileRow.alamat ?? '',
          telepon: storeProfileRow.telepon ?? '',
          pesanFooter: storeProfileRow.pesan_footer ?? '',
          tampilkanNamaKasir: Number(storeProfileRow.tampilkan_nama_kasir) !== 0,
          updatedAt: storeProfileRow.updated_at,
        }
      : null,
    kategori: kategoriRows.map((r) => ({
      syncId: r.sync_id,
      nama: r.nama,
      updatedAt: r.updated_at,
      deletedAt: r.deleted_at ?? null,
    })),
    barang: barangRows.map((r) => ({
      syncId: r.sync_id,
      nama: r.nama,
      kategori: r.kategori,
      harga: r.harga,
      hargaModal: r.harga_modal ?? null,
      stok: r.stok,
      stokMinimal: r.stok_minimal,
      kelolaStok: Number(r.kelola_stok) !== 0,
      createdAt: r.created_at,
      updatedAt: r.updated_at,
      deletedAt: r.deleted_at ?? null,
    })),
    transaksi: transaksiRows.map((r) => ({
      syncId: r.sync_id,
      localId: r.local_id ?? null,
      totalHarga: r.total_harga,
      subtotal: r.subtotal ?? null,
      diskon: r.diskon ?? null,
      pajak: r.pajak ?? null,
      persentasePajak: r.persentase_pajak ?? null,
      metodePembayaran: r.metode_pembayaran ?? null,
      nominalBayar: r.nominal_bayar ?? null,
      kembalian: r.kembalian ?? null,
      namaKasir: r.nama_kasir ?? null,
      catatan: r.catatan ?? null,
      status: r.status,
      tanggalTransaksi: r.tanggal_transaksi,
      dibatalkanPada: r.dibatalkan_pada ?? null,
      updatedAt: r.updated_at,
      details: detailsByTrx.get(String(r.sync_id ?? '')) ?? [],
    })),
  });
}
