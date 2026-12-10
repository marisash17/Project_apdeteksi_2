import 'package:flutter/material.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/core/utils/date_formatter.dart';
import 'package:apdeteksi/history/domain/detection_record.dart';

class RecordCard extends StatelessWidget {
  final DetectionRecord record;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  const RecordCard({
    super.key,
    required this.record,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ok = record.isComplete;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  ok ? Icons.check_circle_outline : Icons.cancel_outlined,
                  color: ok ? AppPalette.ok : AppPalette.bad,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.status.isNotEmpty
                            ? record.status
                            : (ok ? 'Lengkap' : 'Tidak Lengkap'),
                        style: const TextStyle(
                          color: AppPalette.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${record.place} • ${record.detail}',
                        style: const TextStyle(
                            color: AppPalette.subtitle, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormatter.time(record.detectedAt),
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 13,
                    fontFamily: 'monospace',
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Hapus',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppPalette.bad,
                      size: 22,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}