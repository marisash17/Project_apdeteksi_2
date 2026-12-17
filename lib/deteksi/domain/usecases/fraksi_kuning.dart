import 'package:camera/camera.dart';

import '../entities/apd_item.dart';

/// Mengambil contoh warna (grid 8x8) di dalam [box] pada frame kamera, lalu
/// mengembalikan porsi titik yang berwarna kuning (0..1).
/// Koordinat [box] 0..1 terhadap gambar tegak (sudah dibalik bila [mirrored]).
double fraksiKuning(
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
