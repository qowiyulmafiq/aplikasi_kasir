# Aplikasi Kasir (POS) Mobile

Aplikasi Point of Sale (POS) mobile berbasis Flutter dengan pendekatan *offline-first*, backup/restore database lokal, ekspor laporan penjualan (PDF/Excel/CSV), dan sinkronisasi cloud menggunakan **Cloudflare Workers + D1**.

---

## Fitur Utama

- **Point of Sale (POS)**: Transaksi penjualan cepat, filter & pencarian produk, serta kalkulasi kembalian otomatis.
- **Manajemen Inventaris**: Pengelolaan katalog produk, stok minimal, kelola stok, manajemen kategori, serta impor data via file Excel.
- **Sinkronisasi Cloud (Cloudflare Workers + D1)**: Sinkronisasi 2-arah *offline-first* (Push + Delta Pull) untuk **kategori, barang, stok, dan riwayat transaksi** ke database SQLite cloud Cloudflare D1 dengan proteksi `Bearer API_TOKEN`. Mendukung multi-toko (`storeId`) dan *Bring Your Own Backend* (setiap pengguna bisa menghubungkan akun Cloudflare-nya sendiri).
- **Backup & Restore Database Lokal**: Ekspor salinan utuh `.sqlite` via `VACUUM INTO` (simpan ke perangkat atau bagikan) dan pulihkan secara atomis dengan validasi integritas & pratinjau isi.
- **Ekspor Laporan Penjualan**: Ekspor data transaksi per rentang tanggal ke format **PDF**, **Excel (`.xlsx`)**, atau **CSV** dengan opsi simpan atau bagikan langsung.
- **Riwayat Transaksi**: Pencatatan riwayat transaksi lengkap, rincian produk, dan opsi pembatalan/refund transaksi.
- **Printer Struk Thermal (Bluetooth & USB)**: Cetak struk ESC/POS via Bluetooth Classic (SPP) atau USB OTG, mendukung kertas 58mm/80mm, cetak otomatis setelah checkout, cetak manual dari dialog sukses, cetak ulang dari riwayat, dan tes cetak.
- **Profil & Pengaturan**: Pengelolaan profil toko, preferensi sistem (tema terang/gelap, mode tata letak), backup/restore, pembersihan cache, serta konfigurasi sinkronisasi cloud.

---

## Teknologi & Arsitektur

- **Framework**: Flutter (SDK `>=3.2.0 <4.0.0`)
- **State Management**: Flutter Riverpod & Riverpod Annotation
- **Database Lokal**: Drift & SQLite3 (Offline-First, Schema v10)
- **Navigasi**: GoRouter
- **Cloud Database & API**: Cloudflare Workers (TypeScript) + Cloudflare D1 (SQLite Edge)
- **Printer Thermal**: `print_bluetooth_thermal` (Bluetooth Classic/SPP ESC/POS) & MethodChannel native Android untuk USB OTG (`UsbManager`)

---

## Panduan Setup Database Cloud (Cloudflare Workers + D1)

Backend sinkronisasi berada di folder [`cloudflare_worker/`](cloudflare_worker/) dan berjalan gratis di paket Free Tier Cloudflare (5 GB storage D1, 5 juta row read/hari, 100 ribu request Worker/hari).

Aplikasi **tidak menanam URL atau token di dalam APK**, sehingga siapa pun yang menginstal APK yang sama dapat menghubungkannya ke akun & database Cloudflare miliknya sendiri.

### Prasyarat
- Akun [Cloudflare](https://dash.cloudflare.com) (gratis, tidak wajib kartu kredit untuk Workers & D1 Free Tier).
- [Node.js](https://nodejs.org) v18+ (disarankan v20/v24 LTS).

### 1. Install Dependensi Worker & Login ke Akun Cloudflare
Buka terminal di root project, masuk ke folder `cloudflare_worker`, lalu login:

```bash
cd cloudflare_worker
npm install
npx wrangler login
```

Browser akan terbuka — klik **Allow** untuk menghubungkan Wrangler ke akun Cloudflare Anda.

### 2. Buat Database D1 Baru
Buat database D1 di region terdekat (`apac` untuk Indonesia/Asia Pasifik):

```bash
npx wrangler d1 create kasir-kulo-db --location=apac
```

Wrangler akan menampilkan potongan konfigurasi JSON berisi `database_id` baru, misalnya:

```json
{
  "d1_databases": [
    {
      "binding": "kasir_kulo_db",
      "database_name": "kasir-kulo-db",
      "database_id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
    }
  ]
}
```

Salin file template [`cloudflare_worker/wrangler.example.jsonc`](cloudflare_worker/wrangler.example.jsonc) menjadi `cloudflare_worker/wrangler.jsonc`, lalu ganti `<GANTI_DENGAN_DATABASE_ID_D1_ANDA>` dengan `database_id` hasil perintah di atas. *(File `wrangler.jsonc` diabaikan oleh `.gitignore` agar `database_id` pribadi Anda tidak ikut ter-push ke GitHub.)*

### 3. Jalankan Migrasi Skema Tabel ke D1 Remote
Buat tabel `kategori`, `barang`, `transaksi`, dan `detail_transaksi` di database D1 cloud Anda:

```bash
npm run db:migrate:remote
```

*(Untuk uji coba di D1 lokal tanpa menyentuh server cloud, gunakan `npm run db:migrate:local`. Jika Anda sudah memiliki database D1 lama dari versi sebelumnya, jalankan sekali file migrasi yang belum terpasang di `migrations/0002_multi_device_sync.sql`, `migrations/0003_phase3_business.sql`, dan `migrations/0004_store_profile.sql` dengan `npx wrangler d1 execute kasir-kulo-db --remote --file=<file>` sebelum menjalankan `npm run db:migrate:remote`.)*

### 4. Deploy Cloudflare Worker
Deploy API sync (`/health`, `/sync/push`, `/sync/pull`) ke Cloudflare:

```bash
npm run deploy
```

- Jika ini pertama kali Anda memakai Workers di akun tersebut, Wrangler akan meminta mendaftarkan subdomain gratis `*.workers.dev`. Ketik nama subdomain pilihan Anda lalu tekan **Enter**.
- Setelah selesai, catat URL Worker yang muncul, misalnya:
  `https://kasir-kulo-sync.<subdomain-anda>.workers.dev`

### 5. Buat & Pasang Secret `API_TOKEN`
`API_TOKEN` berfungsi sebagai kunci autentikasi rahasia agar hanya perangkat Anda yang bisa mengakses database D1.

1. Generate token acak yang kuat (contoh di Windows PowerShell):
   ```powershell
   [guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
   ```
   atau di macOS/Linux:
   ```bash
   openssl rand -hex 32
   ```
   **Simpan token hasil generate di catatan aman** (Cloudflare tidak dapat menampilkan ulang nilainya setelah disimpan).

2. Simpan token sebagai secret terenkripsi di Cloudflare Worker:
   ```bash
   npx wrangler secret put API_TOKEN
   ```
   Saat muncul `Enter a secret value:`, tempel (*paste*) token Anda lalu tekan **Enter** (teks memang disembunyikan saat diketik/paste).

### 6. Hubungkan di Aplikasi Kasir
1. Buka aplikasi **Kasir Kulo** di HP.
2. Masuk ke **Profil** $\rightarrow$ **Sistem & Tampilan** $\rightarrow$ **Sinkronisasi Cloudflare D1**.
3. Isi:
   - **URL Cloudflare Worker**: `https://kasir-kulo-sync.<subdomain-anda>.workers.dev`
   - **API Token (Secret)**: token yang Anda buat di Langkah 5.
   - **ID Toko (Opsional)**: kosongkan untuk `default`, atau isi kode cabang (misal `cabang-1`) jika ingin memisahkan data beberapa toko dalam satu D1.
4. Tekan **Tes Koneksi** untuk memastikan Worker & D1 merespons, lalu tekan **Simpan & Sinkronkan**.
5. Setelah terhubung, ikon **Sync Cloudflare** akan otomatis muncul di pojok kanan atas layar **Inventaris** untuk sinkronisasi cepat 1-klik.

### Catatan: Menggunakan Akun / Database Cloudflare Berbeda (Multi-Pengguna)
- **Untuk teman / pengguna lain dengan akun Cloudflare sendiri**:
  1. Jika menggunakan laptop yang sama, keluar dulu dari sesi Wrangler lama: `npx wrangler logout`, lalu ulangi Langkah 1–5 menggunakan akun Cloudflare teman.
  2. Di HP teman, cukup masukkan **URL Worker** dan **`API_TOKEN`** miliknya sendiri di menu **Sinkronisasi Cloudflare D1**.
- **Berpindah database pada HP yang sama**:
  Mengubah **URL Worker** atau **ID Toko** (atau menekan **Putuskan Koneksi**) akan otomatis me-reset cursor `lastSync` dan status sinkronisasi lokal agar seluruh data lokal tersinkron ulang secara utuh ke database tujuan baru.

---

## Panduan Setup Printer Struk Thermal

Aplikasi mendukung printer struk ESC/POS 58mm (32 karakter/baris, 384 dots — misalnya Eppos EP58M/RPP02) dan 80mm (48 karakter/baris) melalui **Bluetooth Classic (SPP)** atau **USB OTG**.

### 1. Printer Bluetooth (Bluetooth Classic / SPP)
1. Nyalakan printer dan pasangkan (*pair*) perangkat lewat **Pengaturan Bluetooth** HP.
2. Saat pertama kali mencari/mencetak, izinkan izin **Perangkat di sekitar / Bluetooth** (`BLUETOOTH_CONNECT` dan `BLUETOOTH_SCAN` untuk Android 12+; izin lokasi versi lama untuk Android 11 ke bawah).
3. Di aplikasi, buka **Profil** $\rightarrow$ **Operasional** $\rightarrow$ **Printer Struk**.
4. Tekan **Cari Printer Bluetooth**, lalu pilih printer yang terdeteksi.
5. Tekan **Tes Cetak** untuk memastikan koneksi dan hasil cetak berfungsi.

### 2. Printer USB OTG
1. Sambungkan printer ke HP menggunakan kabel USB OTG.
2. Di **Pengaturan Printer**, tekan **Cari Printer USB**, lalu pilih printer.
3. Saat cetak pertama, izinkan permintaan akses USB dari sistem Android.

### 3. Cetak Struk
- Aktifkan **Cetak Struk Otomatis** di **Profil** $\rightarrow$ **Operasional** agar struk langsung dicetak setelah pembayaran berhasil.
- Struk juga dapat dicetak manual lewat tombol **Cetak Struk** pada dialog transaksi sukses, atau dicetak ulang dari **Riwayat** transaksi.
- Struk dibentuk dari snapshot transaksi tersimpan, sehingga cetak ulang tetap sesuai data asli meskipun produk sudah diubah/dihapus.
- Format ESC/POS diawali inisialisasi `ESC @`, teks di-wrap sesuai lebar kertas, diakhiri feed 4 baris (tanpa perintah potong kertas).

---

## Cara Menjalankan Project

1. Install dependensi:
   ```bash
   flutter pub get
   ```

2. Generate kode (Drift & Riverpod):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

3. Jalankan aplikasi:
   ```bash
   flutter run
   ```

### Build Release Android (`com.kasirkulo.app`)
1. *(Opsional untuk rilis produksi)* Buat keystore:
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Salin [`android/key.properties.example`](android/key.properties.example) menjadi `android/key.properties` dan isi password serta alias keystore Anda *(file ini diabaikan `.gitignore` agar kredensial tidak bocor ke Git)*.
3. Build APK / AAB release:
   ```bash
   flutter build apk --release
   ```
   *(Jika `android/key.properties` belum dibuat, Gradle otomatis fallback ke debug signing agar build lokal tetap berjalan.)*
