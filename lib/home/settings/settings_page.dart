import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/settings/app_settings.dart';
import 'package:apdeteksi/core/theme/app_colors.dart';
import 'package:apdeteksi/core/theme/app_palette.dart';
import 'package:apdeteksi/home/settings/about_page.dart';
import 'package:apdeteksi/home/settings/help_page.dart';
import 'package:apdeteksi/home/settings/settings_widgets.dart';

/// Membuka halaman Pengaturan (layar penuh).
Future<void> openPengaturan(BuildContext context) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const SettingsPage()));
}

// ---------------------------------------------------------------------------
// Halaman 1: daftar menu Pengaturan
// ---------------------------------------------------------------------------

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final suaraLabel = !settings.suaraAktif
        ? 'Mati'
        : (settings.suara == SuaraPilihan.cowo ? 'Pria' : 'Wanita');

    return PageScaffold(
      title: 'Pengaturan',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionLabel('Preferensi'),
            _MenuCard(
              children: [
                _MenuTile(
                  icon: Icons.volume_up_outlined,
                  label: 'Pengaturan audio',
                  subtitle: 'Pilih suara notifikasi',
                  value: suaraLabel,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AudioSettingsPage(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const _SectionLabel('Lainnya'),
            _MenuCard(
              children: [
                _MenuTile(
                  icon: Icons.help_outline_rounded,
                  label: 'Bantuan & FAQ',
                  subtitle: 'Cara memakai dan pertanyaan umum',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const HelpPage()),
                  ),
                ),
                _MenuTile(
                  icon: Icons.info_outline_rounded,
                  label: 'Tentang aplikasi',
                  subtitle: 'Informasi APDeteksi',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const AboutPage()),
                  ),
                ),
              ],
            ),
            // Tambahkan menu lain di sini (tema, bahasa, dll).
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Halaman 2: pengaturan audio (pilih suara Wanita / Pria)
// ---------------------------------------------------------------------------

class AudioSettingsPage extends ConsumerStatefulWidget {
  const AudioSettingsPage({super.key});

  @override
  ConsumerState<AudioSettingsPage> createState() => _AudioSettingsPageState();
}

class _AudioSettingsPageState extends ConsumerState<AudioSettingsPage> {
  final AudioPlayer _player = AudioPlayer();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// Memutar contoh suara sesuai pilihan (cewe/cowo) dan jenis
  /// (lengkap / tidak lengkap).
  Future<void> _cobaSuara(SuaraPilihan suara, {required bool lengkap}) async {
    final nama = suara == SuaraPilihan.cowo ? 'cowo' : 'cewe';
    final jenis = lengkap ? 'lengkap' : 'tidak_lengkap';
    try {
      await _player.stop();
      await _player.play(AssetSource('audio/voice_${jenis}_$nama.mp3'));
    } catch (e) {
      debugPrint('Gagal memutar contoh suara: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);

    return PageScaffold(
      title: 'Pengaturan audio',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SwitchCard(
              icon: settings.suaraAktif
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              label: 'Suara deteksi',
              subtitle: settings.suaraAktif
                  ? 'Suara diputar saat hasil keluar'
                  : 'Suara dimatikan',
              value: settings.suaraAktif,
              onChanged: (v) {
                notifier.setSuaraAktif(v);
                if (!v) _player.stop();
              },
            ),
            const SizedBox(height: 24),
            const _SectionLabel('Pilihan suara'),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
              child: Text(
                'Pilih suara yang diputar untuk notifikasi hasil pemeriksaan.',
                style: TextStyle(
                  color: AppColors.grey,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
            ),
            // Redup dan tidak bisa disentuh saat suara dimatikan.
            AnimatedOpacity(
              opacity: settings.suaraAktif ? 1 : 0.45,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !settings.suaraAktif,
                child: Column(
                  children: [
                    _VoiceOption(
                      icon: Icons.female_rounded,
                      label: 'Suara Wanita',
                      selected: settings.suara == SuaraPilihan.cewe,
                      onSelect: () {
                        notifier.setSuara(SuaraPilihan.cewe);
                        _cobaSuara(SuaraPilihan.cewe, lengkap: true);
                      },
                      onPlayLengkap: () =>
                          _cobaSuara(SuaraPilihan.cewe, lengkap: true),
                      onPlayTidakLengkap: () =>
                          _cobaSuara(SuaraPilihan.cewe, lengkap: false),
                    ),
                    const SizedBox(height: 12),
                    _VoiceOption(
                      icon: Icons.male_rounded,
                      label: 'Suara Pria',
                      selected: settings.suara == SuaraPilihan.cowo,
                      onSelect: () {
                        notifier.setSuara(SuaraPilihan.cowo);
                        _cobaSuara(SuaraPilihan.cowo, lengkap: true);
                      },
                      onPlayLengkap: () =>
                          _cobaSuara(SuaraPilihan.cowo, lengkap: true),
                      onPlayTidakLengkap: () =>
                          _cobaSuara(SuaraPilihan.cowo, lengkap: false),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu dengan saklar nyala/mati.
class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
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
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.navy.withAlpha(18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 24, color: AppColors.navy),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppPalette.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.navy,
          ),
        ],
      ),
    );
  }
}

/// Kartu pilihan suara: ikon, nama, penanda terpilih, dan dua tombol
/// untuk mencoba suara "Lengkap" dan "Tidak lengkap".
class _VoiceOption extends StatelessWidget {
  const _VoiceOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onSelect,
    required this.onPlayLengkap,
    required this.onPlayTidakLengkap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPlayLengkap;
  final VoidCallback onPlayTidakLengkap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.navy : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.navy.withAlpha(selected ? 255 : 18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      size: 24,
                      color: selected ? Colors.white : AppColors.navy,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: AppPalette.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? AppColors.navy : AppColors.grey,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _PlayChip(label: 'Lengkap', onTap: onPlayLengkap),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PlayChip(
                      label: 'Tidak lengkap',
                      onTap: onPlayTidakLengkap,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol kecil "putar contoh" dengan label.
class _PlayChip extends StatelessWidget {
  const _PlayChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen bersama
// ---------------------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.navy,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Kartu putih membulat berisi daftar menu, dengan garis pemisah antar item.
class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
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
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 74,
                color: AppColors.divider,
              ),
          ],
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.value,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.navy.withAlpha(18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 24, color: AppColors.navy),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppPalette.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              Text(
                value!,
                style: const TextStyle(
                  color: AppColors.navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(Icons.chevron_right, color: AppColors.grey),
          ],
        ),
      ),
    );
  }
}
