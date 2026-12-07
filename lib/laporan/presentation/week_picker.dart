import 'package:flutter/material.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';

const _bulanPanjang = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _bulanPendek = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Dialog pilih minggu: tap satu tanggal, seluruh minggunya (Senin - Minggu)
/// tersorot. Akhir rentang tidak pernah melewati [today].
Future<DateTimeRange?> showWeekPicker({
  required BuildContext context,
  required DateTime initial,
  required DateTime today,
  required DateTime firstDate,
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _WeekPickerDialog(
      initial: initial,
      today: today,
      firstDate: firstDate,
    ),
  );
}

class _WeekPickerDialog extends StatefulWidget {
  const _WeekPickerDialog({
    required this.initial,
    required this.today,
    required this.firstDate,
  });

  final DateTime initial;
  final DateTime today;
  final DateTime firstDate;

  @override
  State<_WeekPickerDialog> createState() => _WeekPickerDialogState();
}

class _WeekPickerDialogState extends State<_WeekPickerDialog> {
  DateTime? _start;
  DateTime? _end;
  late DateTime _month = DateTime(widget.initial.year, widget.initial.month);

  DateTimeRange? get _range {
    if (_start == null) return null;
    return DateTimeRange(start: _start!, end: _end ?? _start!);
  }

  void _onTap(DateTime tgl) {
    setState(() {
      if (_start == null || _end != null) {
        _start = tgl;
        _end = null;
      } else if (tgl.isBefore(_start!)) {
        _start = tgl;
      } else {
        _end = tgl;
      }
    });
  }

  String _label(DateTimeRange? r) {
    if (r == null) return 'Pilih tanggal awal';
    final a = r.start, b = r.end;
    if (a == b) return '${a.day} ${_bulanPendek[a.month - 1]} ${a.year}';
    final tahunA = a.year != b.year ? ' ${a.year}' : '';
    return '${a.day} ${_bulanPendek[a.month - 1]}$tahunA - '
        '${b.day} ${_bulanPendek[b.month - 1]} ${b.year}';
  }

  @override
  Widget build(BuildContext context) {
    final r = _range;
    final canPrev = DateTime(_month.year, _month.month)
        .isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));
    final canNext = DateTime(_month.year, _month.month)
        .isBefore(DateTime(widget.today.year, widget.today.month));

    final blanks = DateTime(_month.year, _month.month, 1).weekday - 1;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _start == null
                ? 'Pilih tanggal awal'
                : _end == null
                    ? 'Pilih tanggal akhir'
                    : 'Rentang terpilih',
            style: const TextStyle(color: AppPalette.subtitle, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            _label(r),
            style: const TextStyle(
              color: AppPalette.ink,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: canPrev
                      ? () => setState(() =>
                          _month = DateTime(_month.year, _month.month - 1))
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    '${_bulanPanjang[_month.month - 1]} ${_month.year}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppPalette.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: canNext
                      ? () => setState(() =>
                          _month = DateTime(_month.year, _month.month + 1))
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Row(
              children: [
                for (final h in ['S', 'S', 'R', 'K', 'J', 'S', 'M'])
                  Expanded(
                    child: Center(
                      child: Text(
                        h,
                        style: const TextStyle(
                          color: AppPalette.subtitle,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 7,
              childAspectRatio: 1.15,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < blanks; i++) const SizedBox(),
                for (var d = 1; d <= days; d++)
                  _buildDay(DateTime(_month.year, _month.month, d), r),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: r == null ? null : () => Navigator.of(context).pop(r),
          child: const Text('OK'),
        ),
      ],
    );
  }

  Widget _buildDay(DateTime tgl, DateTimeRange? r) {
    final disabled =
        tgl.isAfter(widget.today) || tgl.isBefore(widget.firstDate);
    final isStart = r != null && tgl == r.start;
    final isEnd = r != null && tgl == r.end;
    final inRange =
        r != null && !tgl.isBefore(r.start) && !tgl.isAfter(r.end);
    final single = isStart && isEnd;

    return InkWell(
      onTap: disabled ? null : () => _onTap(tgl),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: (isStart || isEnd)
              ? AppColors.navy
              : inRange
                  ? AppColors.navy.withAlpha(40)
                  : null,
          borderRadius: BorderRadius.horizontal(
            left: Radius.circular(isStart ? 20 : 0),
            right: Radius.circular(isEnd || single ? 20 : 0),
          ),
        ),
        child: Text(
          '${tgl.day}',
          style: TextStyle(
            color: (isStart || isEnd)
                ? Colors.white
                : disabled
                    ? AppPalette.subtitle.withAlpha(110)
                    : AppPalette.ink,
            fontWeight: (isStart || isEnd) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}