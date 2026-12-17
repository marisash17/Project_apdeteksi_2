import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/apd_snapshot.dart';

/// Mengubah satu frame kamera (YUV420 di Android, BGRA di iOS) menjadi
/// gambar PNG yang sudah tegak. Kalau [mirrored] true (kamera depan),
/// gambar dibalik supaya sama dengan yang terlihat di preview.
Future<ApdSnapshot?> captureSnapshot(
  CameraImage image, {
  required int rotation,
  required bool mirrored,
}) async {
  try {
    final w = image.width;
    final h = image.height;
    final rot = ((rotation % 360) + 360) % 360;
    final swap = rot == 90 || rot == 270;
    final ow = swap ? h : w;
    final oh = swap ? w : h;
    final out = Uint8List(ow * oh * 4);

    final isYuv = image.planes.length >= 3;

    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        int r, g, b;

        if (isYuv) {
          final yP = image.planes[0];
          final uP = image.planes[1];
          final vP = image.planes[2];
          final yv = yP.bytes[y * yP.bytesPerRow + x];
          final uIdx =
              (y >> 1) * uP.bytesPerRow + (x >> 1) * (uP.bytesPerPixel ?? 1);
          final vIdx =
              (y >> 1) * vP.bytesPerRow + (x >> 1) * (vP.bytesPerPixel ?? 1);
          final u = uP.bytes[uIdx] - 128;
          final v = vP.bytes[vIdx] - 128;
          r = (yv + 1.402 * v).round().clamp(0, 255).toInt();
          g = (yv - 0.344136 * u - 0.714136 * v).round().clamp(0, 255).toInt();
          b = (yv + 1.772 * u).round().clamp(0, 255).toInt();
        } else {
          final p = image.planes[0];
          final i = y * p.bytesPerRow + x * 4;
          b = p.bytes[i];
          g = p.bytes[i + 1];
          r = p.bytes[i + 2];
        }

        int dx, dy;
        switch (rot) {
          case 90:
            dx = h - 1 - y;
            dy = x;
            break;
          case 180:
            dx = w - 1 - x;
            dy = h - 1 - y;
            break;
          case 270:
            dx = y;
            dy = w - 1 - x;
            break;
          default:
            dx = x;
            dy = y;
        }
        if (mirrored) dx = ow - 1 - dx;

        final o = (dy * ow + dx) * 4;
        out[o] = r;
        out[o + 1] = g;
        out[o + 2] = b;
        out[o + 3] = 255;
      }
    }

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      out,
      ow,
      oh,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final img = await completer.future;
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    if (data == null) return null;

    return ApdSnapshot(
      png: data.buffer.asUint8List(),
      aspect: ow / oh,
    );
  } catch (e, st) {
    debugPrint('captureSnapshot gagal: $e\n$st');
    return null;
  }
}
