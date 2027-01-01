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
  stok: number;
  stokMinimal?: number;
  kelolaStok?: boolean;
  createdAt?: string;
  updatedAt: string;
  deletedAt?: string | null;
}

interface DetailTransaksiInput {
  barangSyncId?: string | null;
  idBarangLokal?: number | null;
  namaBarang: string;
  kuantitas: number;
  hargaSatuan: number;
  subtotal: number;
}

interface TransaksiInput {
  syncId: string;
  localId?: number | null;
  totalHarga: number;
  subtotal?: number | null;
  pajak?: number | null;
  persentasePajak?: number | null;
  metodePembayaran?: string | null;
  nominalBayar?: number | null;
  kembalian?: number | null;
  namaKasir?: string | null;
  status?: string;
  tanggalTransaksi: string;
  dibatalkanPada?: string | null;
  updatedAt: string;
  details?: DetailTransaksiInput[];
}

interface PushPayload {
  storeId?: string;
  kategori?: KategoriInput[];
  barang?: BarangInput[];
  deletedBarangSyncIds?: string[];
  transaksi?: TransaksiInput[];
}

const MAX_BATCH_ITEMS = 500;
const MAX_BODY_BYTES = 1024 * 1024; // 1 MiB
const MAX_STATEMENTS = 1000;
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
  const barangList = Array.isArray(payload.barang) ? payload.barang : [];
  const deletedBarangIds = Array.isArray(payload.deletedBarangSyncIds)
    ? payload.deletedBarangSyncIds
    : [];
  const transaksiList = Array.isArray(payload.transaksi) ? payload.transaksi : [];

  const totalItems =
    kategoriList.length +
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
  const ackBarang: string[] = [];
  const ackDeletedBarang: string[] = [];
  const ackTransaksi: string[] = [];

  for (const k of kategoriList) {
    if (!isNonEmptyString(k?.syncId, 64) || !isNonEmptyString(k?.nama, 100)) {
      return jsonResponse({ ok: false, error: 'Data kategori tidak valid.' }, 400);
    }
    const updatedAt = isNonEmptyString(k.updatedAt, 64) ? k.updatedAt : serverTime;
    statements.push(
      db
        .prepare(
          `INSERT INTO kategori (sync_id, store_id, nama, updated_at, deleted_at)
           VALUES (?, ?, ?, ?, ?)
           ON CONFLICT(sync_id) DO UPDATE SET
             nama = excluded.nama,
             updated_at = excluded.updated_at,
             deleted_at = excluded.deleted_at
           WHERE kategori.store_id = excluded.store_id
             AND excluded.updated_at >= kategori.updated_at`,
        )
        .bind(k.syncId.trim(), storeId, k.nama.trim(), updatedAt, k.deletedAt ?? null),
    );
    ackKategori.push(k.syncId.trim());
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
    const createdAt = isNonEmptyString(b.createdAt, 64) ? b.createdAt : serverTime;
    const updatedAt = isNonEmptyString(b.updatedAt, 64) ? b.updatedAt : serverTime;
    const stokMinimal = isFiniteInt(b.stokMinimal) ? b.stokMinimal : 5;
    const kelolaStok = b.kelolaStok === false ? 0 : 1;

    statements.push(
      db
        .prepare(
          `INSERT INTO barang (
             sync_id, store_id, nama, kategori, harga, stok, stok_minimal,
             kelola_stok, created_at, updated_at, deleted_at
           )
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT(sync_id) DO UPDATE SET
             nama = excluded.nama,
             kategori = excluded.kategori,
             harga = excluded.harga,
             stok = excluded.stok,
             stok_minimal = excluded.stok_minimal,
             kelola_stok = excluded.kelola_stok,
             updated_at = excluded.updated_at,
             deleted_at = excluded.deleted_at
           WHERE barang.store_id = excluded.store_id
             AND excluded.updated_at >= barang.updated_at`,
        )
        .bind(
          b.syncId.trim(),
          storeId,
          b.nama.trim(),
          b.kategori.trim(),
          b.harga,
          b.stok,
          stokMinimal,
          kelolaStok,
          createdAt,
          updatedAt,
          b.deletedAt ?? null,
        ),
    );
    ackBarang.push(b.syncId.trim());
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
           SET deleted_at = COALESCE(deleted_at, ?), updated_at = ?
           WHERE sync_id = ? AND store_id = ?`,
        )
        .bind(serverTime, serverTime, syncId, storeId),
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
             sync_id, store_id, local_id, total_harga, subtotal, pajak,
             persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
             nama_kasir, status, tanggal_transaksi, dibatalkan_pada, updated_at
           )
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
           ON CONFLICT(sync_id) DO UPDATE SET
             status = CASE
               WHEN transaksi.status = 'dibatalkan' THEN 'dibatalkan'
               ELSE excluded.status
             END,
             dibatalkan_pada = COALESCE(transaksi.dibatalkan_pada, excluded.dibatalkan_pada),
             updated_at = MAX(transaksi.updated_at, excluded.updated_at)
           WHERE transaksi.store_id = excluded.store_id`,
        )
        .bind(
          syncId,
          storeId,
          isFiniteInt(t.localId) ? t.localId : null,
          t.totalHarga,
          isFiniteInt(t.subtotal) ? t.subtotal : null,
          isFiniteInt(t.pajak) ? t.pajak : null,
          typeof t.persentasePajak === 'number' && Number.isFinite(t.persentasePajak)
            ? t.persentasePajak
            : null,
          typeof t.metodePembayaran === 'string' ? t.metodePembayaran.trim() : null,
          isFiniteInt(t.nominalBayar) ? t.nominalBayar : null,
          isFiniteInt(t.kembalian) ? t.kembalian : null,
          typeof t.namaKasir === 'string' ? t.namaKasir.trim() : null,
          status,
          t.tanggalTransaksi.trim(),
          typeof t.dibatalkanPada === 'string' ? t.dibatalkanPada.trim() : null,
          updatedAt,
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
                 nama_barang, kuantitas, harga_satuan, subtotal
               )
               SELECT ?, ?, ?, ?, ?, ?, ?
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
      kategoriSyncIds: ackKategori,
      barangSyncIds: ackBarang,
      deletedBarangSyncIds: ackDeletedBarang,
      transaksiSyncIds: ackTransaksi,
    },
  });
}

async function handlePull(url: URL, env: SyncEnv): Promise<Response> {
  const storeId = parseStoreId(url.searchParams.get('storeId'));
  if (!storeId) {
    return jsonResponse({ ok: false, error: 'Format storeId tidak valid.' }, 400);
  }

  const sinceRaw = url.searchParams.get('since')?.trim() ?? '';
  const hasSince = sinceRaw.length > 0;
  const db = env.kasir_kulo_db;
  const serverTime = new Date().toISOString();

  const kategoriResult = hasSince
    ? await db
        .prepare(
          `SELECT sync_id, nama, updated_at, deleted_at
           FROM kategori
           WHERE store_id = ? AND updated_at >= ?
           ORDER BY updated_at ASC`,
        )
        .bind(storeId, sinceRaw)
        .all()
    : await db
        .prepare(
          `SELECT sync_id, nama, updated_at, deleted_at
           FROM kategori
           WHERE store_id = ?
           ORDER BY updated_at ASC`,
        )
        .bind(storeId)
        .all();

  const barangResult = hasSince
    ? await db
        .prepare(
          `SELECT sync_id, nama, kategori, harga, stok, stok_minimal,
                  kelola_stok, created_at, updated_at, deleted_at
           FROM barang
           WHERE store_id = ? AND updated_at >= ?
           ORDER BY updated_at ASC`,
        )
        .bind(storeId, sinceRaw)
        .all()
    : await db
        .prepare(
          `SELECT sync_id, nama, kategori, harga, stok, stok_minimal,
                  kelola_stok, created_at, updated_at, deleted_at
           FROM barang
           WHERE store_id = ?
           ORDER BY updated_at ASC`,
        )
        .bind(storeId)
        .all();

  const transaksiResult = hasSince
    ? await db
        .prepare(
          `SELECT sync_id, local_id, total_harga, subtotal, pajak,
                  persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                  nama_kasir, status, tanggal_transaksi, dibatalkan_pada, updated_at
           FROM transaksi
           WHERE store_id = ? AND updated_at >= ?
           ORDER BY tanggal_transaksi ASC`,
        )
        .bind(storeId, sinceRaw)
        .all()
    : await db
        .prepare(
          `SELECT sync_id, local_id, total_harga, subtotal, pajak,
                  persentase_pajak, metode_pembayaran, nominal_bayar, kembalian,
                  nama_kasir, status, tanggal_transaksi, dibatalkan_pada, updated_at
           FROM transaksi
           WHERE store_id = ?
           ORDER BY tanggal_transaksi ASC`,
        )
        .bind(storeId)
        .all();

  const transaksiRows = transaksiResult.results ?? [];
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
                nama_barang, kuantitas, harga_satuan, subtotal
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
        subtotal: row.subtotal,
      });
      detailsByTrx.set(parentId, list);
    }
  }

  return jsonResponse({
    ok: true,
    serverTime,
    kategori: (kategoriResult.results ?? []).map((r) => ({
      syncId: r.sync_id,
      nama: r.nama,
      updatedAt: r.updated_at,
      deletedAt: r.deleted_at ?? null,
    })),
    barang: (barangResult.results ?? []).map((r) => ({
      syncId: r.sync_id,
      nama: r.nama,
      kategori: r.kategori,
      harga: r.harga,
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
      pajak: r.pajak ?? null,
      persentasePajak: r.persentase_pajak ?? null,
      metodePembayaran: r.metode_pembayaran ?? null,
      nominalBayar: r.nominal_bayar ?? null,
      kembalian: r.kembalian ?? null,
      namaKasir: r.nama_kasir ?? null,
      status: r.status,
      tanggalTransaksi: r.tanggal_transaksi,
      dibatalkanPada: r.dibatalkan_pada ?? null,
      updatedAt: r.updated_at,
      details: detailsByTrx.get(String(r.sync_id ?? '')) ?? [],
    })),
  });
}
