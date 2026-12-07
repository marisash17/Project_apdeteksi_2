import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/evaluasi/evaluasi_page.dart';
import 'package:apdeteksi/core/widgets/async_value_view.dart';
import 'package:apdeteksi/statistik/domain/statistics_summary.dart';
import 'package:apdeteksi/statistik/presentation/statistics_providers.dart';
import 'package:apdeteksi/statistik/presentation/missed_ppe_card.dart';
import 'package:apdeteksi/statistik/presentation/range_selector.dart';
import 'package:apdeteksi/statistik/presentation/score_chart_card.dart';

class StatisticsPage extends ConsumerWidget {
  const StatisticsPage({super.key});

  String _periodText(StatisticsRange r) => switch (r) {
        StatisticsRange.week => '7 hari terakhir',
        StatisticsRange.month => '30 hari terakhir',
        StatisticsRange.year => '365 hari terakhir',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(statisticsRangeProvider);
    final stats = ref.watch(statisticsProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistik',
              style: TextStyle(
                color: AppPalette.ink,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Tren kepatuhan penggunaan APD',
              style: TextStyle(color: AppPalette.subtitle, fontSize: 13),
            ),
            const SizedBox(height: 18),
            // Tombol ke halaman evaluasi, dibuat selebar layar seperti kartu.
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EvaluasiPage()),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navy,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.divider),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.navy.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.analytics_outlined, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Evaluasi model AI',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 24),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            RangeSelector(
              selected: range,
              onChanged: (r) =>
                  ref.read(statisticsRangeProvider.notifier).set(r),
            ),
            const SizedBox(height: 16),
            AsyncValueView<StatisticsSummary>(
              value: stats,
              onRetry: () => ref.invalidate(statisticsProvider),
              builder: (data) => Column(
                children: [
                  ScoreChartCard(data: data, range: range),
                  const SizedBox(height: 16),
                  MissedPpeCard(data: data, periodText: _periodText(range)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}