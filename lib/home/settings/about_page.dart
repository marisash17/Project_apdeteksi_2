import 'package:flutter/material.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/home/settings/settings_widgets.dart';

// ---------------------------------------------------------------------------
// Isi halaman: ubah di sini saja. Teks bertanda "ISI" perlu kamu sesuaikan.
// ---------------------------------------------------------------------------

const _kNamaAplikasi = 'APDeteksi';
const _kVersi = '1.0.0'; 
const _kTahun = '2026';

const _kPengembang = 'Fasaa'; 
const _kInstitusi = 'Politeknik Negeri Indramayu'; 
const _kEmail = 'Fasaa@gmail.com'; 

const _kDeskripsi =
    'Aplikasi pendeteksi kelengkapan Alat Pelindung Diri (APD) menggunakan '
    'kamera. Hasil pemeriksaan disimpan di riwayat dan dapat dilihat kembali '
    'kapan saja.';

/// Halaman "Tentang aplikasi". Dibuka dari menu di halaman Pengaturan.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Tentang aplikasi',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          children: [
            const _Identitas(),
            const SizedBox(height: 24),
            const _InfoCard(
              title: 'Deskripsi',
              child: Text(
                _kDeskripsi,
                textAlign: TextAlign.justify,
                style: TextStyle(
                  color: AppPalette.ink,
                  fontSize: 14.5,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _InfoCard(
              title: 'Fitur utama',
              child: Column(
                children: [
                  _FeatureRow(
                    icon: Icons.center_focus_strong_outlined,
                    title: 'Deteksi APD',
                    subtitle: 'Memeriksa kelengkapan APD langsung lewat kamera.',
                  ),
                  _FeatureRow(
                    icon: Icons.history_rounded,
                    title: 'Riwayat',
                    subtitle: 'Setiap pemeriksaan tersimpan dan bisa dilihat lagi.',
                  ),
                  _FeatureRow(
                    icon: Icons.bar_chart_rounded,
                    title: 'Statistik',
                    subtitle: 'Tren kepatuhan dan APD yang paling sering terlewat.',
                  ),
                  _FeatureRow(
                    icon: Icons.description_outlined,
                    title: 'Laporan',
                    subtitle: 'Rekap pemeriksaan dalam bentuk laporan.',
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _InfoCard(
              title: 'APD yang dideteksi',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Chip('Apron'),
                  _Chip('Sepatu'),
                  _Chip('Sarung tangan'),
                  _Chip('Kacamata'),
                  _Chip('Helm las'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _InfoCard(
              title: 'Teknologi',
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.phone_android_rounded,
                    label: 'Platform',
                    value: 'Flutter',
                  ),
                  _InfoRow(
                    icon: Icons.memory_rounded,
                    label: 'Model deteksi',
                    value: 'TensorFlow Lite (berjalan di perangkat)',
                  ),
                  _InfoRow(
                    icon: Icons.picture_as_pdf_outlined,
                    label: 'Laporan',
                    value: 'Ekspor PDF',
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _InfoCard(
              title: 'Pengembang',
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Pengembang',
                    value: _kPengembang,
                  ),
                  _InfoRow(
                    icon: Icons.apartment_rounded,
                    label: 'Institusi',
                    value: _kInstitusi,
                  ),
                  _InfoRow(
                    icon: Icons.mail_outline_rounded,
                    label: 'Kontak',
                    value: _kEmail,
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '© $_kTahun $_kPengembang',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen halaman ini
// ---------------------------------------------------------------------------

/// Logo, nama, dan versi aplikasi.
class _Identitas extends StatelessWidget {
  const _Identitas();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            size: 44,
            color: AppColors.yellow,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          _kNamaAplikasi,
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.navy.withAlpha(18),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Versi $_kVersi',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu putih dengan judul kecil di atasnya.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withAlpha(14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.navy.withAlpha(18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: AppColors.navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.grey,
                    fontSize: 12.5,
                    height: 1.35,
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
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

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.navy.withAlpha(14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.navy.withAlpha(40)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}