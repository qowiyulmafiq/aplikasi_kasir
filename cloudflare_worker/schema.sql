-- Skema Cloudflare D1 untuk Kasir Kulo (offline-first sync)
-- Jalankan lokal : npm run db:migrate:local
-- Jalankan remote: npm run db:migrate:remote

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS kategori (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  nama TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_kategori_store_updated
  ON kategori (store_id, updated_at);

CREATE TABLE IF NOT EXISTS barang (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  nama TEXT NOT NULL,
  kategori TEXT NOT NULL,
  harga INTEGER NOT NULL,
  stok INTEGER NOT NULL DEFAULT 0,
  stok_minimal INTEGER NOT NULL DEFAULT 5,
  kelola_stok INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_barang_store_updated
  ON barang (store_id, updated_at);

CREATE TABLE IF NOT EXISTS transaksi (
  sync_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  local_id INTEGER,
  total_harga INTEGER NOT NULL,
  subtotal INTEGER,
  pajak INTEGER,
  persentase_pajak REAL,
  metode_pembayaran TEXT,
  nominal_bayar INTEGER,
  kembalian INTEGER,
  nama_kasir TEXT,
  status TEXT NOT NULL DEFAULT 'selesai',
  tanggal_transaksi TEXT NOT NULL,
  dibatalkan_pada TEXT,
  updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_transaksi_store_updated
  ON transaksi (store_id, updated_at);

CREATE TABLE IF NOT EXISTS detail_transaksi (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  transaksi_sync_id TEXT NOT NULL REFERENCES transaksi(sync_id) ON DELETE CASCADE,
  barang_sync_id TEXT,
  id_barang_lokal INTEGER,
  nama_barang TEXT NOT NULL,
  kuantitas INTEGER NOT NULL,
  harga_satuan INTEGER NOT NULL,
  subtotal INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_detail_transaksi_parent
  ON detail_transaksi (transaksi_sync_id);
