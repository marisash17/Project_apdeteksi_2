import 'package:camera/camera.dart';

import '../../domain/entities/apd_detection.dart';
import '../../domain/repositories/apd_detector.dart';

/// Placeholder: belum ada model, jadi tidak mendeteksi apa pun.
/// Ganti dengan detektor sungguhan di [apdDetectorProvider].
class StubApdDetector implements ApdDetector {
  @override
  Future<void> load() async {}

  @override
  Future<List<ApdDetection>> detect(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  }) async =>
      const [];

  @override
  void dispose() {}
}
