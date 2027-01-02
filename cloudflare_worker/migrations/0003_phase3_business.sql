-- Migrasi D1 opsional untuk fitur Fase 3 (HPP/harga_modal, diskon, catatan).
-- Jalankan sekali pada database D1 yang sudah ada:
--   npx wrangler d1 execute kasir-kulo-db --remote --file=migrations/0003_phase3_business.sql

ALTER TABLE barang ADD COLUMN harga_modal INTEGER;
ALTER TABLE transaksi ADD COLUMN diskon INTEGER;
ALTER TABLE transaksi ADD COLUMN catatan TEXT;
ALTER TABLE detail_transaksi ADD COLUMN harga_modal INTEGER;
