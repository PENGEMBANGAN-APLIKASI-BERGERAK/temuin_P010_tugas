import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:temuin/barang.dart';
import 'package:temuin/barang_service.dart';
import 'package:temuin/buku_telepon.dart';
import 'package:temuin/data_dummy.dart';
import 'package:temuin/draf.dart';
import 'package:temuin/main.dart';
import 'package:temuin/pengumuman.dart';
import 'package:temuin/ringkasan.dart';
import 'package:temuin/waktu.dart';

/// Membuat layar uji selebar HP (1080 piksel, kepadatan 3x). Tingginya dilebihkan agar
/// seluruh form, termasuk kolom Nomor HP dan tombol di bawahnya, terlihat tanpa menggulir.
void ukuranHp(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Penyimpanan draf di memori (pengganti SQLite saat test).
class DrafMemori implements PenyimpananDraf {
  final Map<int, Draf> isi = {};
  int _idTerakhir = 0;

  @override
  Future<List<Draf>> semua() async => isi.values.toList();

  @override
  Future<int> simpan(Draf draf) async {
    final id = draf.id ?? ++_idTerakhir;
    isi[id] = Draf.fromMap({...draf.toMap(), 'id': id});
    return id;
  }

  @override
  Future<void> hapus(int id) async => isi.remove(id);
}

/// Server palsu yang menyimpan data di memori: mendukung GET dan POST /api/barang.
MockClient buatServerPalsu({
  List<Map<String, dynamic>>? diterima,
  bool tolak = false,
  Map<String, String> detailTolak = const {'nama': 'Nama sudah dipakai laporan lain'},
}) {
  final data = daftarBarangDummy.map((b) => b.toJson()).toList();
  return MockClient((req) async {
    if (req.method == 'POST') {
      final isi = jsonDecode(req.body) as Map<String, dynamic>;
      diterima?.add(isi);
      if (tolak) {
        return http.Response(jsonEncode({'error': 'Data tidak valid', 'detail': detailTolak}), 400);
      }
      final baru = {...isi, 'id': 99, 'tanggal': DateTime(2026, 10, 1).toIso8601String()};
      data.insert(0, baru);
      return http.Response(jsonEncode({'data': baru}), 201);
    }
    final cocok = RegExp(r'/api/barang/(\d+)$').firstMatch(req.url.path);
    if (cocok != null) {
      final id = int.parse(cocok.group(1)!);
      final item = data.where((e) => e['id'] == id).firstOrNull;
      if (item == null) return http.Response(jsonEncode({'error': 'tidak ditemukan'}), 404);
      // versi server lebih baru: deskripsi sudah diperbarui
      return http.Response(
        jsonEncode({
          'data': {...item, 'deskripsi': 'Versi terbaru dari server'},
        }),
        200,
      );
    }
    return http.Response(jsonEncode({'data': data, 'total': data.length}), 200);
  });
}

class PengumumanTetap implements SumberPengumuman {
  @override
  Stream<List<Pengumuman>> pantau() => Stream.value([
    Pengumuman(
      judul: 'Pos barang temuan pindah',
      isi: 'Kini di lobi Gedung Kuliah Umum',
      dibuat: DateTime(2026, 10, 1),
    ),
  ]);
}

/// Menangkap teks yang disalin ke clipboard selama test berjalan.
List<String> pantauClipboard(WidgetTester tester) {
  final salinan = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
    call,
  ) async {
    if (call.method == 'Clipboard.setData') {
      salinan.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return salinan;
}

final serverMati = MockClient((request) async => throw Exception('connection refused'));

Widget buatApp(http.Client client, {PenyimpananDraf? draf, SumberPengumuman? pengumuman}) =>
    TemuinApp(
      service: BarangService(client: client),
      penyimpananDraf: draf ?? DrafMemori(),
      pengumuman: pengumuman,
    );

/// Isian minimal yang lolos validasi di HP (saklar nomor HP aktif secara bawaan).
Future<void> isiFormValid(WidgetTester tester, {String nama = 'Payung biru'}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), nama);
  await tester.enterText(find.widgetWithText(TextFormField, 'Lokasi *'), 'Gedung Kuliah Umum');
  await tester.enterText(find.widgetWithText(TextFormField, 'Nomor HP *'), '081234567890');
}

Draf drafContoh(String nama, {String kontak = ''}) => Draf(
  nama: nama,
  jenis: 'Hilang',
  kategori: 'Lainnya',
  lokasi: 'Gedung Kuliah Umum',
  deskripsi: '',
  kontak: kontak,
  dibuat: DateTime(2026, 10, 2),
);

Future<void> bukaFormLapor(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('Lapor'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Daftar diambil dari server lalu ditampilkan', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('8 laporan'), findsOneWidget);
  });

  testWidgets('Pesan error muncul jika server mati', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(serverMati));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak bisa terhubung'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('Form kosong ditolak validasi tanpa mengirim ke server', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);

    await tester.tap(find.text('Kirim Laporan'));
    await tester.pump();

    expect(find.text('Nama barang wajib diisi'), findsOneWidget);
    expect(find.text('Lokasi wajib diisi'), findsOneWidget);
    expect(find.text('Nomor HP wajib diisi'), findsOneWidget);
    expect(diterima, isEmpty);
  });

  testWidgets('Laporan valid dikirim (POST) lalu muncul di daftar', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);

    await isiFormValid(tester);
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(diterima.single['nama'], 'Payung biru');
    expect(diterima.single['jenis'], 'Hilang');
    expect(diterima.single['kontak'], '081234567890');
    expect(find.text('9 laporan'), findsOneWidget);
    expect(find.text('Payung biru'), findsOneWidget);
  });

  testWidgets('Pesan validasi dari server tampil di bawah field', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(tolak: true)));
    await bukaFormLapor(tester);

    await isiFormValid(tester);
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(find.text('Nama sudah dipakai laporan lain'), findsOneWidget);
    expect(find.text('Lapor Barang'), findsOneWidget); // form tetap terbuka
  });

  testWidgets('Pesan server hilang setelah field diperbaiki', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(tolak: true)));
    await bukaFormLapor(tester);

    await isiFormValid(tester);
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama sudah dipakai laporan lain'), findsOneWidget);

    // nama diganti, lalu form divalidasi ulang: pesan lama tidak boleh menempel
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Payung hijau');
    tester.state<FormState>(find.byType(Form)).validate();
    await tester.pump();
    expect(find.text('Nama sudah dipakai laporan lain'), findsNothing);
  });

  testWidgets('Error 400 untuk nomor HP tampil di bawah kolom Nomor HP', (tester) async {
    ukuranHp(tester);
    final server = buatServerPalsu(tolak: true, detailTolak: {'kontak': 'Nomor HP tidak valid'});
    await tester.pumpWidget(buatApp(server));
    await bukaFormLapor(tester);

    await isiFormValid(tester);
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(find.text('Nomor HP tidak valid'), findsOneWidget);
  });

  testWidgets('Kolom Nomor HP hanya muncul saat saklar aktif', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);

    expect(find.widgetWithText(TextFormField, 'Nomor HP *'), findsOneWidget);

    await tester.tap(find.text('Tampilkan nomor HP saya'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Nomor HP *'), findsNothing);

    // saklar mati: laporan tetap bisa dikirim, kontak dikirim kosong
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Payung biru');
    await tester.enterText(find.widgetWithText(TextFormField, 'Lokasi *'), 'Gedung Kuliah Umum');
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();
    expect(diterima.single['kontak'], '');
  });

  testWidgets('Validator Nomor HP: diawali 08 dan 10-13 digit', (tester) async {
    ukuranHp(tester);
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima)));
    await bukaFormLapor(tester);
    final kolomHp = find.widgetWithText(TextFormField, 'Nomor HP *');

    await tester.enterText(kolomHp, '0712345678');
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pump();
    expect(find.text('Nomor HP harus diawali 08'), findsOneWidget);

    await tester.enterText(kolomHp, '08123');
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pump();
    expect(find.text('Nomor HP harus 10-13 digit'), findsOneWidget);

    expect(diterima, isEmpty); // semua ditolak di HP, tidak ada yang sampai ke server
  });

  testWidgets('Kolom Nomor HP otomatis membuang selain angka', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await bukaFormLapor(tester);
    final kolomHp = find.widgetWithText(TextFormField, 'Nomor HP *');

    await tester.enterText(kolomHp, '0812-34ab56');
    expect(tester.widget<TextFormField>(kolomHp).controller!.text, '08123456');
  });

  testWidgets('Simpan draf menyimpan isian ke penyimpanan lokal', (tester) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Jaket hitam');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nomor HP *'), '081234567890');
    await tester.tap(find.text('Simpan sebagai draf'));
    await tester.pumpAndSettle();

    expect(draf.isi.values.single.nama, 'Jaket hitam');
    expect(draf.isi.values.single.kontak, '081234567890');
    expect(find.text('Draf disimpan di HP'), findsOneWidget);
  });

  testWidgets('Badge pada ikon draf menunjukkan jumlah draf', (tester) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await draf.simpan(drafContoh('Kacamata minus'));
    await draf.simpan(drafContoh('Jaket hitam'));
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
    await bukaFormLapor(tester);

    expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget);
  });

  testWidgets('Badge draf bertambah setelah menyimpan draf baru', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: DrafMemori()));
    await bukaFormLapor(tester);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('0')), findsNothing);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Jaket hitam');
    await tester.tap(find.text('Simpan sebagai draf'));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(Badge), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('Draf dipilih, nomor HP ikut terisi, lalu dikirim dan draf terhapus', (tester) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await draf.simpan(drafContoh('Kacamata minus', kontak: '081234567890'));
    final diterima = <Map<String, dynamic>>[];
    await tester.pumpWidget(buatApp(buatServerPalsu(diterima: diterima), draf: draf));
    await bukaFormLapor(tester);

    await tester.tap(find.byIcon(Icons.drafts_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kacamata minus'));
    await tester.pumpAndSettle();
    expect(find.text('081234567890'), findsOneWidget);

    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    expect(diterima.single['nama'], 'Kacamata minus');
    expect(diterima.single['kontak'], '081234567890');
    expect(draf.isi, isEmpty);
  });

  testWidgets('Kembali dari form kosong langsung keluar tanpa bertanya', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await bukaFormLapor(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Simpan isian sebagai draf?'), findsNothing);
    expect(find.text('Lapor Barang'), findsNothing);
  });

  testWidgets('Kembali saat ada isian menawarkan simpan draf', (tester) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Jaket hitam');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Simpan isian sebagai draf?'), findsOneWidget);

    await tester.tap(find.text('Simpan draf'));
    await tester.pumpAndSettle();

    expect(draf.isi.values.single.nama, 'Jaket hitam');
    expect(find.text('Lapor Barang'), findsNothing); // form tertutup
  });

  testWidgets('Pilihan Buang menutup form tanpa menyimpan, Lanjut mengisi tetap di form', (
    tester,
  ) async {
    ukuranHp(tester);
    final draf = DrafMemori();
    await tester.pumpWidget(buatApp(buatServerPalsu(), draf: draf));
    await bukaFormLapor(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama barang *'), 'Jaket hitam');
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut mengisi'));
    await tester.pumpAndSettle();
    expect(find.text('Lapor Barang'), findsOneWidget); // masih di form

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();

    expect(find.text('Lapor Barang'), findsNothing);
    expect(draf.isi, isEmpty);
  });

  testWidgets('Detail mengambil data terbaru dari server berdasarkan id', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dompet kulit cokelat'));
    await tester.pumpAndSettle();

    expect(find.text('Versi terbaru dari server'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
  });

  testWidgets('Banner pengumuman tampil jika sumber pengumuman tersedia', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(), pengumuman: PengumumanTetap()));
    await tester.pumpAndSettle();

    expect(find.text('Pos barang temuan pindah'), findsOneWidget);
  });

  group('fungsi pembantu P10', () {
    test('waktuRelatif', () {
      final dibuat = DateTime(2026, 10, 1, 8);
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(seconds: 30))), 'baru saja');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(minutes: 5))), '5 menit lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(hours: 3))), '3 jam lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 1))), 'kemarin');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 4))), '4 hari lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 45))), '1 bulan lalu');
      expect(waktuRelatif(dibuat, dibuat.add(const Duration(days: 400))), '1 tahun lalu');
      expect(waktuRelatif(dibuat, dibuat.subtract(const Duration(hours: 1))), 'baru saja');
    });

    test('formatTanggalWaktu', () {
      expect(formatTanggalWaktu(DateTime(2026, 10, 1, 8, 5)), '1 Oktober 2026, 08.05');
    });

    test('ringkasanLaporan memuat kontak, dan menyembunyikannya jika sudah kembali', () {
      final barang = Barang(
        id: 7,
        nama: 'Payung lipat biru',
        jenis: 'Ditemukan',
        kategori: 'Lainnya',
        lokasi: 'Gedung Kuliah Umum',
        tanggal: DateTime(2026, 9, 30),
        deskripsi: 'Dititipkan di pos satpam.',
        pelapor: 'Rina',
        kontak: '081234567890',
      );
      final teks = ringkasanLaporan(barang, tanggal: '30 Sep 2026');
      expect(teks, startsWith('[DITEMUKAN] Payung lipat biru'));
      expect(teks, contains('Kontak: Rina, 081234567890'));
      expect(teks, endsWith('ID laporan: #7 (Temuin)'));

      final kembali = Barang(
        id: 7,
        nama: 'Payung lipat biru',
        jenis: 'Ditemukan',
        kategori: 'Lainnya',
        lokasi: 'Gedung Kuliah Umum',
        tanggal: DateTime(2026, 9, 30),
        kontak: '081234567890',
        selesai: true,
      );
      final teksKembali = ringkasanLaporan(kembali, tanggal: '30 Sep 2026');
      expect(teksKembali, isNot(contains('Kontak:')));
      expect(teksKembali, contains('Status: sudah kembali'));
    });
  });

  testWidgets('Salin ID menyalin #id ke clipboard dan menampilkan SnackBar', (tester) async {
    ukuranHp(tester);
    final salinan = pantauClipboard(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dompet kulit cokelat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salin ID'));
    await tester.pump();

    expect(salinan.single, '#1');
    expect(find.text('ID #1 disalin'), findsOneWidget);
  });

  testWidgets('Salin ringkasan menyalin teks laporan versi terbaru dari server', (tester) async {
    ukuranHp(tester);
    final salinan = pantauClipboard(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dompet kulit cokelat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Salin ringkasan'));
    await tester.pump();

    final teks = salinan.single;
    expect(teks, contains('[HILANG] Dompet kulit cokelat'));
    expect(teks, contains('Lokasi: Kantin Asrama Putra'));
    expect(
      teks,
      contains('Ciri-ciri: Versi terbaru dari server'),
    ); // data dari server, bukan daftar
    expect(teks, contains('ID laporan: #1 (Temuin)'));
    expect(find.text('Ringkasan laporan disalin'), findsOneWidget);
  });

  testWidgets('Mengetuk banner membuka Detail Pengumuman', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(buatApp(buatServerPalsu(), pengumuman: PengumumanTetap()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pos barang temuan pindah'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Pengumuman'), findsOneWidget);
    expect(find.text('Pos barang temuan pindah'), findsOneWidget);
    expect(find.text('Kini di lobi Gedung Kuliah Umum'), findsOneWidget);
    expect(find.text('1 Oktober 2026, 00.00'), findsOneWidget);
  });

  testWidgets('Detail Pengumuman menampilkan waktu relatif', (tester) async {
    ukuranHp(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanDetailPengumuman(
          pengumuman: Pengumuman(
            judul: 'Jadwal layanan akademik',
            isi: 'Senin sampai Jumat, 08.00 sampai 15.00.',
            dibuat: DateTime(2026, 10, 1, 8),
          ),
          sekarang: DateTime(2026, 10, 4, 8),
        ),
      ),
    );

    expect(find.text('Jadwal layanan akademik'), findsOneWidget);
    expect(find.text('1 Oktober 2026, 08.00'), findsOneWidget);
    expect(find.text('3 hari lalu'), findsOneWidget);
  });

  group('Buku Telepon: logika', () {
    Barang laporan(int id, String pelapor, String kontak) => Barang(
      id: id,
      nama: 'Barang $id',
      jenis: 'Hilang',
      kategori: 'Lainnya',
      lokasi: 'GKU',
      tanggal: DateTime(2026, 10, 1),
      pelapor: pelapor,
      kontak: kontak,
    );

    test('hanya pelapor bermomor HP yang masuk, terurut abjad', () {
      final hasil = bukuTelepon([
        laporan(1, 'Tiara', '0821-0000-4444'),
        laporan(2, 'Salsa', ''),
        laporan(3, 'Dimas', '0813-0000-2222'),
      ]);
      expect(hasil.map((k) => k.nama), ['Dimas', 'Tiara']);
    });

    test('nomor yang sama dengan penulisan berbeda digabung jadi satu kontak', () {
      final hasil = bukuTelepon([
        laporan(1, 'Rafi', '0812-0000-1111'),
        laporan(2, 'Rafi', '081200001111'),
      ]);
      expect(hasil, hasLength(1));
      expect(hasil.single.nomor, '081200001111');
      expect(hasil.single.laporan.map((b) => b.id), [1, 2]);
    });

    test('formatNomor, inisial, dan cocokDengan', () {
      expect(formatNomor('081200001111'), '0812-0000-1111');
      expect(formatNomor('112'), '112');
      final k = bukuTelepon([laporan(1, 'Petugas Perpustakaan', '0857-0000-3333')]).single;
      expect(k.inisial, 'PP');
      expect(k.cocokDengan('perpus'), isTrue);
      expect(k.cocokDengan('0857-0000'), isTrue);
      expect(k.cocokDengan('zzz'), isFalse);
    });
  });

  group('Buku Telepon: tampilan', () {
    Future<void> bukaTabKontak(WidgetTester tester) async {
      ukuranHp(tester);
      await tester.pumpWidget(buatApp(buatServerPalsu()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kontak'));
      await tester.pumpAndSettle();
    }

    testWidgets('menampilkan nama dan nomor telepon dalam bentuk daftar', (tester) async {
      await bukaTabKontak(tester);

      expect(find.text('Buku Telepon'), findsOneWidget);
      expect(find.text('4 kontak'), findsOneWidget);
      expect(find.text('Rafi'), findsOneWidget);
      expect(find.text('0812-0000-1111'), findsOneWidget);
      expect(find.text('Dimas'), findsOneWidget);
      expect(find.text('0813-0000-2222'), findsOneWidget);
      expect(find.text('Nadia'), findsOneWidget);
      expect(find.text('Tiara'), findsOneWidget);
      expect(find.text('Salsa'), findsNothing); // pelapor tanpa nomor HP tidak masuk
    });

    testWidgets('mengetuk kontak membuka detail beserta laporannya', (tester) async {
      await bukaTabKontak(tester);

      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Kontak'), findsOneWidget);
      expect(find.text('Rafi'), findsOneWidget);
      expect(find.text('0812-0000-1111'), findsOneWidget);
      expect(find.text('Laporan oleh Rafi'), findsOneWidget);
      expect(find.text('Dompet kulit cokelat'), findsOneWidget);
    });

    testWidgets('mengetuk laporan di detail kontak membuka Detail Laporan', (tester) async {
      await bukaTabKontak(tester);

      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dompet kulit cokelat'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Laporan'), findsOneWidget);
      expect(find.text('Versi terbaru dari server'), findsOneWidget);
    });

    testWidgets('Salin nomor menyalin angka ke clipboard', (tester) async {
      final salinan = pantauClipboard(tester);
      await bukaTabKontak(tester);

      await tester.tap(find.text('Rafi'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Salin nomor'));
      await tester.pump();

      expect(salinan.single, '081200001111');
      expect(find.text('Nomor disalin'), findsOneWidget);
    });

    testWidgets('pencarian menyaring berdasarkan nama dan nomor', (tester) async {
      await bukaTabKontak(tester);

      await tester.enterText(find.byType(TextField), 'dim');
      await tester.pumpAndSettle();
      expect(find.text('Dimas'), findsOneWidget);
      expect(find.text('Rafi'), findsNothing);
      expect(find.text('1 kontak'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '0857');
      await tester.pumpAndSettle();
      expect(find.text('Nadia'), findsOneWidget);
      expect(find.text('Dimas'), findsNothing);
    });

    testWidgets('pencarian tanpa hasil menampilkan pesan', (tester) async {
      await bukaTabKontak(tester);

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();

      expect(find.textContaining('Tidak ada kontak'), findsOneWidget);
    });
  });
}
