import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/home/settings/settings_widgets.dart';

// ---------------------------------------------------------------------------
// Isi halaman: ubah di sini saja.
// ---------------------------------------------------------------------------

// Samakan dengan data di about_page.dart.
const _kPengembang = 'Fasaa';
const _kEmail = 'Fasaa@gmail.com';

const _langkah = <String>[
  'Buka tab Deteksi, lalu arahkan kamera ke pekerja yang akan diperiksa.',
  'Posisikan seluruh badan di dalam bingkai.',
  'Tahan posisi sebentar sampai hasil terkunci otomatis.',
  'Lihat hasil: daftar APD yang terdeteksi beserta saran jika ada yang kurang.',
  'Tekan "Periksa lagi" untuk memeriksa ulang, atau "Ke Riwayat" untuk '
      'melihat catatan pemeriksaan.',
];

const _faq = <_FaqData>[
  _FaqData(
    'Kenapa hasil deteksi belum muncul?',
    'Hasil dikunci otomatis setelah hasil deteksi stabil selama sekitar 1-2 '
    'detik. Pastikan minimal satu APD terlihat jelas, tahan posisi, dan '
    'pastikan pencahayaan cukup. Kamu juga bisa menekan tombol "Lihat hasil '
    'deteksi" di panel bawah.',
  ),
  _FaqData(
    'Kenapa kacamata tidak terdeteksi tetapi dianggap lengkap?',
    'Kacamata dan helm las saling menggantikan. Jika salah satunya sudah '
    'terdeteksi, keduanya dianggap terpenuhi.',
  ),
  _FaqData(
    'Di mana hasil pemeriksaan tersimpan?',
    'Setiap pemeriksaan dengan kamera aktif otomatis tersimpan di tab '
    'Riwayat, dan ikut dihitung di Beranda dan Statistik.',
  ),
  _FaqData(
    'Bagaimana mematikan atau mengganti suara?',
    'Buka Pengaturan, pilih Pengaturan audio. Di sana kamu bisa mematikan '
    'suara deteksi atau memilih suara Wanita atau Pria.',
  ),
  _FaqData(
    'Tips agar deteksi lebih akurat?',
    'Gunakan pencahayaan yang cukup, jaga kamera tetap stabil, dan pastikan '
    'seluruh badan berada di dalam bingkai tanpa terhalang benda lain.',
  ),
];

/// Halaman "Bantuan & FAQ". Dibuka dari menu di halaman Pengaturan.
class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Bantuan & FAQ',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          children: [
            _Card(
              title: 'Cara memakai aplikasi',
              child: Column(
                children: [
                  for (int i = 0; i < _langkah.length; i++)
                    _StepRow(
                      number: i + 1,
                      text: _langkah[i],
                      last: i == _langkah.length - 1,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _Card(
              title: 'Pertanyaan umum',
              child: Column(
                children: [
                  for (int i = 0; i < _faq.length; i++) ...[
                    _FaqTile(data: _faq[i]),
                    if (i != _faq.length - 1)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.divider,
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _Card(
              title: 'Butuh bantuan lain?',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hubungi pengembang jika ada kendala atau saran untuk '
                    'aplikasi ini.',
                    style: TextStyle(
                      color: AppColors.grey,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ContactRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Pengembang',
                    value: _kPengembang,
                  ),
                  const SizedBox(height: 12),
                  _ContactRow(
                    icon: Icons.mail_outline_rounded,
                    label: 'Email (ketuk untuk menyalin)',
                    value: _kEmail,
                    onTap: () async {
                      await Clipboard.setData(const ClipboardData(text: _kEmail));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(content: Text('Email disalin')),
                        );
                    },
                  ),
                ],
              ),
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

class _FaqData {
  const _FaqData(this.question, this.answer);
  final String question;
  final String answer;
}

/// Kartu putih dengan judul kecil di atasnya.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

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

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.text,
    required this.last,
  });

  final int number;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.navy,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                text,
                style: const TextStyle(
                  color: AppPalette.ink,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.data});
  final _FaqData data;

  @override
  Widget build(BuildContext context) {
    return Theme(
      // Hilangkan garis bawaan ExpansionTile; pemisah dibuat sendiri.
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 14),
        expandedAlignment: Alignment.centerLeft,
        iconColor: AppColors.navy,
        collapsedIconColor: AppColors.grey,
        title: Text(
          data.question,
          style: const TextStyle(
            color: AppPalette.ink,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Text(
            data.answer,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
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
          if (onTap != null)
            const Icon(Icons.copy_rounded, size: 18, color: AppColors.grey),
        ],
      ),
    );
  }
}