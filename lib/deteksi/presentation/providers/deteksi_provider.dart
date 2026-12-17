import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/apd_detection.dart';
import '../../domain/entities/apd_item.dart';
import '../../domain/usecases/fraksi_kuning.dart';
import 'apd_detector_provider.dart';

/// Log deteksi (RAW skor, warna helm). Aktif juga di mode release. Matikan setelah selesai.
const _kLog = true;

/// Ambang ON bawaan kalau sebuah kelas belum punya ambang khusus.
const _kMinConfidence = 0.4;

/// Ambang ON per kelas: APD mulai dianggap terdeteksi saat skornya (yang sudah
/// diperhalus, lihat [_kScoreDecay]) mencapai angka ini.
/// Cara menyetel: lihat log 'RAW <kelas> conf=...' (mode debug). Arahkan kamera
/// ke orang yang MEMAKAI APD lalu yang TIDAK memakainya, catat skor tertinggi
/// tiap kasus, lalu isi ambang di antara keduanya.
const _kOnConfidence = <String, double>{
  'apron': 0.25, // kelas terlemah (AP50 0.41)
  'sepatu': 0.30,
  'kacamata': 0.22, // kacamata bening skornya rendah
  'sarung_tangan': 0.28, // diturunkan agar lebih mudah terdeteksi
  'helm_las': 0.42,
};

/// Ambang OFF per kelas: APD baru dianggap hilang kalau skor yang sudah
/// diperhalus turun di bawah angka ini. Sengaja lebih rendah dari ambang ON
/// (histeresis) supaya status tidak berkedip.
const _kOffConfidence = <String, double>{
  'apron': 0.12,
  'sepatu': 0.15,
  'kacamata': 0.10,
  'sarung_tangan': 0.14,
  'helm_las': 0.22,
};

/// Pengali peluruhan skor per frame. Skor = max(skor frame ini, skor lama * ini).
/// Makin besar makin lama APD bertahan setelah tidak terlihat. Di ~1-2 fps,
/// 0.8 membuat APD bertahan sekitar 3 frame setelah deteksi terakhir.
const _kScoreDecay = 0.8;

/// Helm proyek berwarna kuning terang, sedangkan helm las penutup muka gelap.
/// Kalau sekian persen titik di dalam kotak "helm las" berwarna kuning, itu
/// dianggap helm proyek: tidak dihitung sebagai helm las (dan tidak
/// membebaskan kacamata). Naikkan angkanya kalau helm las asli ikut tersaring,
/// turunkan kalau helm proyek masih lolos. Lihat log 'helm_las kuning='.
const _kHelmKuningMin = 0.25;

const _emptyItems = [
  ApdItem(id: 'apron', name: 'Apron', isDetected: false),
  ApdItem(id: 'sepatu', name: 'Sepatu', isDetected: false),
  ApdItem(id: 'kacamata', name: 'Kacamata', isDetected: false),
  ApdItem(id: 'sarung_tangan', name: 'Sarung tangan', isDetected: false),
  ApdItem(id: 'helm_las', name: 'Helm las', isDetected: false),
];

class DeteksiState {
  const DeteksiState({
    required this.items,
    this.lokasi = 'Lingkungan Praktik',
    this.cameraActive = false,
    this.previewAspect,
  });

  final List<ApdItem> items;
  final String lokasi;
  final bool cameraActive;

  /// Lebar/tinggi gambar kamera yang sudah tegak (untuk memetakan bounding box).
  final double? previewAspect;

  /// Kacamata dan helm las saling menggantikan: salah satu sudah cukup.
  static const _pengganti = {'kacamata', 'helm_las'};

  bool get _adaPengganti => items.any((i) => _pengganti.contains(i.id));

  bool get _penggantiOk =>
      items.any((i) => _pengganti.contains(i.id) && i.isDetected);

  /// Jumlah APD wajib (kacamata/helm las dihitung satu).
  int get totalCount =>
      items.where((i) => !_pengganti.contains(i.id)).length +
      (_adaPengganti ? 1 : 0);

  /// Jumlah APD wajib yang sudah terpenuhi.
  int get detectedCount =>
      items.where((i) => !_pengganti.contains(i.id) && i.isDetected).length +
      (_penggantiOk ? 1 : 0);

  bool get isComplete => totalCount > 0 && detectedCount == totalCount;

  String get alertTitle {
    if (isComplete) return 'Semua APD terdeteksi';
    if (detectedCount == 0) return 'Belum ada APD terdeteksi';

    final missing = <String>[
      for (final i in items)
        if (!_pengganti.contains(i.id) && !i.isDetected) i.name,
    ];
    if (_adaPengganti && !_penggantiOk) missing.add('Kacamata atau Helm las');
    return '${missing.first} tidak terdeteksi';
  }

  String get alertMessage =>
      '$detectedCount dari $totalCount APD wajib sudah terdeteksi';

  DeteksiState copyWith({
    List<ApdItem>? items,
    String? lokasi,
    bool? cameraActive,
    double? previewAspect,
  }) {
    return DeteksiState(
      items: items ?? this.items,
      lokasi: lokasi ?? this.lokasi,
      cameraActive: cameraActive ?? this.cameraActive,
      previewAspect: previewAspect ?? this.previewAspect,
    );
  }
}

class DeteksiNotifier extends Notifier<DeteksiState> {
  /// Skor yang sudah diperhalus per APD (naik cepat, turun perlahan).
  final Map<String, double> _score = {};

  /// Status menyala/mati per APD (dengan histeresis ON/OFF).
  final Map<String, bool> _on = {};
  bool _processing = false;

  @override
  DeteksiState build() => const DeteksiState(items: _emptyItems);

  void setCameraActive(bool value) {
    state = state.copyWith(cameraActive: value);
    if (!value) _clear();
  }

  /// Dipanggil untuk setiap frame kamera (sudah di-throttle oleh kamera).
  Future<void> processFrame(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  }) async {
    if (_processing) return; // lewati frame jika model masih bekerja
    _processing = true;
    try {
      final detector = ref.read(apdDetectorProvider);
      final results = await detector.detect(
        image,
        rotation: rotation,
        mirrored: mirrored,
      );
      final upright = rotation % 180 == 90;
      final aspect = upright
          ? image.height / image.width
          : image.width / image.height;
      _apply(results, aspect, image, rotation, mirrored);
    } catch (e, st) {
      debugPrint('Deteksi gagal: $e\n$st');
    } finally {
      _processing = false;
    }
  }

  void _apply(
    List<ApdDetection> results,
    double aspect,
    CameraImage image,
    int rotation,
    bool mirrored,
  ) {
    // Log keluaran mentah model (sebelum difilter). Hanya aktif di mode debug.
    if (_kLog) {
      for (final d in results) {
        debugPrint('RAW ${d.id} conf=${d.confidence.toStringAsFixed(2)}');
      }
    }

    // Ambil deteksi dengan confidence tertinggi per jenis APD.
    final top = <String, ApdDetection>{};
    for (final d in results) {
      // Apron menutupi badan, jadi kotaknya tidak mungkin sangat kecil.
      if (d.id == 'apron' && d.box.width * d.box.height < 0.03) continue;

      // Helm proyek (kuning) bukan helm las penutup muka: abaikan.
      if (d.id == 'helm_las') {
        final kuning = fraksiKuning(image, d.box, rotation, mirrored);
        if (_kLog) {
          debugPrint('helm_las kuning=${kuning.toStringAsFixed(2)}');
        }
        if (kuning >= _kHelmKuningMin) continue;
      }

      final cur = top[d.id];
      if (cur == null || d.confidence > cur.confidence) top[d.id] = d;
    }

    final next = state.items.map((item) {
      final cand = top[item.id];

      // Skor naik langsung ke nilai frame ini, tapi turun perlahan.
      final prev = _score[item.id] ?? 0.0;
      final skorFrame = cand?.confidence ?? 0.0;
      final skor = math.max(skorFrame, prev * _kScoreDecay);
      _score[item.id] = skor;

      // Histeresis: ON di atas ambang ON, OFF hanya di bawah ambang OFF.
      final onT = _kOnConfidence[item.id] ?? _kMinConfidence;
      final offT = _kOffConfidence[item.id] ?? onT * 0.5;
      var on = _on[item.id] ?? false;
      if (!on && skor >= onT) {
        on = true;
      } else if (on && skor < offT) {
        on = false;
      }
      _on[item.id] = on;

      if (!on) {
        return ApdItem(id: item.id, name: item.name, isDetected: false);
      }
      // Kalau frame ini tidak ada kotak baru, pakai kotak terakhir.
      return ApdItem(
        id: item.id,
        name: item.name,
        isDetected: true,
        confidence: skor,
        box: cand?.box ?? item.box,
      );
    }).toList();

    state = state.copyWith(
      items: List.unmodifiable(next),
      previewAspect: aspect,
    );
  }

  void _clear() {
    _score.clear();
    _on.clear();
    state = state.copyWith(items: _emptyItems);
  }

  void reset() => _clear();
}

final deteksiProvider = NotifierProvider<DeteksiNotifier, DeteksiState>(
  DeteksiNotifier.new,
);
