import 'package:flutter/material.dart';

import '../../domain/entities/apd_item.dart';
import '../../domain/entities/apd_snapshot.dart';

const _kGreenIcon = Color(0xFF3FAE5A);
const _kGreenDark = Color(0xFF2E8B3D);
const _kRed = Color(0xFFE5484D);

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
