import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';

/// Menampilkan hasil evaluasi dari Python (assets/evaluasi/evaluasi.json).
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
      appBar: AppBar(title: const Text('Evaluasi Model'), backgroundColor: AppColors.cream),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Belum ada data evaluasi. Jalankan tools/ekspor_evaluasi.py.'),
              ),
            );
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return _isi(snap.data!);
        },
      ),
    );
  }

  Widget _isi(Map<String, dynamic> d) {
    final labels = (d['label_status'] as List).cast<String>();
    final cm = (d['confusion_matrix'] as List).map((r) => (r as List).cast<int>()).toList();
    final sebaran = (d['penyebaran'] as Map<String, dynamic>);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Data ${d['split']}: ${d['jumlah_gambar']} gambar • akurasi status ${_persen(d['akurasi'])}'
            ' • macro-F1 ${_persen(d['macro_f1'])}'),
        _judul('Penyebaran data: status (label asli)'),
        _bar(sebaran['status'] as Map<String, dynamic>),
        _judul('Penyebaran data: gambar per APD'),
        _bar(sebaran['apd'] as Map<String, dynamic>),
        _judul('Confusion matrix (baris = asli, kolom = prediksi)'),
        _tabel([
          ['', ...labels],
          for (var i = 0; i < labels.length; i++) [labels[i], ...cm[i].map((v) => '$v')],
        ]),
        _judul('Tabel akurasi per status'),
        _tabel([
          ['Status', 'Presisi', 'Recall', 'F1', 'Jumlah'],
          for (final m in d['metrik_status'] as List)
            [m['kelas'], _persen(m['precision']), _persen(m['recall']), _persen(m['f1']), '${m['support']}'],
        ]),
        _judul('Tabel akurasi per APD'),
        _tabel([
          ['APD', 'Akurasi', 'Presisi', 'Recall', 'F1'],
          for (final m in d['metrik_apd'] as List)
            [m['apd'], _persen(m['akurasi']), _persen(m['precision']), _persen(m['recall']), _persen(m['f1'])],
        ]),
      ],
    );
  }

  String _persen(dynamic v) => '${((v as num) * 100).toStringAsFixed(1)}%';

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
      );

  Widget _bar(Map<String, dynamic> data) {
    final maks = data.values.fold<num>(1, (a, b) => (b as num) > a ? b : a);
    return Column(
      children: [
        for (final e in data.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 100, child: Text(e.key, style: const TextStyle(fontSize: 12))),
              Expanded(child: LinearProgressIndicator(value: (e.value as num) / maks, minHeight: 10)),
              SizedBox(width: 48, child: Text('${e.value}', textAlign: TextAlign.right)),
            ]),
          ),
      ],
    );
  }

  Widget _tabel(List<List<dynamic>> rows) => Table(
        border: TableBorder.all(color: AppColors.divider),
        children: [
          for (final r in rows)
            TableRow(children: [
              for (final c in r)
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text('$c', style: const TextStyle(fontSize: 10.5)),
                ),
            ]),
        ],
      );
}
