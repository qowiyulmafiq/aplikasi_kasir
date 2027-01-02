-- Migrasi untuk database D1 lama agar mendukung sinkronisasi Informasi Toko per store_id
-- Jalankan lokal : npx wrangler d1 execute kasir-kulo-db --local --file=migrations/0004_store_profile.sql
-- Jalankan remote: npx wrangler d1 execute kasir-kulo-db --remote --file=migrations/0004_store_profile.sql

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
