import 'package:apdeteksi/history/data/history_data_source.dart';
import 'package:apdeteksi/laporan/domain/report.dart';
import 'package:apdeteksi/laporan/data/report_model.dart';

abstract class ReportDataSource {
  Future<ReportModel> fetchReport(ReportRange range);
  Future<bool> exportReport(ExportType type, ReportRange range);
  Future<Report> fetchReportBetween(DateTime start, DateTime end);
}

/// Laporan direkap dari riwayat.
class ReportLocalDataSource implements ReportDataSource {
  ReportLocalDataSource(this._history);
  final HistoryDataSource _history;

  @override
  Future<ReportModel> fetchReport(ReportRange range) async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final span = switch (range) {
      ReportRange.daily => 0,
      ReportRange.week => 6,
      ReportRange.month => 29,
    };
    return fetchReportBetween(
      DateTime(today.year, today.month, today.day - span),
      today,
    );
  }

  /// Rekap riwayat dari tanggal [from] sampai [to] (keduanya ikut dihitung).
  /// Dipakai juga oleh filter tanggal bebas di halaman Laporan.
  @override
  Future<ReportModel> fetchReportBetween(DateTime from, DateTime to) async {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    final endExclusive = DateTime(end.year, end.month, end.day + 1);

    final data = (await _history.fetchRecords())
        .where(
          (r) =>
              !r.detectedAt.isBefore(start) &&
              r.detectedAt.isBefore(endExclusive),
        )
        .toList();

    final perHari = <DateTime, List<bool>>{};
    for (final r in data) {
      final d = DateTime(r.detectedAt.year, r.detectedAt.month, r.detectedAt.day);
      perHari.putIfAbsent(d, () => []).add(r.isComplete);
    }
    final hari = perHari.keys.toList()..sort((a, b) => b.compareTo(a));

    return ReportModel.fromMap({
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'total': data.length,
      'complete': data.where((r) => r.isComplete).length,
      'rows': [
        for (final d in hari)
          {
            'date': d.toIso8601String(),
            'checked': perHari[d]!.length,
            'complete': perHari[d]!.where((c) => c).length,
          },
      ],
    });
  }

  /// Ekspor ditangani oleh ReportExporter (lihat report_exporter.dart),
  /// karena butuh data laporan yang sedang tampil.
  @override
  Future<bool> exportReport(ExportType type, ReportRange range) async => false;
}