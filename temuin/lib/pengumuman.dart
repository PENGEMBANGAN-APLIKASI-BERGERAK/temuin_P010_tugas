import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'waktu.dart';

class Pengumuman {
  const Pengumuman({required this.judul, required this.isi, required this.dibuat});

  final String judul;
  final String isi;
  final DateTime dibuat;

  factory Pengumuman.fromFirestore(Map<String, dynamic> data) => Pengumuman(
    judul: data['judul'] as String? ?? '',
    isi: data['isi'] as String? ?? '',
    dibuat: (data['dibuat'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );
}

/// Sumber pengumuman kampus. Aplikasi memakai Firestore, test memakai data tetap.
abstract class SumberPengumuman {
  Stream<List<Pengumuman>> pantau();
}

class PengumumanFirestore implements SumberPengumuman {
  @override
  Stream<List<Pengumuman>> pantau() {
    return FirebaseFirestore.instance
        .collection('pengumuman')
        .where('aktif', isEqualTo: true)
        .orderBy('dibuat', descending: true)
        .limit(3)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => Pengumuman.fromFirestore(doc.data())).toList());
  }
}

class PengumumanContoh implements SumberPengumuman {
  @override
  Stream<List<Pengumuman>> pantau() => Stream.value([
    Pengumuman(
      judul: 'Pos barang temuan pindah',
      isi: 'Mulai 1 Oktober, pos barang temuan berada di lobi Gedung Kuliah Umum.',
      dibuat: DateTime(2026, 10, 1, 8, 0),
    ),
    Pengumuman(
      judul: 'Jam layanan pos keamanan',
      isi: 'Senin sampai Jumat pukul 07.00 sampai 21.00, Sabtu pukul 08.00 sampai 15.00.',
      dibuat: DateTime(2026, 10, 5, 9, 0),
    ),
    Pengumuman(
      judul: 'Barang temuan dibersihkan tiap bulan',
      isi: 'Barang yang tidak diambil dalam 30 hari akan diserahkan ke bagian umum.',
      dibuat: DateTime(2026, 10, 12, 10, 0),
    ),
  ]);
}

/// Halaman detail satu pengumuman: judul, isi lengkap, dan tanggal.
class HalamanDetailPengumuman extends StatelessWidget {
  const HalamanDetailPengumuman({super.key, required this.pengumuman, this.sekarang});

  final Pengumuman pengumuman;

  /// Waktu acuan untuk "x hari lalu". Kosong = waktu saat ini; diisi saat test agar hasilnya tetap.
  final DateTime? sekarang;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final tema = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pengumuman')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: skema.secondaryContainer,
                child: Icon(Icons.campaign_outlined, color: skema.onSecondaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  pengumuman.judul,
                  style: tema.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              const Icon(Icons.event, size: 18),
              Text(formatTanggalWaktu(pengumuman.dibuat)),
              // Inovasi: waktu relatif di samping tanggal lengkap
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(waktuRelatif(pengumuman.dibuat, sekarang ?? DateTime.now())),
              ),
            ],
          ),
          const Divider(height: 32),
          Text(pengumuman.isi.isEmpty ? '-' : pengumuman.isi, style: tema.bodyLarge),
        ],
      ),
    );
  }
}
