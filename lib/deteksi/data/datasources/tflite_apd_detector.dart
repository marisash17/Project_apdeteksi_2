import 'dart:isolate';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../../domain/entities/apd_detection.dart';
import '../../domain/entities/apd_item.dart';
import '../../domain/repositories/apd_detector.dart';

/// Lokasi model hasil export YOLOv8 (lihat README langkah konversi).
const String kModelAsset = 'assets/models/best_float32.tflite';

/// Urutan kelas HARUS sama dengan data.yaml saat training:
/// 0 apron, 1 gloves, 2 shoes, 3 helmet, 4 glasses.
const List<String> _kClassIds = [
  'apron',
  'sarung_tangan',
  'sepatu',
  'helm_las',
  'kacamata',
];

/// Lantai skor di detektor, urutan SAMA dengan [_kClassIds].
/// Sengaja rendah: keputusan "terdeteksi atau tidak" diambil di provider
/// (ambang ON/OFF per kelas). Kalau lantai ini lebih tinggi dari ambang
/// provider, deteksi lemah terbuang sebelum sampai ke provider.
const List<double> _kClassThreshold = [0.15, 0.15, 0.15, 0.15, 0.15];

/// Matikan (false) di rilis. Saat true, log timing dan skor per kelas dicetak.
const bool _kDebug = true;

/// Saklar uji. Kalau deteksi tidak jalan, coba ubah satu per satu:
/// false = pakai cara lama yang sudah terbukti jalan (di thread utama).
const bool _kIsolateInference = true;
const bool _kFlatInput = true;

/// Coba pakai GPU HP. Kalau gagal dimuat, otomatis kembali ke CPU.
/// Saat GPU dipakai, model dijalankan di thread utama.
const bool _kUseGpu = false;

/// NMS dalam kelas yang sama.
const double _kIouThreshold = 0.45;

/// NMS antar kelas: kalau dua box beda kelas menumpuk hampir sama persis,
/// simpan yang skornya lebih tinggi (mengurangi sepatu terbaca helm, dsb).
const double _kCrossClassIou = 0.80;

/// YOLOv8 TFLite berjalan langsung di HP (tanpa server).
class TfliteApdDetector implements ApdDetector {
  Interpreter? _interpreter;
  IsolateInterpreter? _iso;
  bool _usingGpu = false;
  int _inW = 640, _inH = 640;
  int _frameCount = 0;
  // true bila input model berbentuk [1, 3, H, W] (channel di depan).
  bool _nchw = false;
  // Bentuk output: [1, 4+nc, N] (umum) atau [1, N, 4+nc].
  List<int> _outShape = const [1, 9, 8400];
  // Buffer output dipakai ulang tiap frame supaya tidak memicu GC besar.
  List<List<List<double>>>? _outBuf;

  @override
  Future<void> load() async {
    try {
      Interpreter? it;
      if (_kUseGpu) {
        try {
          final gpuOptions = InterpreterOptions()..addDelegate(GpuDelegateV2());
          it = await Interpreter.fromAsset(kModelAsset, options: gpuOptions);
          _usingGpu = true;
          debugPrint('Model dimuat dengan GPU delegate');
        } catch (e) {
          debugPrint('GPU delegate gagal ($e), pakai CPU');
          _usingGpu = false;
        }
      }
      it ??= await Interpreter.fromAsset(
        kModelAsset,
        options: InterpreterOptions()..threads = 4,
      );
      final inShape = it.getInputTensor(0).shape; // [1,H,W,3] atau [1,3,H,W]
      _nchw = inShape.length == 4 && inShape[1] == 3;
      _inH = _nchw ? inShape[2] : inShape[1];
      _inW = _nchw ? inShape[3] : inShape[2];
      _outShape = it.getOutputTensor(0).shape;
      _outBuf = List.generate(
        1,
        (_) =>
            List.generate(_outShape[1], (_) => List.filled(_outShape[2], 0.0)),
      );
      _interpreter = it;
      if (!_usingGpu) {
        _iso = await IsolateInterpreter.create(address: it.address);
      }
      debugPrint(
        'Model dimuat: gpu=$_usingGpu in=$inShape (${it.getInputTensor(0).type}) '
        'out=$_outShape (${it.getOutputTensor(0).type})',
      );
    } catch (e, st) {
      debugPrint('Gagal memuat model $kModelAsset: $e\n$st');
    }
  }

  @override
  Future<List<ApdDetection>> detect(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  }) async {
    final it = _interpreter;
    final output = _outBuf;
    if (it == null || output == null) {
      if (_frameCount++ % 20 == 0) {
        debugPrint('Deteksi dilewati: model belum/gagal dimuat');
      }
      return const [];
    }
    final sw = Stopwatch()..start();

    final uprightW = rotation % 180 == 90 ? image.height : image.width;
    final uprightH = rotation % 180 == 90 ? image.width : image.height;

    // Letterbox: skala seragam + padding agar rasio gambar tetap.
    final scale = math.min(_inW / uprightW, _inH / uprightH);
    final newW = uprightW * scale;
    final newH = uprightH * scale;
    final padX = (_inW - newW) / 2;
    final padY = (_inH - newH) / 2;

    // Salin data frame lalu proses di isolate lain supaya UI tidak macet.
    final args = _PreArgs(
      planes: [for (final p in image.planes) p.bytes],
      bytesPerRow: [for (final p in image.planes) p.bytesPerRow],
      bytesPerPixel: [for (final p in image.planes) p.bytesPerPixel ?? 1],
      width: image.width,
      height: image.height,
      isBgra: image.format.group == ImageFormatGroup.bgra8888,
      rotation: rotation,
      uw: uprightW,
      uh: uprightH,
      scale: scale,
      padX: padX,
      padY: padY,
      inW: _inW,
      inH: _inH,
      nchw: _nchw,
    );
    final input = await _preprocessInIsolate(args);
    final tPre = sw.elapsedMilliseconds;

    if (_kDebug && _frameCount % 5 == 0) {
      // Rata-rata input: ~0.447 tetap = gambar kosong/tidak terisi.
      // Nilai < 0.2 atau tidak berubah = kamera bermasalah / frame gelap.
      var sum = 0.0, n = 0;
      for (var i = 0; i < input.length; i += 997) {
        sum += input[i];
        n++;
      }
      debugPrint(
        'DEBUG frame=${image.width}x${image.height} fmt=${image.format.group} '
        'planes=${image.planes.length} rot=$rotation mirrored=$mirrored '
        'inputMean=${(sum / n).toStringAsFixed(3)} '
        'in=${_inW}x$_inH nchw=$_nchw out=$_outShape',
      );
    }

    final isChannelsFirst = _outShape[1] < _outShape[2];

    final nestedShape = _nchw ? [1, 3, _inH, _inW] : [1, _inH, _inW, 3];
    final Object modelInput = _kFlatInput
        ? input.buffer.asUint8List()
        : input.reshape(nestedShape);
    final iso = _iso;
    if (_kIsolateInference && !_usingGpu && iso != null) {
      await iso.run(modelInput, output);
    } else {
      it.run(modelInput, output);
    }

    final tInfer = sw.elapsedMilliseconds - tPre;

    final rows = _outShape[isChannelsFirst ? 2 : 1]; // jumlah kandidat
    final attrs = _outShape[isChannelsFirst ? 1 : 2]; // 4 + jumlah kelas
    final nc = attrs - 4;
    double at(int a, int i) =>
        isChannelsFirst ? output[0][a][i] : output[0][i][a];

    final cands = <_Cand>[];
    var maxScore = 0.0;
    final perClassMax = List<double>.filled(nc, 0.0);
    for (var i = 0; i < rows; i++) {
      var best = -1, bestScore = 0.0;
      for (var c = 0; c < nc; c++) {
        final s = at(4 + c, i);
        if (s > perClassMax[c]) perClassMax[c] = s;
        if (s > bestScore) {
          bestScore = s;
          best = c;
        }
      }
      if (bestScore > maxScore) maxScore = bestScore;
      if (best < 0 || best >= _kClassIds.length) continue;
      if (bestScore < _kClassThreshold[best]) continue;

      var cx = at(0, i), cy = at(1, i), w = at(2, i), h = at(3, i);
      // Sebagian export memberi koordinat 0..1, sebagian dalam piksel.
      if (math.max(math.max(cx, cy), math.max(w, h)) <= 1.5) {
        cx *= _inW;
        cy *= _inH;
        w *= _inW;
        h *= _inH;
      }
      // Dari koordinat letterbox -> 0..1 terhadap gambar tegak.
      var left = (cx - w / 2 - padX) / newW;
      var top = (cy - h / 2 - padY) / newH;
      var right = (cx + w / 2 - padX) / newW;
      var bottom = (cy + h / 2 - padY) / newH;
      left = left.clamp(0.0, 1.0);
      top = top.clamp(0.0, 1.0);
      right = right.clamp(0.0, 1.0);
      bottom = bottom.clamp(0.0, 1.0);
      if (right <= left || bottom <= top) continue;

      cands.add(_Cand(best, bestScore, left, top, right, bottom));
    }

    final kept = _nms(cands);
    if (_kDebug && _frameCount % 5 == 0) {
      debugPrint(
        'Deteksi: ${sw.elapsedMilliseconds} ms (preprocess $tPre ms, model $tInfer ms), '
        'skorMax=${maxScore.toStringAsFixed(2)}, '
        'kandidat=${cands.length}, lolos=${kept.length}',
      );
      final per = [
        for (var c = 0; c < nc; c++)
          '${c < _kClassIds.length ? _kClassIds[c] : 'cls$c'}='
              '${perClassMax[c].toStringAsFixed(2)}',
      ].join(' ');
      debugPrint('DEBUG skor per kelas: $per (nc=$nc, rows=$rows)');
    }
    _frameCount++;

    return [
      for (final c in kept)
        ApdDetection(
          id: _kClassIds[c.cls],
          confidence: c.score,
          box: ApdBoundingBox(
            // Preview kamera depan tampil seperti cermin -> balik sumbu X.
            left: mirrored ? 1.0 - c.right : c.left,
            top: c.top,
            width: c.right - c.left,
            height: c.bottom - c.top,
          ),
        ),
    ];
  }

  /// NMS dalam kelas yang sama, lalu NMS antar kelas untuk box yang
  /// menumpuk hampir identik (mis. sepatu terbaca juga sebagai helm).
  List<_Cand> _nms(List<_Cand> cands) {
    cands.sort((a, b) => b.score.compareTo(a.score));
    final kept = <_Cand>[];
    for (final c in cands) {
      var suppressed = false;
      for (final k in kept) {
        final iou = _iou(k, c);
        if (k.cls == c.cls ? iou > _kIouThreshold : iou > _kCrossClassIou) {
          suppressed = true;
          break;
        }
      }
      if (!suppressed) kept.add(c);
    }
    return kept;
  }

  double _iou(_Cand a, _Cand b) {
    final l = math.max(a.left, b.left), t = math.max(a.top, b.top);
    final r = math.min(a.right, b.right), bt = math.min(a.bottom, b.bottom);
    final inter = math.max(0.0, r - l) * math.max(0.0, bt - t);
    final ua =
        (a.right - a.left) * (a.bottom - a.top) +
        (b.right - b.left) * (b.bottom - b.top) -
        inter;
    return ua <= 0 ? 0 : inter / ua;
  }

  @override
  void dispose() {
    _iso?.close();
    _interpreter?.close();
  }
}

/// Parameter untuk preprocessing di isolate (hanya data biasa, bisa dikirim).
class _PreArgs {
  _PreArgs({
    required this.planes,
    required this.bytesPerRow,
    required this.bytesPerPixel,
    required this.width,
    required this.height,
    required this.isBgra,
    required this.rotation,
    required this.uw,
    required this.uh,
    required this.scale,
    required this.padX,
    required this.padY,
    required this.inW,
    required this.inH,
    required this.nchw,
  });
  final List<Uint8List> planes;
  final List<int> bytesPerRow, bytesPerPixel;
  final int width, height, rotation, uw, uh, inW, inH;
  final bool isBgra, nchw;
  final double scale, padX, padY;
}

/// Dibuat di luar kelas supaya closure HANYA membawa [a] (data biasa),
/// bukan objek detektor/Interpreter yang tidak bisa dikirim antar isolate.
Future<Float32List> _preprocessInIsolate(_PreArgs a) =>
    Isolate.run(() => _preprocess(a));

/// Ubah frame kamera -> tensor RGB float32 (0..1), diputar tegak + letterbox.
/// Berjalan di isolate terpisah.
Float32List _preprocess(_PreArgs a) {
  final inW = a.inW, inH = a.inH, nchw = a.nchw;
  final out = Float32List(inW * inH * 3)
    ..fillRange(0, inW * inH * 3, 114 / 255);
  final sw = a.width, sh = a.height;
  final isBgra = a.isBgra;

  final yB = a.planes[0], yR = a.bytesPerRow[0];
  final uB = isBgra ? null : a.planes[1],
      uR = a.bytesPerRow[1],
      uP = a.bytesPerPixel[1];
  final vB = isBgra ? null : a.planes[2],
      vR = a.bytesPerRow[2],
      vP = a.bytesPerPixel[2];

  final x0 = a.padX.round(), y0 = a.padY.round();
  final x1 = (a.padX + a.uw * a.scale).round().clamp(0, inW);
  final y1 = (a.padY + a.uh * a.scale).round().clamp(0, inH);

  for (var oy = y0; oy < y1; oy++) {
    for (var ox = x0; ox < x1; ox++) {
      // Posisi piksel pada gambar tegak.
      final ux = ((ox - a.padX) / a.scale).floor().clamp(0, a.uw - 1);
      final uy = ((oy - a.padY) / a.scale).floor().clamp(0, a.uh - 1);

      // Gambar tegak -> koordinat sensor.
      int sx, sy;
      switch (a.rotation) {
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
      if (isBgra) {
        final p = sy * yR + sx * 4;
        b = yB[p].toDouble();
        g = yB[p + 1].toDouble();
        r = yB[p + 2].toDouble();
      } else {
        final yy = yB[sy * yR + sx];
        final ui = (sy >> 1) * uR + (sx >> 1) * uP;
        final vi = (sy >> 1) * vR + (sx >> 1) * vP;
        final uu = uB![ui] - 128;
        final vv = vB![vi] - 128;
        r = yy + 1.402 * vv;
        g = yy - 0.344136 * uu - 0.714136 * vv;
        b = yy + 1.772 * uu;
      }
      if (nchw) {
        final plane = inW * inH;
        final o = oy * inW + ox;
        out[o] = r.clamp(0, 255) / 255.0;
        out[plane + o] = g.clamp(0, 255) / 255.0;
        out[2 * plane + o] = b.clamp(0, 255) / 255.0;
      } else {
        final o = (oy * inW + ox) * 3;
        out[o] = r.clamp(0, 255) / 255.0;
        out[o + 1] = g.clamp(0, 255) / 255.0;
        out[o + 2] = b.clamp(0, 255) / 255.0;
      }
    }
  }
  return out;
}

class _Cand {
  _Cand(this.cls, this.score, this.left, this.top, this.right, this.bottom);
  final int cls;
  final double score;
  final double left, top, right, bottom;
}
