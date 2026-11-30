# Temuin P10: Detail dari Server dan Pengumuman Firestore

Melanjutkan repositori `temuin_P09_tugas`. Server (`temuin_api`) tidak berubah karena endpoint
`GET /api/barang/{id}` sudah ada sejak P7.

## Yang berubah dari P9

Perubahan modul dari LMS (`temuin_P10_selesai.zip`) sudah digabung, dan kode P9 (validasi, Nomor HP,
draf, badge, dialog keluar) tetap utuh.

| Berkas | Perubahan |
|---|---|
| `lib/barang_service.dart`, `halaman_utama.dart`, `kartu_barang.dart`, `main.dart`, `firebase_options.dart` | Dari modul P10 (detail by id, Hero, Firebase di `main()`) |
| `lib/halaman_kontak.dart` (baru) | Tab **Kontak** (Buku Telepon) dan Detail Kontak |
| `lib/buku_telepon.dart` (baru) | `bukuTelepon`, `formatNomor`: menyusun daftar nama dan nomor dari laporan |
| `lib/salin.dart` (baru) | Fungsi salin ke clipboard yang dipakai bersama |
| `lib/halaman_utama.dart` | Ditambah tab ketiga Kontak (perubahan kecil dari versi LMS) |
| `lib/halaman_beranda.dart` | Modul P10 + ketuk banner membuka Detail Pengumuman |
| `lib/halaman_detail.dart` | Modul P10 + tombol **Salin ID** + tombol AppBar **Salin ringkasan** |
| `lib/pengumuman.dart` | Modul P10 + `HalamanDetailPengumuman` |
| `lib/waktu.dart` (baru) | `formatTanggalWaktu` dan `waktuRelatif` |
| `lib/ringkasan.dart` (baru) | `ringkasanLaporan` |
| `pubspec.yaml`, `pubspec.lock` | `firebase_core`, `cloud_firestore` |
| `test/widget_test.dart` | 35 test: P9 (17) + modul P10 (2) + tugas dan inovasi P10 (7) + Buku Telepon (9) |

## Tugas P10

| No. | Permintaan | Status |
|---|---|---|
| 1 | Tombol Salin ID: menyalin `#id` ke clipboard dan menampilkan SnackBar | Selesai (`halaman_detail.dart`) |
| 2 | Proyek Firebase sendiri, minimal 3 pengumuman, video realtime 15 detik | Dikerjakan di Console, lihat `PANDUAN_FIREBASE.md` |
| 3 | Ketuk banner membuka Detail Pengumuman (judul, isi, tanggal) | Selesai (`pengumuman.dart`, `halaman_beranda.dart`) |
| 4 | Screenshot detail (memuat, terbaru, 404), screenshot Firestore Console, berkas `halaman_detail.dart` dan `pengumuman.dart` | Lihat daftar screenshot di bawah |

## Buku Telepon (instruksi lanjutan)

| Yang diminta | Letak |
|---|---|
| Melanjutkan aplikasi sebelumnya | Temuin hasil P9 (repositori `temuin_P09_tugas`) |
| Nama dan nomor telepon tampil sebagai list | Tab **Kontak**, `halaman_kontak.dart` |
| Setiap baris dipilih untuk melihat detail | **Detail Kontak**: nama, nomor (bisa disalin), dan laporan milik kontak itu |
| Skenario lain dari dosen | Ganti `bukuTelepon()` dan model datanya; halaman daftar dan detail mengikuti |

## Inovasi

1. **Salin ringkasan laporan.** Tombol di AppBar detail menyalin teks siap tempel ke grup WhatsApp
   (jenis, nama, lokasi, tanggal, ciri-ciri, kontak, ID). Teks memakai data terbaru dari server, dan
   kontak tidak ikut disalin jika barang sudah kembali ke pemiliknya.
2. **Waktu relatif pada pengumuman.** Detail Pengumuman menampilkan tanggal lengkap dan penanda
   seperti "3 hari lalu", sehingga pengguna langsung tahu seberapa baru informasinya.

## Daftar screenshot

| Kode | Isi | Cara mengambil |
|---|---|---|
| SS-1 | Detail saat memuat | Jalankan server dengan `--lambat`, buka satu laporan: garis progres tampil bersama data awal |
| SS-2 | Detail data terbaru | Layar yang sama setelah garis progres hilang |
| SS-3 | Detail 404 | Hentikan server, hapus satu laporan dari `data/barang.json`, nyalakan lagi, buka laporan itu tanpa menyegarkan daftar |
| SS-4 | Detail offline | Matikan server, buka laporan lain: pita "Menampilkan data tersimpan" |
| SS-5 | Salin ID | SnackBar "ID #n disalin" |
| SS-6 | Salin ringkasan | SnackBar "Ringkasan laporan disalin", dan hasil tempel di catatan |
| SS-7 | Beranda dengan banner | Banner pengumuman dari Firestore |
| SS-8 | Detail Pengumuman | Judul, isi, tanggal, dan penanda waktu relatif |
| SS-9 | Firestore Console | Koleksi `pengumuman` berisi minimal 3 dokumen |
| SS-10 | Firestore Rules | Tab Rules setelah dipublikasikan |
| SS-11 | `flutter test` | Seluruh test lulus |
| SS-12 | Daftar Kontak | Tab Kontak: nama dan nomor telepon dalam bentuk list |
| SS-13 | Detail Kontak | Ketuk satu baris: nama, nomor, dan laporan oleh kontak itu |
| SS-14 | Pencarian kontak | Ketik sebagian nama atau nomor di tab Kontak |

Berkas yang dikumpulkan: `halaman_detail.dart` dan `pengumuman.dart`. Keduanya mengimpor `waktu.dart`
dan `ringkasan.dart`, jadi sertakan juga atau kumpulkan lewat repositori.
