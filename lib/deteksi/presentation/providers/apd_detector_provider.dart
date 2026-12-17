import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/mock_apd_detector.dart';
import '../../data/datasources/tflite_apd_detector.dart';
import '../../domain/repositories/apd_detector.dart';

final apdDetectorProvider = Provider<ApdDetector>((ref) {
  // Jalankan dengan: flutter run --dart-define=USE_MOCK=true
  // untuk memakai detektor tiruan (kotak palsu, tanpa model).
  // Tanpa flag itu, yang dipakai adalah detektor TFLite sungguhan.
  const useMock = bool.fromEnvironment('USE_MOCK');
  final ApdDetector detector =
      useMock ? MockApdDetector() : TfliteApdDetector();
  detector.load();
  ref.onDispose(detector.dispose);
  return detector;
});
