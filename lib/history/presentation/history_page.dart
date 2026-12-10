import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/core/utils/date_formatter.dart';
import 'package:apdeteksi/core/widgets/async_value_view.dart';
import 'package:apdeteksi/history/domain/detection_record.dart';
import 'package:apdeteksi/history/presentation/history_providers.dart';
import 'package:apdeteksi/history/presentation/filter_chip_item.dart';
import 'package:apdeteksi/history/presentation/record_card.dart';
import 'package:apdeteksi/history/presentation/record_detail_page.dart';
import 'package:apdeteksi/history/presentation/delete_record_dialog.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  static const _filterLabels = {
    HistoryFilter.all: 'Semua',
    HistoryFilter.complete: 'Lengkap',
    HistoryFilter.incomplete: 'Tidak Lengkap',
  };

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: ref.read(historyDateProvider) ?? now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null) ref.read(historyDateProvider.notifier).set(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(filteredHistoryProvider);
    final filter = ref.watch(historyFilterProvider);
    final date = ref.watch(historyDateProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Riwayat Deteksi',
                        style: TextStyle(
                          color: AppPalette.ink,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Semua pemeriksaan terbaru',
                        style: TextStyle(
                          color: AppPalette.subtitle,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                // Tombol kalender: berwarna navy saat filter tanggal aktif.
                Material(
                  color: date != null ? AppColors.navy : Colors.white,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: date != null
                          ? AppColors.navy
                          : AppColors.divider,
                    ),
                  ),
                  elevation: 0,
                  shadowColor: Colors.black,
                  child: InkWell(
                    onTap: () => _pickDate(context, ref),
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: date != null ? Colors.white : AppPalette.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Bisa digeser ke samping supaya tidak overflow di layar sempit.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final f in HistoryFilter.values) ...[
                    FilterChipItem(
                      label: _filterLabels[f]!,
                      selected: filter == f,
                      onTap: () =>
                          ref.read(historyFilterProvider.notifier).set(f),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            if (date != null) ...[
              const SizedBox(height: 12),
              Chip(
                avatar: const Icon(
                  Icons.event_rounded,
                  size: 18,
                  color: AppColors.navy,
                ),
                label: Text(
                  DateFormatter.rangeText(date, date),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.divider),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                deleteIcon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.navy,
                ),
                onDeleted: () =>
                    ref.read(historyDateProvider.notifier).set(null),
              ),
            ],
            const SizedBox(height: 20),
            AsyncValueView<List<DetectionRecord>>(
              value: records,
              onRetry: () => ref.invalidate(historyRecordsProvider),
              builder: (items) => _RecordList(
                items: items,
                onTap: (r) => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RecordDetailPage(record: r),
                  ),
                ),
                onDelete: (r) => hapusRiwayat(context, ref, r),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordList extends StatelessWidget {
  final List<DetectionRecord> items;
  final void Function(DetectionRecord) onTap;
  final void Function(DetectionRecord) onDelete;
  const _RecordList({
    required this.items,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 44,
                color: AppColors.grey,
              ),
              SizedBox(height: 12),
              Text(
                'Tidak ada data',
                style: TextStyle(
                  color: AppColors.grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final groups = <DateTime, List<DetectionRecord>>{};
    for (final r in items) {
      final d = r.detectedAt;
      groups.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(r);
    }

    final children = <Widget>[];
    for (final entry in groups.entries) {
      children.add(Padding(
        padding: EdgeInsets.only(top: children.isEmpty ? 0 : 18, bottom: 10),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                DateFormatter.groupTitle(entry.key),
                style: const TextStyle(
                  color: AppPalette.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${entry.value.length} data',
              style: const TextStyle(
                color: AppColors.grey,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ));
      children.addAll(entry.value.map((r) => RecordCard(
            record: r,
            onTap: () => onTap(r),
            onDelete: () => onDelete(r),
          )));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}