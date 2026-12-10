import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';

/// Ringkasan akurasi model AI (dari assets/evaluasi/evaluasi.json).
class EvaluasiPage extends StatefulWidget {
  const EvaluasiPage({super.key});

  @override
  State<EvaluasiPage> createState() => _EvaluasiPageState();
}

class _EvaluasiPageState extends State<EvaluasiPage> {
  late final Future<Map<String, dynamic>> _data = rootBundle
      .loadString('assets/evaluasi/evaluasi.json')
      .then((s) => jsonDecode(s) as Map<String, dynamic>);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.navy,
        title: const Text(
          'Akurasi Model AI',
          style: TextStyle(
            color: AppPalette.ink,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Data akurasi belum tersedia.',
                  style: TextStyle(color: AppPalette.subtitle, fontSize: 13),
                ),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.navy),
            );
          }
          return _isi(snap.data!);
        },
      ),
    );
  }

  BoxDecoration get _kartu => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.divider),
  );

  Color _warna(double v) => v >= 0.8 ? AppPalette.ok : AppPalette.amber;

  Widget _isi(Map<String, dynamic> d) {
    final apd = (d['metrik_apd'] as List).cast<Map<String, dynamic>>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu angka utama
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _kartu,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akurasi model',
                  style: TextStyle(color: AppPalette.subtitle, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  _persen(d['akurasi']),
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 34,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 10),
                Text(
                  'Diuji pada ${d['jumlah_gambar']} gambar',
                  style: const TextStyle(
                    color: AppPalette.subtitle,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Akurasi menunjukkan seberapa sering model menilai status APD '
            'dengan benar pada data uji. Hasil di lapangan dapat berbeda '
            'tergantung pencahayaan dan sudut kamera.',
            style: TextStyle(
              color: AppPalette.subtitle,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          // Kartu akurasi per APD
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: _kartu,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akurasi per APD',
                  style: TextStyle(
                    color: AppPalette.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Seberapa tepat model mengenali tiap APD',
                  style: TextStyle(color: AppPalette.subtitle, fontSize: 12),
                ),
                const SizedBox(height: 14),
                for (final m in apd)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            '${m['apd']}',
                            style: const TextStyle(
                              color: AppPalette.ink,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (m['akurasi'] as num).toDouble().clamp(
                                0.0,
                                1.0,
                              ),
                              minHeight: 8,
                              backgroundColor: const Color(0xFFEFEBE0),
                              valueColor: AlwaysStoppedAnimation(
                                _warna((m['akurasi'] as num).toDouble()),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 56,
                          child: Text(
                            _persen(m['akurasi']),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: AppPalette.ink,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _persen(dynamic v) => '${((v as num) * 100).toStringAsFixed(1)}%';
}
