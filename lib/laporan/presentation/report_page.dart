import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/core/utils/date_formatter.dart';
import 'package:apdeteksi/core/widgets/async_value_view.dart';
import 'package:apdeteksi/laporan/domain/report.dart';
import 'package:apdeteksi/laporan/presentation/report_providers.dart';
import 'package:apdeteksi/laporan/presentation/report_exporter.dart';
import 'package:apdeteksi/laporan/presentation/export_button.dart';
import 'package:apdeteksi/laporan/presentation/range_chip.dart';
import 'package:apdeteksi/laporan/presentation/recap_table.dart';
import 'package:apdeteksi/laporan/presentation/summary_card.dart';
import 'package:apdeteksi/laporan/presentation/week_picker.dart';

const _bulanSingkat = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _singkat(DateTime d) => '${d.day} ${_bulanSingkat[d.month - 1]}';

/// Jenis periode yang bisa dipilih lewat ikon kalender.
enum _Mode { harian, mingguan, bulanan }

class ReportPage extends ConsumerWidget {
  const ReportPage({super.key});

  /// Pilih periode tertentu lewat ikon kalender:
  /// - Harian   : satu tanggal.
  /// - Mingguan : pilih tanggal awal dan tanggal akhir bebas.
  /// - Bulanan  : pilih bulan dan tahun.
  /// Hasilnya disimpan sebagai rentang tanggal ke provider yang sudah ada.
  /// Batas akhir tidak pernah melewati hari ini.
  Future<void> _pickPeriod(BuildContext context, WidgetRef ref) async {
    final mode = await _pilihMode(context);
    if (mode == null || !context.mounted) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start0 = ref.read(reportCustomRangeProvider)?.start ?? today;
    final initial = start0.isAfter(today) ? today : start0;

    DateTimeRange? result;

    if (mode == _Mode.harian) {
      final d = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2020),
        lastDate: today,
        helpText: 'Pilih tanggal',
      );
      if (d != null) {
        final day = DateTime(d.year, d.month, d.day);
        result = DateTimeRange(start: day, end: day);
      }
    } else if (mode == _Mode.mingguan) {
      result = await showWeekPicker(
        context: context,
        initial: initial,
        today: today,
        firstDate: DateTime(2020),
      );
    } else {
      final m = await showDialog<DateTime>(
        context: context,
        builder: (_) => _MonthPickerDialog(
          initial: initial,
          firstYear: 2020,
          today: today,
        ),
      );
      if (m != null) {
        final awal = DateTime(m.year, m.month, 1);
        var akhir = DateTime(m.year, m.month + 1, 0);
        if (akhir.isAfter(today)) akhir = today;
        result = DateTimeRange(start: awal, end: akhir);
      }
    }

    if (result != null) {
      ref.read(reportCustomRangeProvider.notifier).set(result);
    }
  }

  Future<_Mode?> _pilihMode(BuildContext context) {
    return showModalBottomSheet<_Mode>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Pilih periode',
                  style: TextStyle(
                    color: AppPalette.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              _ModeTile(
                icon: Icons.today_outlined,
                title: 'Harian',
                subtitle: 'Pilih satu tanggal',
                onTap: () => Navigator.of(ctx).pop(_Mode.harian),
              ),
              _ModeTile(
                icon: Icons.date_range_outlined,
                title: 'Mingguan',
                subtitle: 'Pilih tanggal awal dan tanggal akhir',
                onTap: () => Navigator.of(ctx).pop(_Mode.mingguan),
              ),
              _ModeTile(
                icon: Icons.calendar_month_outlined,
                title: 'Bulanan',
                subtitle: 'Pilih bulan dan tahun',
                onTap: () => Navigator.of(ctx).pop(_Mode.bulanan),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    WidgetRef ref,
    ExportType type,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final report = ref.read(reportProvider).value;

    if (report == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Data laporan belum siap')),
      );
      return;
    }
    if (report.summary.total == 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak ada data pada rentang ini')),
      );
      return;
    }

    try {
      final saved = await const ReportExporter().export(type, report);
      if (saved) {
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Tersimpan di Download/APDeteksi'),
            action: SnackBarAction(
              label: 'Bagikan',
              onPressed: () => const ReportExporter().share(type, report),
            ),
          ),
        );
      }
    } catch (e, st) {
      debugPrint('Ekspor ${type.name} gagal: $e\n$st');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengekspor ${type == ExportType.csv ? 'Excel' : 'PDF'}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(reportRangeProvider);
    final custom = ref.watch(reportCustomRangeProvider);
    final report = ref.watch(reportProvider);

    final periodLabel = custom != null
        ? (custom.start == custom.end
              ? _singkat(custom.start)
              : '${_singkat(custom.start)} - ${_singkat(custom.end)}')
        : range.recapLabel;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Laporan',
                        style: TextStyle(
                          color: AppPalette.ink,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Rekapitulasi Deteksi APD',
                        style: TextStyle(
                          color: AppPalette.subtitle,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Filter periode: harian, mingguan, atau bulanan.
                InkWell(
                  onTap: () => _pickPeriod(context, ref),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: custom != null
                            ? AppColors.navy
                            : AppColors.divider,
                        width: custom != null ? 1.5 : 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                      color: AppPalette.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final r in ReportRange.values) ...[
                  RangeChip(
                    label: r.label,
                    selected: custom == null && range == r,
                    onTap: () {
                      ref.read(reportCustomRangeProvider.notifier).set(null);
                      ref.read(reportRangeProvider.notifier).set(r);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
            if (custom != null) ...[
              const SizedBox(height: 10),
              Chip(
                label: Text(DateFormatter.rangeText(custom.start, custom.end)),
                onDeleted: () =>
                    ref.read(reportCustomRangeProvider.notifier).set(null),
              ),
            ],
            const SizedBox(height: 14),
            AsyncValueView<Report>(
              value: report,
              onRetry: () => ref.invalidate(reportProvider),
              builder: (data) => Column(
                children: [
                  SummaryCard(report: data),
                  const SizedBox(height: 14),
                  RecapTable(rows: data.rows, periodLabel: periodLabel),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ExportButton(
                    label: 'Ekspor PDF',
                    icon: Icons.picture_as_pdf_outlined,
                    filled: false,
                    onTap: () => _export(context, ref, ExportType.pdf),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ExportButton(
                    label: 'Ekspor Excel',
                    icon: Icons.download,
                    filled: true,
                    onTap: () => _export(context, ref, ExportType.csv),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu pilihan di lembar "Pilih periode".
class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.navy.withAlpha(18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: AppColors.navy),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppPalette.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppPalette.subtitle,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppPalette.subtitle,
            ),
          ],
        ),
      ),
    );
  }
}

/// Jendela kecil untuk memilih bulan dan tahun.
/// Bulan setelah hari ini dan tahun di luar batas tidak bisa dipilih.
class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({
    required this.initial,
    required this.firstYear,
    required this.today,
  });

  final DateTime initial;
  final int firstYear;
  final DateTime today;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year = widget.initial.year;

  @override
  Widget build(BuildContext context) {
    final canPrev = _year > widget.firstYear;
    final canNext = _year < widget.today.year;

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          IconButton(
            onPressed: canPrev ? () => setState(() => _year--) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              '$_year',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppPalette.ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            onPressed: canNext ? () => setState(() => _year++) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: GridView.count(
          shrinkWrap: true,
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.0,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var m = 1; m <= 12; m++)
              _MonthCell(
                label: _bulanSingkat[m - 1],
                selected: _year == widget.initial.year &&
                    m == widget.initial.month,
                enabled: _year < widget.today.year ||
                    (_year == widget.today.year && m <= widget.today.month),
                onTap: () => Navigator.of(context).pop(DateTime(_year, m, 1)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.navy : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (enabled ? AppPalette.ink : AppPalette.subtitle.withAlpha(110)),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}