import 'apd_item.dart';

/// Satu hasil deteksi dari model AI.
/// [id] harus salah satu: apron, sepatu, kacamata, sarung_tangan, helm_las.
class ApdDetection {
  const ApdDetection({
    required this.id,
    required this.confidence,
    required this.box,
  });

  final String id;
  final double confidence; // 0.0 - 1.0
  final ApdBoundingBox box;
}
