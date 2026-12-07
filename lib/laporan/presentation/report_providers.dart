import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/history/presentation/history_providers.dart';
import 'package:apdeteksi/laporan/data/report_data_source.dart';
import 'package:apdeteksi/laporan/data/report_repository_impl.dart';
import 'package:apdeteksi/laporan/domain/report.dart';
import 'package:apdeteksi/laporan/domain/report_repository.dart';
import 'package:apdeteksi/laporan/domain/get_report.dart';

// ---- Dependency injection ----
final reportLocalDataSourceProvider = Provider<ReportLocalDataSource>((ref) {
  ref.watch(historyRecordsProvider); // hitung ulang saat riwayat berubah
  return ReportLocalDataSource(ref.watch(historyDataSourceProvider));
});

/// Satu-satunya titik pemilihan sumber data laporan.
/// Saat BE sudah siap, ganti isinya ke ReportRemoteDataSource, misalnya:
///   (ref) => ReportRemoteDataSource(ref.watch(dioProvider)),
final reportDataSourceProvider = Provider<ReportDataSource>(
  (ref) => ref.watch(reportLocalDataSourceProvider),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepositoryImpl(ref.watch(reportDataSourceProvider)),
);

final getReportUseCaseProvider = Provider<GetReport>(
  (ref) => GetReport(ref.watch(reportRepositoryProvider)),
);

// ---- UI state ----
class ReportRangeNotifier extends Notifier<ReportRange> {
  @override
  ReportRange build() => ReportRange.daily;

  void set(ReportRange range) => state = range;
}

final reportRangeProvider =
    NotifierProvider<ReportRangeNotifier, ReportRange>(ReportRangeNotifier.new);

/// Rentang tanggal bebas dari ikon kalender. Jika terisi, menggantikan
/// pilihan Harian / 7 Hari / 30 Hari.
class ReportCustomRangeNotifier extends Notifier<DateTimeRange?> {
  @override
  DateTimeRange? build() => null;

  void set(DateTimeRange? range) => state = range;
}

final reportCustomRangeProvider =
    NotifierProvider<ReportCustomRangeNotifier, DateTimeRange?>(
      ReportCustomRangeNotifier.new,
    );

// ---- Data ----
final reportProvider = FutureProvider<Report>((ref) {
  final custom = ref.watch(reportCustomRangeProvider);
  if (custom != null) {
    // Lewat interface ReportDataSource, bukan kelas lokal secara langsung.
    return ref
        .watch(reportDataSourceProvider)
        .fetchReportBetween(custom.start, custom.end);
  }
  final range = ref.watch(reportRangeProvider);
  return ref.watch(getReportUseCaseProvider)(range);
});