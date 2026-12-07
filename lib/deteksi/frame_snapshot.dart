import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'apd_item.dart';

const _kGreenIcon = Color(0xFF3FAE5A);
const _kGreenDark = Color(0xFF2E8B3D);
const _kRed = Color(0xFFE5484D);

/// Gambar hasil scan (sudah tegak) beserta rasio lebar/tingginya.
class ApdSnapshot {
  const ApdSnapshot({required this.png, required this.aspect});

  final Uint8List png;

  /// lebar / tinggi gambar tegak, dipakai untuk memetakan bounding box.
  final double aspect;
}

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

/// Menampilkan gambar hasil scan dengan bounding box di atasnya.
/// Isi area induknya (latar hitam), gambar diletakkan di tengah tanpa
/// terpotong.
class ApdSnapshotView extends StatelessWidget {
  const ApdSnapshotView({
    super.key,
    required this.snapshot,
    required this.items,
  });

  final ApdSnapshot snapshot;
  final List<ApdItem> items;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: AspectRatio(
          aspectRatio: snapshot.aspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(
                snapshot.png,
                fit: BoxFit.fill,
                gaplessPlayback: true,
              ),
              CustomPaint(painter: _SnapshotBoxPainter(items)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SnapshotBoxPainter extends CustomPainter {
  _SnapshotBoxPainter(this.items);
  final List<ApdItem> items;

  @override
  void paint(Canvas canvas, Size size) {
    for (final item in items) {
      final box = item.box;
      if (box == null) continue;

      final color = item.isDetected ? _kGreenIcon : _kRed;
      final rect = Rect.fromLTWH(
        box.left * size.width,
        box.top * size.height,
        box.width * size.width,
        box.height * size.height,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

      canvas.drawRRect(rrect, Paint()..color = color.withValues(alpha: 0.12));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final label = item.isDetected
          ? '${item.boxLabel} ${item.confidenceCompact}'
          : '${item.boxLabel}: Tidak sesuai';

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);

      const padX = 7.0;
      const padY = 3.0;
      final lw = tp.width + padX * 2;
      final lh = tp.height + padY * 2;
      var top = rect.top - lh - 3;
      if (top < 0) top = rect.top + 3;
      var left = rect.left;
      if (left + lw > size.width) left = size.width - lw;
      if (left < 0) left = 0;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, lw, lh),
          const Radius.circular(10),
        ),
        Paint()..color = item.isDetected ? _kGreenDark : _kRed,
      );
      tp.paint(canvas, Offset(left + padX, top + padY));
    }
  }

  @override
  bool shouldRepaint(covariant _SnapshotBoxPainter old) => old.items != items;
}