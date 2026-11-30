# 📱 Temuin - Aplikasi Pelaporan Barang Hilang & Ditemukan

Aplikasi mobile berbasis **Flutter** yang terhubung ke **REST API (Dart Shelf)** dengan arsitektur data lokal offline-first menggunakan **SQLite**, dirancang untuk memenuhi standar **Material Design 3 (M3)** serta kaidah UI/UX yang baik.

Projek ini merupakan tugas **Pengembangan Aplikasi Bergerak (PAB) - Pertemuan 10: Detail dari Server & Pengumuman Kampus dari Firestore**, dilanjutkan dari tugas Pertemuan 09. Rincian perubahan ada di [`CATATAN_P10.md`](CATATAN_P10.md) dan langkah Firebase di [`PANDUAN_FIREBASE.md`](PANDUAN_FIREBASE.md).

---

## 📌 Fitur Tugas P10

1. **Detail dari server berdasarkan id** (`GET /api/barang/{id}`): data dari daftar tampil lebih dulu, lalu diganti versi terbaru dari server. Mendukung tarik untuk refresh, tampilan **404** (laporan sudah dihapus), dan pita "Menampilkan data tersimpan" saat server tidak terjangkau.
2. **Tombol Salin ID**: menyalin `#id` ke clipboard dan menampilkan SnackBar.
3. **Pengumuman kampus realtime** dari Cloud Firestore dalam bentuk banner di beranda.
4. **Detail Pengumuman**: mengetuk banner membuka halaman berisi judul, isi, dan tanggal.
5. **Animasi Hero** pada ikon dari kartu ke halaman detail.

## 📞 Buku Telepon (tab Kontak)

Instruksi lanjutan: aplikasi menampilkan **nama dan nomor telepon secara list**, dan setiap baris bisa dipilih untuk melihat **detail datanya**.

- Tab baru **Kontak** pada navigasi bawah menampilkan nama pelapor beserta nomor HP-nya (diambil dari field `kontak` laporan, P9), terurut abjad dan bisa dicari.
- Mengetuk satu baris membuka **Detail Kontak**: nama, nomor (bisa disalin), dan semua laporan yang dibuat kontak itu. Laporan bisa dibuka lagi ke Detail Laporan.
- Pelapor yang tidak mencantumkan nomor tidak masuk daftar, dan nomor yang sama dengan penulisan berbeda digabung menjadi satu kontak.
- Daftar disusun oleh satu fungsi (`bukuTelepon` di `lib/buku_telepon.dart`). Untuk skenario lain dari dosen, cukup ganti fungsi dan model data ini; halaman daftar dan detail mengikuti.

## 💡 Inovasi Tambahan

1. **Salin ringkasan laporan**: tombol di AppBar detail menyalin teks siap bagikan ke grup WhatsApp, memakai data terbaru dari server. Kontak tidak ikut disalin jika barang sudah kembali.
2. **Waktu relatif pada pengumuman**: tanggal lengkap disertai penanda seperti "3 hari lalu".

## ✅ Fitur P09 (tetap ada)

Validasi server (deskripsi maksimal 200 karakter, kontak diawali 08), kolom Nomor HP dinamis, draf SQLite dengan badge jumlah, dialog konfirmasi keluar, dan migrasi database v2.

## 📸 Tangkapan Layar

Tempatkan screenshot P10 di folder `screenshots/` (daftar kode SS ada di `CATATAN_P10.md`).

---

## 🚀 Panduan Menjalankan Projek

Pastikan Anda telah memasang **Flutter SDK** (v3.20+ / Dart 3+) dan **Android SDK**.

### Langkah 1: Jalankan Server API (`temuin_api`)

1. Buka terminal baru dan masuk ke folder `temuin_api`:
   ```bash
   cd temuin_api
   ```
2. Pasang dependensi dan jalankan server:
   ```bash
   dart pub get
   dart run bin/server.dart
   ```
   *(Opsional: tambahkan argumen `--lambat` untuk simulasi loading delay 1.5 detik)*.
3. Server akan berjalan di port `8080` (`http://127.0.0.1:8080`). **Biarkan terminal ini tetap terbuka.**

---

### Langkah 2: Hubungkan Perangkat / Emulator

Pilih salah satu metode berikut sesuai target eksekusi Anda:

* **Opsi A: HP Fisik Android (via Kabel USB - Sangat Disarankan)**
  Pastikan *USB Debugging* aktif di HP, lalu jalankan port forwarding di terminal baru:
  ```bash
  adb reverse tcp:8080 tcp:8080
  ```
  *(Dengan ini, alamat default `http://127.0.0.1:8080` di HP akan otomatis tersambung ke laptop)*.

* **Opsi B: Android Emulator (Android Studio)**
  Jalankan perintah adb reverse:
  ```bash
  adb reverse tcp:8080 tcp:8080
  ```
  *Atau* gunakan argumen URL host emulator:
  ```bash
  flutter run --dart-define=API_URL=http://10.0.2.2:8080
  ```

* **Opsi C: HP Fisik via Wi-Fi (Satu Jaringan)**
  Gunakan IP LAN laptop Anda yang tertera di log terminal server (misal `192.168.1.15`):
  ```bash
  flutter run --dart-define=API_URL=http://192.168.1.15:8080
  ```

* **Opsi D: Web Browser (Chrome)**
  ```bash
  flutter run -d chrome
  ```

---

### Langkah 3: Jalankan Aplikasi Flutter (`temuin`)

1. Buka terminal baru dan masuk ke folder `temuin`:
   ```bash
   cd temuin
   ```
2. Ambil dependensi dan jalankan aplikasi:
   ```bash
   flutter pub get
   flutter run
   ```

---

## 🧪 Menjalankan Pengujian (Testing)

### 1. Pengujian Otomatis (Unit & Widget Test)
Seluruh skenario fungsionalitas dan logika bisnis telah dicakup dalam automated test:

```bash
# Pengujian backend (12 test)
cd temuin_api
dart test

# Pengujian aplikasi Flutter (35 test)
cd ../temuin
flutter test
```

### 2. Pengujian Endpoint dengan `curl`
Saat server sedang menyala, jalankan script pengujian curl:

* **Windows PowerShell**:
  ```powershell
  cd temuin_api
  powershell -ExecutionPolicy Bypass -File .\uji_curl.ps1
  ```
* **Linux / macOS / Git Bash**:
  ```bash
  cd temuin_api
  bash uji_curl.sh
  ```

Contoh output respon log server yang dihasilkan:
```text
=== 1. Deskripsi 201 karakter -> 400
{"error":"Data tidak valid","detail":{"deskripsi":"Deskripsi maksimal 200 karakter"}}
-> HTTP 400

=== 2. Kontak 0712345678 (bukan 08) -> 400
{"error":"Data tidak valid","detail":{"kontak":"Nomor HP harus diawali 08"}}
-> HTTP 400

=== 5. Deskripsi 200 karakter + kontak valid -> 201
{"data":{"id":1,"nama":"Jaket hoodie","jenis":"Hilang", ...}}
-> HTTP 201
```

---

## 📂 Struktur Direktori

```text
temuin_P10_tugas/
├── screenshots/             # Tangkapan layar untuk laporan
├── temuin/                  # Aplikasi Mobile Flutter
│   ├── lib/
│   │   ├── barang.dart            # Model data laporan barang
│   │   ├── barang_service.dart    # HTTP client: ambil daftar, ambilSatu(id), kirim
│   │   ├── draf.dart              # Draf lokal SQLite
│   │   ├── halaman_beranda.dart   # Daftar laporan + banner pengumuman
│   │   ├── halaman_detail.dart    # Detail dari server, Salin ID, Salin ringkasan
│   │   ├── halaman_kontak.dart    # Tab Buku Telepon + Detail Kontak
│   │   ├── halaman_lapor.dart     # Form lapor, validasi, badge draf
│   │   ├── buku_telepon.dart      # Menyusun daftar kontak dari laporan
│   │   ├── salin.dart             # Salin ke clipboard + SnackBar
│   │   ├── pengumuman.dart        # Model, sumber Firestore, Detail Pengumuman
│   │   ├── ringkasan.dart         # Teks ringkas laporan untuk dibagikan
│   │   ├── waktu.dart             # Format tanggal dan waktu relatif
│   │   └── main.dart              # Inisialisasi Firebase dan aplikasi
│   └── test/                      # 35 test
├── temuin_api/              # Backend REST API (Dart Shelf), tidak berubah dari P9
├── CATATAN_P10.md           # Rincian perubahan dan daftar screenshot
├── PANDUAN_FIREBASE.md      # Langkah di Firebase Console
└── README.md
```

