import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:apdeteksi/deteksi/domain/usecases/forward_chaining.dart';
import 'package:apdeteksi/history/data/detection_record_model.dart';
import 'package:apdeteksi/history/data/history_data_source.dart';

/// Riwayat disimpan di HP. Nanti bisa diganti implementasi FastAPI.
class HistoryLocalDataSource implements HistoryDataSource {
  static const _key = 'riwayat_apd_v1';

  /// Kacamata dan helm las saling menggantikan (sama seperti halaman hasil):
  /// jika salah satunya terdeteksi, keduanya dianggap terpenuhi.
  static const _pengganti = {'kacamata', 'helm_las'};

  @override
  Future<List<DetectionRecordModel>> fetchRecords() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? const [])
        .map(
          (s) => DetectionRecordModel.fromMap(
            jsonDecode(s) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteRecord(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? <String>[];
    list.removeWhere(
      (s) => (jsonDecode(s) as Map<String, dynamic>)['id'] == id,
    );
    await prefs.setStringList(_key, list);
  }

  /// Simpan satu pemeriksaan. [terdeteksi] = id APD yang terdeteksi.
  Future<void> add(
    Set<String> terdeteksi,
    String tempat,
    DateTime waktu,
  ) async {
    final fakta = {...terdeteksi};
    if (fakta.any(_pengganti.contains)) fakta.addAll(_pengganti);

    final hasil = forwardChain(fakta);

    // Total APD wajib: kacamata/helm las dihitung satu.
    final totalWajib = kNamaApd.length - 1;
    final namaKurang = <String>[
      for (final k in hasil.kurang)
        if (!_pengganti.contains(k)) kNamaApd[k]!,
      if (_pengganti.every(hasil.kurang.contains)) 'Kacamata atau Helm las',
    ];
    final detail = namaKurang.isEmpty
        ? '$totalWajib dari $totalWajib APD wajib terdeteksi'
        : '${namaKurang.join(', ')} tidak terdeteksi';

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? <String>[];
    list.add(
      jsonEncode({
        'id': waktu.microsecondsSinceEpoch.toString(),
        'detected_at': waktu.toIso8601String(),
        'is_complete': hasil.status == StatusApd.lengkap,
        'place': tempat,
        'detail': detail,
        'status': hasil.status.label,
        'missing': hasil.kurang,
      }),
    );
    await prefs.setStringList(_key, list);
  }
}
