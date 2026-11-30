import 'package:flutter/material.dart';

import 'barang.dart';
import 'barang_service.dart';
import 'buku_telepon.dart';
import 'halaman_detail.dart';
import 'kartu_barang.dart';
import 'salin.dart';

/// Tab Buku Telepon: daftar nama dan nomor telepon pelapor, terurut abjad dan bisa dicari.
/// Ketuk satu baris untuk melihat detail kontaknya.
class HalamanKontak extends StatefulWidget {
  const HalamanKontak({
    super.key,
    required this.futureDaftar,
    required this.onMuatUlang,
    required this.service,
  });

  final Future<List<Barang>> futureDaftar;
  final VoidCallback onMuatUlang;
  final BarangService service;

  @override
  State<HalamanKontak> createState() => _HalamanKontakState();
}

class _HalamanKontakState extends State<HalamanKontak> {
  final _cariController = TextEditingController();
  String _kueri = '';

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  void _bukaDetail(KontakPelapor kontak) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanDetailKontak(kontak: kontak, service: widget.service),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buku Telepon')),
      body: FutureBuilder<List<Barang>>(
        future: widget.futureDaftar,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _PesanTengah(
              ikon: Icons.cloud_off,
              pesan: 'Kontak gagal dimuat.',
              aksi: FilledButton(onPressed: widget.onMuatUlang, child: const Text('Coba lagi')),
            );
          }

          final semua = bukuTelepon(snapshot.data!);
          final tampil = semua.where((k) => k.cocokDengan(_kueri)).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _cariController,
                  onChanged: (nilai) => setState(() => _kueri = nilai),
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau nomor',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _kueri.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariController.clear();
                              setState(() => _kueri = '');
                            },
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${tampil.length} kontak',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
              Expanded(
                child: tampil.isEmpty
                    ? _PesanTengah(
                        ikon: Icons.search_off,
                        pesan: semua.isEmpty
                            ? 'Belum ada pelapor yang mencantumkan nomor HP.'
                            : 'Tidak ada kontak yang cocok dengan "$_kueri".',
                      )
                    : RefreshIndicator(
                        onRefresh: () async => widget.onMuatUlang(),
                        child: ListView.builder(
                          itemCount: tampil.length,
                          itemBuilder: (context, i) {
                            final k = tampil[i];
                            return ListTile(
                              leading: Hero(
                                tag: 'kontak-${k.nomor}', // pasangan Hero ada di detail kontak
                                child: CircleAvatar(child: Text(k.inisial)),
                              ),
                              title: Text(k.nama),
                              subtitle: Text(formatNomor(k.nomor)),
                              trailing: Text(
                                '${k.laporan.length} laporan',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              onTap: () => _bukaDetail(k),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Detail satu kontak: nama, nomor (bisa disalin), dan semua laporan yang dibuat kontak ini.
class HalamanDetailKontak extends StatelessWidget {
  const HalamanDetailKontak({super.key, required this.kontak, required this.service});

  final KontakPelapor kontak;
  final BarangService service;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kontak')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Hero(
              tag: 'kontak-${kontak.nomor}',
              child: CircleAvatar(
                radius: 48,
                child: Text(kontak.inisial, style: const TextStyle(fontSize: 32)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(kontak.nama, textAlign: TextAlign.center, style: tema.headlineSmall),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.phone_outlined),
            title: Text('Nomor telepon', style: tema.bodySmall),
            subtitle: Text(formatNomor(kontak.nomor), style: tema.bodyLarge),
            trailing: IconButton(
              tooltip: 'Salin nomor',
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => salinKeClipboard(context, kontak.nomor, 'Nomor disalin'),
            ),
          ),
          const Divider(height: 32),
          Text('Laporan oleh ${kontak.nama}', style: tema.titleMedium),
          const SizedBox(height: 8),
          for (final b in kontak.laporan)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(ikonKategori(b.kategori)),
              title: Text(b.nama),
              subtitle: Text('${b.jenis} · ${formatTanggal(b.tanggal)}'),
              trailing: const Icon(Icons.chevron_right),
              // laporan dibuka lewat detail yang sama, jadi datanya tetap diambil terbaru dari server
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HalamanDetail(barangAwal: b, service: service),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PesanTengah extends StatelessWidget {
  const _PesanTengah({required this.ikon, required this.pesan, this.aksi});

  final IconData ikon;
  final String pesan;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 48),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center),
            if (aksi != null) ...[const SizedBox(height: 16), aksi!],
          ],
        ),
      ),
    );
  }
}
