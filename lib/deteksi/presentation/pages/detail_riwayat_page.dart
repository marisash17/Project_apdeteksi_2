import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../domain/usecases/forward_chaining.dart';

const _kHijau = Color(0xFF2E8B3D);
const _kMerah = Color(0xFFB3202A);
const _kOranye = Color(0xFFF5A524);

/// Kunci = nama kolom di database, nilai = nama yang ditampilkan.
const _namaApd = {
  'apron': 'Apron',
  'sepatu': 'Sepatu',
  'kacamata': 'Kacamata',
  'sarung_tangan': 'Sarung tangan',
  'helm_las': 'Helm las',
};

/// Kacamata dan helm las saling menggantikan.
const _pengganti = {'kacamata', 'helm_las'};

/// Detail satu baris riwayat dari API (hasil GET /deteksi).
class DetailRiwayatPage extends StatelessWidget {
  const DetailRiwayatPage({super.key, required this.data});

  final Map<String, dynamic> data;

  String _waktu() {
    final d = DateTime.parse(data['waktu'] as String).toLocal();
    String dua(int v) => v.toString().padLeft(2, '0');
    return '${dua(d.day)}/${dua(d.month)}/${d.year}  '
        '${dua(d.hour)}:${dua(d.minute)}:${dua(d.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final terdeteksi = {
      for (final id in _namaApd.keys)
        if (data[id] == true) id,
    };
    final adaPengganti = terdeteksi.any(_pengganti.contains);

    // Aturan yang sama dengan halaman Hasil Deteksi.
    final hasil = forwardChain({
      ...terdeteksi,
      if (adaPengganti) ..._pengganti,
    });
    final warna = switch (hasil.status) {
      StatusApd.lengkap => _kHijau,
      StatusApd.peringatan => _kOranye,
      StatusApd.bahaya => _kMerah,
    };

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.navy,
        title: const Text('Detail Riwayat'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Kartu(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.verified_user_rounded, color: warna),
                  title: Text(
                    'Status: ${hasil.status.label}',
                    style: TextStyle(color: warna, fontWeight: FontWeight.w800),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(_waktu()),
                ),
                ListTile(
                  leading: const Icon(Icons.place_rounded),
                  title: Text('${data['lokasi']}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _Kartu(
            child: Column(
              children: [
                for (final apd in _namaApd.entries)
                  _barisApd(
                    apd.value,
                    ada: terdeteksi.contains(apd.key),
                    digantikan: adaPengganti && _pengganti.contains(apd.key),
                  ),
              ],
            ),
          ),
          if (hasil.kurang.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Kartu(
              child: Column(
                children: [
                  for (final k in hasil.kurang)
                    ListTile(
                      leading: Icon(Icons.info_outline_rounded, color: warna),
                      title: Text('${kRekomendasi[k]}'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barisApd(String nama, {required bool ada, required bool digantikan}) {
    final terpenuhi = ada || digantikan;
    final warna = terpenuhi ? _kHijau : _kMerah;
    final label = ada
        ? 'Terdeteksi'
        : digantikan
        ? 'Tidak wajib'
        : 'Tidak terdeteksi';

    return ListTile(
      leading: Icon(
        terpenuhi ? Icons.check_circle_rounded : Icons.cancel_rounded,
        color: warna,
      ),
      title: Text(nama),
      trailing: Text(
        label,
        style: TextStyle(color: warna, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
