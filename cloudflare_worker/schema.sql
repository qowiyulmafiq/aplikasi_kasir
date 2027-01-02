-- Skema Cloudflare D1 untuk Kasir Kulo (offline-first multi-device sync)
-- Jalankan lokal : npm run db:migrate:local
-- Jalankan remote: npm run db:migrate:remote

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS kategori (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  nama TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  synced_at TEXT NOT NULL DEFAULT '',
  deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_kategori_store_updated
  ON kategori (store_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_kategori_store_synced
  ON kategori (store_id, synced_at);

CREATE TABLE IF NOT EXISTS barang (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  nama TEXT NOT NULL,
  kategori TEXT NOT NULL,
  harga INTEGER NOT NULL,
  harga_modal INTEGER,
  stok INTEGER NOT NULL DEFAULT 0,
  stok_minimal INTEGER NOT NULL DEFAULT 5,
  kelola_stok INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  synced_at TEXT NOT NULL DEFAULT '',
  deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_barang_store_updated
  ON barang (store_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_barang_store_synced
  ON barang (store_id, synced_at);

CREATE TABLE IF NOT EXISTS transaksi (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  local_id INTEGER,
  total_harga INTEGER NOT NULL,
  subtotal INTEGER,
  diskon INTEGER,
  pajak INTEGER,
  persentase_pajak REAL,
  metode_pembayaran TEXT,
  nominal_bayar INTEGER,
  kembalian INTEGER,
  nama_kasir TEXT,
  catatan TEXT,
  status TEXT NOT NULL DEFAULT 'selesai',
  tanggal_transaksi TEXT NOT NULL,
  dibatalkan_pada TEXT,
  updated_at TEXT NOT NULL,
  synced_at TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_transaksi_store_updated
  ON transaksi (store_id, updated_at);
CREATE INDEX IF NOT EXISTS idx_transaksi_store_synced
  ON transaksi (store_id, synced_at, sync_id);

CREATE TABLE IF NOT EXISTS detail_transaksi (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_sync_id TEXT NOT NULL REFERENCES transaksi(sync_id) ON DELETE CASCADE,
  barang_sync_id TEXT,
  id_barang_lokal INTEGER,
  nama_barang TEXT NOT NULL,
  kuantitas INTEGER NOT NULL,
  harga_satuan INTEGER NOT NULL,
  harga_modal INTEGER,
  subtotal INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_detail_transaksi_parent
  ON detail_transaksi (transaksi_sync_id);

CREATE TABLE IF NOT EXISTS applied_stock_deltas (
  delta_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  barang_sync_id TEXT NOT NULL,
  applied_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_applied_stock_deltas_store
  ON applied_stock_deltas (store_id, applied_at);

CREATE TABLE IF NOT EXISTS store_profile (
  store_id TEXT PRIMARY KEY,
  nama_toko TEXT NOT NULL,
  alamat TEXT NOT NULL DEFAULT '',
  telepon TEXT NOT NULL DEFAULT '',
  pesan_footer TEXT NOT NULL DEFAULT '',
  tampilkan_nama_kasir INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL,
  synced_at TEXT NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_store_profile_synced
  ON store_profile (store_id, synced_at);
