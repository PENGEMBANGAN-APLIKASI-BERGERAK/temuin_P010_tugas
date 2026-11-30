# Panduan Firebase (bagian yang dikerjakan di Console)

Tugas P10 no. 2 meminta proyek Firebase milikmu sendiri. Bagian ini tidak bisa dikerjakan lewat kode,
jadi ikuti langkah berikut sekali saja.

## 1. Buat proyek dan database

1. Buka https://console.firebase.google.com, pilih **Create a project**, beri nama `temuin-<nim>`.
   Google Analytics boleh dimatikan.
2. **Build > Firestore Database > Create database**, lokasi `asia-southeast2` (Jakarta),
   pilih **Start in production mode**.
3. Tab **Rules**, ganti isinya dengan yang berikut lalu **Publish**:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /pengumuman/{id} {
      allow read: if true;
      allow write: if false;
    }
  }
}
```

## 2. Hubungkan aplikasi

```bash
npm install -g firebase-tools
dart pub global activate flutterfire_cli
firebase login

cd temuin
flutter pub get
flutterfire configure --project=temuin-<nim> --platforms=android
```

Setelah itu hentikan aplikasi dan jalankan `flutter run` lagi (perubahan Gradle tidak ikut hot reload).
Sebelum dikonfigurasi, aplikasi tetap berjalan tanpa banner pengumuman.

## 3. Isi minimal 3 pengumuman

**Firestore > Start collection**, ID koleksi `pengumuman`. Tambahkan 3 dokumen (ID otomatis) dengan
empat field berikut. Contoh isi:

| judul | isi | aktif | dibuat |
|---|---|---|---|
| Pos barang temuan pindah | Mulai 1 Oktober, pos barang temuan berada di lobi Gedung Kuliah Umum. | true | 1 Oktober 2026, 08.00 |
| Jam layanan pos keamanan | Senin sampai Jumat pukul 07.00 sampai 21.00, Sabtu pukul 08.00 sampai 15.00. | true | 5 Oktober 2026, 09.00 |
| Barang temuan dibersihkan tiap bulan | Barang yang tidak diambil dalam 30 hari akan diserahkan ke bagian umum. | true | 12 Oktober 2026, 10.00 |

Tipe field harus tepat: `judul` dan `isi` bertipe **string**, `aktif` bertipe **boolean**,
`dibuat` bertipe **timestamp** (bukan string).

## 4. Index komposit

Query pengumuman memakai `where` dan `orderBy` pada field berbeda, sehingga Firestore meminta index.
Saat pertama dijalankan, Debug Console menampilkan error `FAILED_PRECONDITION: The query requires an
index` beserta tautan. Buka tautan itu, tekan **Create index**, lalu tunggu statusnya **Enabled**
(sekitar 3 sampai 4 menit). Selama index dibangun, banner belum muncul. Ini normal.

## 5. Video realtime (15 detik)

Rekam layar HP bersama jendela Console, lalu lakukan berurutan:

1. Tunjukkan banner di beranda berisi pengumuman.
2. Di Console, ubah `aktif` salah satu dokumen menjadi `false`. Banner di HP berganti dalam sekitar 1 detik.
3. Ubah kembali menjadi `true`, atau tambah dokumen baru, dan tunjukkan banner muncul lagi.
4. Ketuk banner untuk membuka Detail Pengumuman.

## Catatan keamanan

`firebase_options.dart`, `android/app/google-services.json`, dan `firebase.json` berisi identitas
proyekmu. Itu bukan kata sandi, tetapi jika repositori bersifat publik, andalkan Security Rules
(langkah 1) dan pertimbangkan App Check.
