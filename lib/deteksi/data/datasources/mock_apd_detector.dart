import 'dart:math' as math;

import 'package:camera/camera.dart';

import '../../domain/entities/apd_detection.dart';
import '../../domain/entities/apd_item.dart';
import '../../domain/repositories/apd_detector.dart';

/// Detektor TIRUAN untuk mengembangkan tampilan bounding box tanpa model/server.
///
/// Tidak membaca isi gambar kamera: kotak muncul bertahap (helm -> kacamata ->
/// apron -> sarung tangan -> sepatu) lalu sedikit bergoyang supaya terlihat
/// "hidup". Saat model asli siap, cukup ganti satu baris di
/// [apdDetectorProvider] dengan detektor sungguhan.
class MockApdDetector implements ApdDetector {
  DateTime? _start;
  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);

  /// id APD -> (kotak dasar ternormalisasi, detik mulai muncul)
  static const _layout = <String, (ApdBoundingBox, double)>{
    'helm_las': (
      ApdBoundingBox(left: 0.34, top: 0.12, width: 0.32, height: 0.14),
      0.0,
    ),
    'kacamata': (
      ApdBoundingBox(left: 0.38, top: 0.28, width: 0.24, height: 0.07),
      1.5,
    ),
    'apron': (
      ApdBoundingBox(left: 0.28, top: 0.38, width: 0.44, height: 0.27),
      3.0,
    ),
    'sarung_tangan': (
      ApdBoundingBox(left: 0.14, top: 0.52, width: 0.14, height: 0.10),
      4.5,
    ),
    'sepatu': (
      ApdBoundingBox(left: 0.30, top: 0.82, width: 0.40, height: 0.10),
      6.0,
    ),
  };

  @override
  Future<void> load() async {}

  @override
  Future<List<ApdDetection>> detect(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  }) async {
    final now = DateTime.now();
    // Kamera baru dinyalakan lagi (ada jeda) -> mulai urutan dari awal.
    if (_start == null || now.difference(_lastCall).inSeconds >= 2) {
      _start = now;
    }
    _lastCall = now;

    final t = now.difference(_start!).inMilliseconds / 1000.0;
    final out = <ApdDetection>[];

    var i = 0;
    for (final entry in _layout.entries) {
      i++;
      final (base, appearAt) = entry.value;
      if (t < appearAt) continue;

      final wobbleX = math.sin(t * 2 + i) * 0.008;
      final wobbleY = math.cos(t * 1.7 + i) * 0.008;
      var left = base.left + wobbleX;
      if (mirrored) left = 1.0 - left - base.width;

      out.add(
        ApdDetection(
          id: entry.key,
          confidence: 0.88 + 0.08 * math.sin(t * 1.3 + i),
          box: ApdBoundingBox(
            left: left,
            top: base.top + wobbleY,
            width: base.width,
            height: base.height,
          ),
        ),
      );
    }
    return out;
  }

  @override
  void dispose() {}
}
