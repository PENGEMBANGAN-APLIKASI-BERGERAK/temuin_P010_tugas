import 'package:flutter/material.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'kartu_barang.dart';
import 'ringkasan.dart';
import 'salin.dart';
import 'tema.dart';

/// Halaman detail: menampilkan data awal dari daftar, lalu mengambil versi terbaru dari server.
class HalamanDetail extends StatefulWidget {
  const HalamanDetail({super.key, required this.barangAwal, required this.service});

  final Barang barangAwal;
  final BarangService service;

  @override
  State<HalamanDetail> createState() => _HalamanDetailState();
}

class _HalamanDetailState extends State<HalamanDetail> {
  late Future<Barang> _future = widget.service.ambilSatu(widget.barangAwal.id);

  Future<void> _segarkan() async {
    final future = widget.service.ambilSatu(widget.barangAwal.id);
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // error ditampilkan oleh FutureBuilder
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Barang>(
      future: _future,
      builder: (context, snapshot) {
        final memuat = snapshot.connectionState != ConnectionState.done;
        final error = snapshot.error;

        if (error is ApiException && error.statusCode == 404) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Laporan')),
            body: _Kosong(pesan: error.pesan),
          );
        }
        // selama memuat (atau gagal), tampilkan data awal dari daftar
        final barang = snapshot.data ?? widget.barangAwal;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Laporan'),
            actions: [
              // Inovasi: salin ringkasan laporan sebagai teks siap bagikan
              IconButton(
                tooltip: 'Salin ringkasan',
                icon: const Icon(Icons.copy_all_outlined),
                onPressed: () => salinKeClipboard(
                  context,
                  ringkasanLaporan(barang, tanggal: formatTanggal(barang.tanggal)),
                  'Ringkasan laporan disalin',
                ),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _segarkan,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (memuat) const LinearProgressIndicator(),
                if (error != null)
                  MaterialBanner(
                    content: Text('Menampilkan data tersimpan. $error'),
                    actions: [TextButton(onPressed: _segarkan, child: const Text('Coba lagi'))],
                  ),
                _IsiDetail(barang: barang),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IsiDetail extends StatelessWidget {
  const _IsiDetail({required this.barang});

  final Barang barang;

  @override
  Widget build(BuildContext context) {
    final hilang = barang.jenis == 'Hilang';
    final skema = Theme.of(context).colorScheme;
    final status = Theme.of(context).extension<WarnaStatus>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Hero(
          tag: 'ikon-${barang.id}',
          child: Container(
            height: 160,
            decoration: BoxDecoration(
              color: skema.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(ikonKategori(barang.kategori), size: 72, color: skema.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            Chip(
              avatar: Icon(
                hilang ? Icons.search_off : Icons.check_circle_outline,
                size: 18,
                color: hilang ? status.hilang : status.ditemukan,
              ),
              label: Text(barang.jenis),
            ),
            Chip(label: Text(barang.kategori)),
            if (barang.selesai)
              Chip(
                avatar: Icon(Icons.verified, size: 18, color: status.selesai),
                label: const Text('Sudah kembali'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          barang.nama,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _BarisInfo(ikon: Icons.place_outlined, label: 'Lokasi', isi: barang.lokasi),
        _BarisInfo(ikon: Icons.event, label: 'Tanggal', isi: formatTanggal(barang.tanggal)),
        _BarisInfo(ikon: Icons.person_outline, label: 'Pelapor', isi: barang.pelapor),
        _BarisInfo(ikon: Icons.tag, label: 'ID', isi: '#${barang.id}'),
        const Divider(height: 32),
        const Text('Deskripsi', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(barang.deskripsi.isEmpty ? '-' : barang.deskripsi),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => salinKeClipboard(context, '#${barang.id}', 'ID #${barang.id} disalin'),
          icon: const Icon(Icons.copy),
          label: const Text('Salin ID'),
        ),
        const SizedBox(height: 8),
        if (barang.kontak.isNotEmpty && !barang.selesai)
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Hubungi ${barang.pelapor}: ${barang.kontak}')),
              );
            },
            icon: const Icon(Icons.phone),
            label: const Text('Hubungi pelapor'),
          ),
      ],
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.pesan});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 64),
            const SizedBox(height: 16),
            Text(pesan, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali ke daftar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  const _BarisInfo({required this.ikon, required this.label, required this.isi});

  final IconData ikon;
  final String label;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(ikon, size: 20),
          const SizedBox(width: 8),
          SizedBox(width: 72, child: Text(label)),
          Expanded(
            child: Text(isi, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
