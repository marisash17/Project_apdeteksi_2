import 'package:camera/camera.dart';

import '../entities/apd_detection.dart';

/// Kontrak detektor. Implementasi nyata (TFLite/YOLO on-device atau API)
/// cukup mengisi [detect].
abstract class ApdDetector {
  Future<void> load();

  /// Jalankan model pada satu frame kamera.
  ///
  /// Box yang dikembalikan harus ternormalisasi 0..1 terhadap gambar TEGAK
  /// (setelah diputar sebesar [rotation] derajat). Jika [mirrored] true
  /// (kamera depan), balik sumbu X supaya cocok dengan preview.
  Future<List<ApdDetection>> detect(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  });

  void dispose();
}
