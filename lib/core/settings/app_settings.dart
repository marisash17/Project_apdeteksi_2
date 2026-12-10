import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan suara notifikasi hasil: wanita (cewe) atau pria (cowo).
enum SuaraPilihan { cewe, cowo }

class AppSettings {
  const AppSettings({
    this.suara = SuaraPilihan.cewe,
    this.suaraAktif = true,
    this.tema = ThemeMode.light,
  });

  final SuaraPilihan suara;

  /// false = suara deteksi dimatikan (tidak ada audio yang diputar).
  final bool suaraAktif;
  final ThemeMode tema;

  AppSettings copyWith({
    SuaraPilihan? suara,
    bool? suaraAktif,
    ThemeMode? tema,
  }) => AppSettings(
    suara: suara ?? this.suara,
    suaraAktif: suaraAktif ?? this.suaraAktif,
    tema: tema ?? this.tema,
  );
}

/// Pengaturan disimpan di HP (shared_preferences), jadi tetap ada setelah
/// app ditutup.
class AppSettingsNotifier extends Notifier<AppSettings> {
  static const _kSuara = 'pengaturan_suara';
  static const _kSuaraAktif = 'pengaturan_suara_aktif';
  static const _kTema = 'pengaturan_tema';

  @override
  AppSettings build() {
    _muat();
    return const AppSettings();
  }

  Future<void> _muat() async {
    final prefs = await SharedPreferences.getInstance();
    state = AppSettings(
      suara: prefs.getString(_kSuara) == 'cowo'
          ? SuaraPilihan.cowo
          : SuaraPilihan.cewe,
      // Default true: pengguna lama tetap mendengar suara seperti biasa.
      suaraAktif: prefs.getBool(_kSuaraAktif) ?? true,
      tema: prefs.getString(_kTema) == 'gelap'
          ? ThemeMode.dark
          : ThemeMode.light,
    );
  }

  Future<void> setSuara(SuaraPilihan suara) async {
    state = state.copyWith(suara: suara);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kSuara,
      suara == SuaraPilihan.cowo ? 'cowo' : 'cewe',
    );
  }

  Future<void> setSuaraAktif(bool aktif) async {
    state = state.copyWith(suaraAktif: aktif);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSuaraAktif, aktif);
  }

  Future<void> setTema(ThemeMode tema) async {
    state = state.copyWith(tema: tema);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTema, tema == ThemeMode.dark ? 'gelap' : 'terang');
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
