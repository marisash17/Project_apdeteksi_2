import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/deteksi/domain/usecases/forward_chaining.dart';
import 'package:apdeteksi/history/domain/detection_record.dart';
import 'package:apdeteksi/history/presentation/delete_record_dialog.dart';

const _kGreenDark = Color(0xFF2E8B3D);
const _kGreenIcon = Color(0xFF3FAE5A);
const _kGreenPill = Color(0xFFBFE8C7);
const _kRed = Color(0xFFE5484D);
const _kRedDark = Color(0xFFB3202A);
const _kRedPill = Color(0xFFF8B4B4);
const _kOrange = Color(0xFFF5A524);
const _kCardBorder = Color(0xFFD9D4C2);

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _tanggal(DateTime d) =>
    '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

String _jam(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

/// Halaman detail satu riwayat deteksi.
class RecordDetailPage extends ConsumerWidget {
  const RecordDetailPage({super.key, required this.record});

  final DetectionRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = record.status.isNotEmpty
        ? record.status.toUpperCase()
        : (record.isComplete ? 'LENGKAP' : 'TIDAK LENGKAP');
    final warna = switch (status) {
      'LENGKAP' => _kGreenDark,
      'PERINGATAN' => _kOrange,
      _ => _kRedDark,
    };
    final ikon = switch (status) {
      'LENGKAP' => Icons.verified_rounded,
      'PERINGATAN' => Icons.warning_amber_rounded,
      _ => Icons.error_rounded,
    };

    // Rincian per-APD hanya ada pada data baru (yang menyimpan status).
    final adaRincian = record.status.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Column(
            children: [
              _Header(waktu: record.detectedAt),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    children: [
                      _StatusCard(
                        warna: warna,
                        ikon: ikon,
                        status: status,
                        detail: record.detail,
                      ),
                      const SizedBox(height: 16),
                      _InfoCard(record: record),
                      if (adaRincian) ...[
                        const SizedBox(height: 16),
                        _ApdList(missing: record.missing),
                      ],
                      if (record.missing.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _SaranCard(warna: warna, missing: record.missing),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.navy,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.6,
                            ),
                            side: BorderSide(
                              color: AppColors.navy.withValues(alpha: 0.4),
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            'Kembali',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final dihapus = await hapusRiwayat(
                              context,
                              ref,
                              record,
                            );
                            if (dihapus && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                          label: const Text(
                            'Hapus',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kRedDark,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.waktu});
  final DateTime waktu;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 20,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Detail Riwayat',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _tanggal(waktu),
                  style: TextStyle(
                    color: AppColors.navy.withValues(alpha: 0.6),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.warna,
    required this.ikon,
    required this.status,
    required this.detail,
  });

  final Color warna;
  final IconData ikon;
  final String status;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, color: warna, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status,
                  style: TextStyle(
                    color: warna,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.record});
  final DetectionRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.place_outlined,
            label: 'Lokasi',
            value: record.place,
          ),
          Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            endIndent: 16,
            color: AppColors.navy.withValues(alpha: 0.07),
          ),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: 'Waktu',
            value: _jam(record.detectedAt),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.navy),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              color: AppColors.navy.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApdList extends StatelessWidget {
  const _ApdList({required this.missing});
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final ids = kNamaApd.keys.toList();
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < ids.length; i++) ...[
            _ApdRow(
              nama: '${kNamaApd[ids[i]]}',
              terdeteksi: !missing.contains(ids[i]),
            ),
            if (i != ids.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.navy.withValues(alpha: 0.07),
              ),
          ],
        ],
      ),
    );
  }
}

class _ApdRow extends StatelessWidget {
  const _ApdRow({required this.nama, required this.terdeteksi});
  final String nama;
  final bool terdeteksi;

  @override
  Widget build(BuildContext context) {
    final color = terdeteksi ? _kGreenIcon : _kRed;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border: Border.all(color: color, width: 1.5),
            ),
            child: Icon(
              terdeteksi ? Icons.check : Icons.close,
              color: color,
              size: 17,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nama,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: terdeteksi ? _kGreenPill : _kRedPill,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              terdeteksi ? 'Terdeteksi' : 'Tidak terdeteksi',
              style: TextStyle(
                color: terdeteksi ? _kGreenDark : _kRedDark,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaranCard extends StatelessWidget {
  const _SaranCard({required this.warna, required this.missing});

  final Color warna;
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final saran = <String>[];

    for (final k in missing) {
      // Kacamata dan helm las adalah alternatif.
      // Jadi rekomendasinya cukup ditampilkan satu kali.
      if (k == 'helm_las' && missing.contains('kacamata')) {
        continue;
      }

      if (k == 'kacamata' && missing.contains('helm_las')) {
        saran.add('Gunakan kacamata atau helm las.');
        continue;
      }

      final rekomendasi = kRekomendasi[k];
      if (rekomendasi != null) {
        saran.add(rekomendasi);
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rekomendasi',
            style: TextStyle(
              color: warna,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in saran)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: warna,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
