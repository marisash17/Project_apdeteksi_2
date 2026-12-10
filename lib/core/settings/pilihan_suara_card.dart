import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_settings.dart';

class PilihanSuaraCard extends ConsumerStatefulWidget {
  const PilihanSuaraCard({super.key});

  @override
  ConsumerState<PilihanSuaraCard> createState() => _PilihanSuaraCardState();
}

class _PilihanSuaraCardState extends ConsumerState<PilihanSuaraCard> {
  final _player = AudioPlayer();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// status: 'lengkap' atau 'tidak_lengkap'
  Future<void> _coba(String status) async {
    final suara = ref.read(appSettingsProvider).suara.name; // cewe / cowo
    await _player.stop();
    await _player.play(AssetSource('audio/voice_${status}_$suara.mp3'));
  }

  @override
  Widget build(BuildContext context) {
    final pengaturan = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final aktif = pengaturan.suaraAktif;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Suara hasil deteksi'),
              value: aktif,
              onChanged: (v) {
                if (!v) _player.stop();
                notifier.setSuaraAktif(v);
              },
            ),
            SegmentedButton<SuaraPilihan>(
              segments: const [
                ButtonSegment(value: SuaraPilihan.cewe, label: Text('Cewe')),
                ButtonSegment(value: SuaraPilihan.cowo, label: Text('Cowo')),
              ],
              selected: {pengaturan.suara},
              onSelectionChanged: aktif
                  ? (pilih) {
                      _player.stop();
                      notifier.setSuara(pilih.first);
                    }
                  : null,
            ),
            ListTile(
              enabled: aktif,
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('Coba suara APD lengkap'),
              onTap: () => _coba('lengkap'),
            ),
            ListTile(
              enabled: aktif,
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('Coba suara APD tidak lengkap'),
              onTap: () => _coba('tidak_lengkap'),
            ),
          ],
        ),
      ),
    );
  }
}
