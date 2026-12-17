import 'package:apdeteksi/deteksi/domain/usecases/forward_chaining.dart';
import 'package:apdeteksi/history/data/history_data_source.dart';
import 'package:apdeteksi/history/domain/detection_record.dart';
import '../domain/statistics_summary.dart';
import 'statistics_model.dart';

abstract class StatisticsDataSource {
  Future<StatisticsModel> fetchStatistics(StatisticsRange range);
}

/// Statistik dihitung dari riwayat. Skor = persen pemeriksaan berstatus LENGKAP.
class StatisticsLocalDataSource implements StatisticsDataSource {
  StatisticsLocalDataSource(this._history);
  final HistoryDataSource _history;

  @override
  Future<StatisticsModel> fetchStatistics(StatisticsRange range) async {
    final semua = await _history.fetchRecords();
    final n = DateTime.now();
    final besok = DateTime(n.year, n.month, n.day + 1);
    DateTime mundur(int hari) =>
        DateTime(besok.year, besok.month, besok.day - hari);
    List<DetectionRecord> antara(DateTime a, DateTime b) => semua
        .where((r) => !r.detectedAt.isBefore(a) && r.detectedAt.isBefore(b))
        .toList();
    double skor(List<DetectionRecord> d) =>
        d.isEmpty ? 0 : d.where((r) => r.isComplete).length / d.length;

    final (hari, kolom) = switch (range) {
      StatisticsRange.week => (7, 7),
      StatisticsRange.month => (30, 4),
      StatisticsRange.year => (365, 12),
    };
    const namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

    final batang = <Map<String, dynamic>>[];
    for (var i = 0; i < kolom; i++) {
      final awal = mundur(hari - (i * hari ~/ kolom));
      final akhir = mundur(hari - ((i + 1) * hari ~/ kolom));
      final label = switch (range) {
        StatisticsRange.week => namaHari[awal.weekday - 1],
        StatisticsRange.month => 'M${i + 1}',
        StatisticsRange.year => '${awal.month}',
      };
      batang.add({'label': label, 'value': skor(antara(awal, akhir))});
    }

    final kini = antara(mundur(hari), besok);
    final lalu = antara(mundur(hari * 2), mundur(hari));
    final kurang = [
      for (final e in kNamaApd.entries)
        {
          'name': e.value,
          'count': kini.where((r) => r.missing.contains(e.key)).length,
        },
    ]..sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));

    return StatisticsModel.fromMap({
      'average_score': (skor(kini) * 100).round(),
      'trend_percent': lalu.isEmpty
          ? 0
          : ((skor(kini) - skor(lalu)) * 100).round(),
      'scores': batang,
      'missed': kurang,
    });
  }
}
