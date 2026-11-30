import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'barang_service.dart';
import 'draf.dart';
import 'firebase_options.dart';
import 'halaman_utama.dart';
import 'pengumuman.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SumberPengumuman? pengumuman;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    pengumuman = PengumumanFirestore();
  } catch (e) {
    debugPrint('Firebase tidak aktif: $e');
    pengumuman = PengumumanContoh();
  }

  runApp(
    TemuinApp(service: BarangService(), penyimpananDraf: DrafSqlite(), pengumuman: pengumuman),
  );
}

class TemuinApp extends StatelessWidget {
  const TemuinApp({
    super.key,
    required this.service,
    required this.penyimpananDraf,
    this.pengumuman,
  });

  final BarangService service;
  final PenyimpananDraf penyimpananDraf;
  final SumberPengumuman? pengumuman; // null = Firebase belum dikonfigurasi

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Temuin',
      debugShowCheckedModeBanner: false,
      theme: buatTema(Brightness.light),
      darkTheme: buatTema(Brightness.dark),
      themeMode: ThemeMode.system,
      home: HalamanUtama(
        service: service,
        penyimpananDraf: penyimpananDraf,
        pengumuman: pengumuman,
      ),
    );
  }
}
