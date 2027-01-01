-- Migrasi D1 untuk database lama yang sudah dibuat sebelum kolom `synced_at`
-- dan tabel `applied_stock_deltas` tersedia.
-- Jalankan sekali pada D1 yang sudah ada:
--   npx wrangler d1 execute kasir-kulo-db --remote --file=migrations/0002_multi_device_sync.sql

ALTER TABLE kategori ADD COLUMN synced_at TEXT NOT NULL DEFAULT '';
ALTER TABLE barang ADD COLUMN synced_at TEXT NOT NULL DEFAULT '';
ALTER TABLE transaksi ADD COLUMN synced_at TEXT NOT NULL DEFAULT '';

UPDATE kategori SET synced_at = updated_at WHERE synced_at = '';
UPDATE barang SET synced_at = updated_at WHERE synced_at = '';
UPDATE transaksi SET synced_at = updated_at WHERE synced_at = '';

CREATE INDEX IF NOT EXISTS idx_kategori_store_synced
  ON kategori (store_id, synced_at);
CREATE INDEX IF NOT EXISTS idx_barang_store_synced
  ON barang (store_id, synced_at);
CREATE INDEX IF NOT EXISTS idx_transaksi_store_synced
  ON transaksi (store_id, synced_at, sync_id);

CREATE TABLE IF NOT EXISTS applied_stock_deltas (
  delta_id TEXT PRIMARY KEY,
  store_id TEXT NOT NULL DEFAULT 'default',
  barang_sync_id TEXT NOT NULL,
  applied_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_applied_stock_deltas_store
  ON applied_stock_deltas (store_id, applied_at);
