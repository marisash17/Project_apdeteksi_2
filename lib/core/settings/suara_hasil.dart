import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:apdeteksi/core/settings/app_settings.dart';

/// Pemutar khusus suara hasil deteksi (dipakai bersama, tidak dibuat ulang).
final AudioPlayer _hasilPlayer = AudioPlayer();

/// Status terakhir yang sudah dibunyikan, supaya suara tidak berulang
/// terus-menerus saat hasil deteksi tidak berubah.
bool? _statusTerakhir;

/// Putar suara hasil deteksi sesuai pengaturan.
///
/// [lengkap] true  -> voice_lengkap_<cewe|cowo>.mp3
/// [lengkap] false -> voice_tidak_lengkap_<cewe|cowo>.mp3
///
/// Suara hanya diputar kalau status berubah dari sebelumnya.
/// Panggil [resetSuaraHasil] saat sesi deteksi baru dimulai.
Future<void> putarSuaraHasil(WidgetRef ref, {required bool lengkap}) async {
  final settings = ref.read(appSettingsProvider);
  if (!settings.suaraAktif) return;
  if (_statusTerakhir == lengkap) return;
  _statusTerakhir = lengkap;

  final nama = settings.suara == SuaraPilihan.cowo ? 'cowo' : 'cewe';
  final jenis = lengkap ? 'lengkap' : 'tidak_lengkap';

  try {
    await _hasilPlayer.stop();
    await _hasilPlayer.play(AssetSource('audio/voice_${jenis}_$nama.mp3'));
  } catch (e) {
    debugPrint('Gagal memutar suara hasil: $e');
  }
}

/// Reset status supaya hasil berikutnya selalu dibunyikan lagi.
void resetSuaraHasil() {
  _statusTerakhir = null;
  _hasilPlayer.stop();
}
