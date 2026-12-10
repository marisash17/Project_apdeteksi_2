import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'apd_detector.dart';
import 'apd_item.dart';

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

/// Mengambil contoh warna (grid 8x8) di dalam [box] pada frame kamera, lalu
/// mengembalikan porsi titik yang berwarna kuning (0..1).
/// Koordinat [box] 0..1 terhadap gambar tegak (sudah dibalik bila [mirrored]).
double _fraksiKuning(
  CameraImage image,
  ApdBoundingBox box,
  int rotation,
  bool mirrored,
) {
  final sw = image.width, sh = image.height;
  final tegak = rotation % 180 == 90;
  final uw = tegak ? sh : sw;
  final uh = tegak ? sw : sh;
  final isYuv = image.planes.length >= 3;

  var kuning = 0, total = 0;
  for (var gy = 0; gy < 8; gy++) {
    for (var gx = 0; gx < 8; gx++) {
      var nx = box.left + (gx + 0.5) / 8 * box.width;
      final ny = box.top + (gy + 0.5) / 8 * box.height;
      if (mirrored) nx = 1.0 - nx;
      final ux = (nx * uw).floor().clamp(0, uw - 1);
      final uy = (ny * uh).floor().clamp(0, uh - 1);

      // Gambar tegak -> koordinat sensor (sama dengan pemrosesan model).
      int sx, sy;
      switch (rotation) {
        case 90:
          sx = uy;
          sy = sh - 1 - ux;
          break;
        case 180:
          sx = sw - 1 - ux;
          sy = sh - 1 - uy;
          break;
        case 270:
          sx = sw - 1 - uy;
          sy = ux;
          break;
        default:
          sx = ux;
          sy = uy;
      }

      double r, g, b;
      if (isYuv) {
        final yP = image.planes[0], uP = image.planes[1], vP = image.planes[2];
        final yy = yP.bytes[sy * yP.bytesPerRow + sx];
        final ui =
            (sy >> 1) * uP.bytesPerRow + (sx >> 1) * (uP.bytesPerPixel ?? 1);
        final vi =
            (sy >> 1) * vP.bytesPerRow + (sx >> 1) * (vP.bytesPerPixel ?? 1);
        final u = uP.bytes[ui] - 128;
        final v = vP.bytes[vi] - 128;
        r = yy + 1.402 * v;
        g = yy - 0.344136 * u - 0.714136 * v;
        b = yy + 1.772 * u;
      } else {
        final p = image.planes[0];
        final i = sy * p.bytesPerRow + sx * 4;
        b = p.bytes[i].toDouble();
        g = p.bytes[i + 1].toDouble();
        r = p.bytes[i + 2].toDouble();
      }

      total++;
      // Kuning: merah dan hijau tinggi dan berdekatan, biru jauh lebih rendah.
      if (r > 130 && g > 0.7 * r && b < 0.5 * g) kuning++;
    }
  }
  return total == 0 ? 0 : kuning / total;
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
        final kuning = _fraksiKuning(image, d.box, rotation, mirrored);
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
