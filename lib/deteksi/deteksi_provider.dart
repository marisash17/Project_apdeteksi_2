import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'apd_detector.dart';
import 'apd_item.dart';

/// Skor minimum bawaan agar sebuah deteksi dianggap valid.
/// Makin rendah makin mudah terdeteksi, tapi makin banyak salah deteksi
/// (misalnya kepala telanjang terbaca helm).
const _kMinConfidence = 0.4;

/// Ambang batas khusus per kelas (menimpa [_kMinConfidence]).
/// Cara menyetel: lihat log 'RAW <kelas> conf=...'. Arahkan kamera ke orang
/// yang MEMAKAI APD lalu ke orang yang TIDAK memakainya, catat skor
/// tertinggi tiap kasus, lalu isi ambang di antara keduanya.
const _kClassMinConfidence = <String, double>{
  'apron': 0.55,
  'sepatu': 0.3, // benda kecil, skornya sering rendah
  'kacamata': 0.25, // kacamata bening skornya rendah
  'sarung_tangan': 0.6,
  'helm_las': 0.55,
};

/// Helm proyek berwarna kuning terang, sedangkan helm las penutup muka gelap.
/// Kalau sekian persen titik di dalam kotak "helm las" berwarna kuning, itu
/// dianggap helm proyek: tidak dihitung sebagai helm las (dan tidak
/// membebaskan kacamata). Naikkan angkanya kalau helm las asli ikut tersaring,
/// turunkan kalau helm proyek masih lolos. Lihat log 'helm_las kuning='.
const _kHelmKuningMin = 0.25;

/// Berapa frame berturut-turut sebuah APD harus terlihat sebelum dianggap
/// terdeteksi (menyaring tebakan nyasar yang cuma muncul sekejap).
const _kConfirmFrames = 2;

/// Jumlah frame konfirmasi khusus per kelas (menimpa [_kConfirmFrames]).
const _kClassConfirmFrames = <String, int>{
  'kacamata': 1,
};

/// Berapa frame berturut-turut item boleh "hilang" sebelum dianggap
/// tidak terdeteksi (mencegah box berkedip).
const _kHoldFrames = 3;

const _emptyItems = [
  ApdItem(id: 'apron', name: 'Apron', isDetected: false),
  ApdItem(id: 'sepatu', name: 'Sepatu', isDetected: false),
  ApdItem(id: 'kacamata', name: 'Kacamata', isDetected: false),
  ApdItem(id: 'sarung_tangan', name: 'Sarung tangan', isDetected: false),
  ApdItem(id: 'helm_las', name: 'Helm las', isDetected: false),
];

class DeteksiState {
  const DeteksiState({
    required this.items,
    this.lokasi = 'Lingkungan Praktik',
    this.cameraActive = false,
    this.previewAspect,
  });

  final List<ApdItem> items;
  final String lokasi;
  final bool cameraActive;

  /// Lebar/tinggi gambar kamera yang sudah tegak (untuk memetakan bounding box).
  final double? previewAspect;

  /// Kacamata dan helm las saling menggantikan: salah satu sudah cukup.
  static const _pengganti = {'kacamata', 'helm_las'};

  bool get _adaPengganti => items.any((i) => _pengganti.contains(i.id));

  bool get _penggantiOk =>
      items.any((i) => _pengganti.contains(i.id) && i.isDetected);

  /// Jumlah APD wajib (kacamata/helm las dihitung satu).
  int get totalCount =>
      items.where((i) => !_pengganti.contains(i.id)).length +
      (_adaPengganti ? 1 : 0);

  /// Jumlah APD wajib yang sudah terpenuhi.
  int get detectedCount =>
      items.where((i) => !_pengganti.contains(i.id) && i.isDetected).length +
      (_penggantiOk ? 1 : 0);

  bool get isComplete => totalCount > 0 && detectedCount == totalCount;

  String get alertTitle {
    if (isComplete) return 'Semua APD terdeteksi';
    if (detectedCount == 0) return 'Belum ada APD terdeteksi';

    final missing = <String>[
      for (final i in items)
        if (!_pengganti.contains(i.id) && !i.isDetected) i.name,
    ];
    if (_adaPengganti && !_penggantiOk) missing.add('Kacamata atau Helm las');
    return '${missing.first} tidak terdeteksi';
  }

  String get alertMessage =>
      '$detectedCount dari $totalCount APD wajib sudah terdeteksi';

  DeteksiState copyWith({
    List<ApdItem>? items,
    String? lokasi,
    bool? cameraActive,
    double? previewAspect,
  }) {
    return DeteksiState(
      items: items ?? this.items,
      lokasi: lokasi ?? this.lokasi,
      cameraActive: cameraActive ?? this.cameraActive,
      previewAspect: previewAspect ?? this.previewAspect,
    );
  }
}

/// Mengambil contoh warna (grid 8x8) di dalam [box] pada frame kamera, lalu
/// mengembalikan porsi titik yang berwarna kuning (0..1).
/// Koordinat [box] 0..1 terhadap gambar tegak (sudah dibalik bila [mirrored]).
double _fraksiKuning(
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

class DeteksiNotifier extends Notifier<DeteksiState> {
  final Map<String, int> _misses = {};
  final Map<String, int> _hits = {};
  bool _processing = false;

  @override
  DeteksiState build() => const DeteksiState(items: _emptyItems);

  void setCameraActive(bool value) {
    state = state.copyWith(cameraActive: value);
    if (!value) _clear();
  }

  /// Dipanggil untuk setiap frame kamera (sudah di-throttle oleh kamera).
  Future<void> processFrame(
    CameraImage image, {
    required int rotation,
    required bool mirrored,
  }) async {
    if (_processing) return; // lewati frame jika model masih bekerja
    _processing = true;
    try {
      final detector = ref.read(apdDetectorProvider);
      final results = await detector.detect(
        image,
        rotation: rotation,
        mirrored: mirrored,
      );
      final upright = rotation % 180 == 90;
      final aspect = upright
          ? image.height / image.width
          : image.width / image.height;
      _apply(results, aspect, image, rotation, mirrored);
    } catch (e, st) {
      debugPrint('Deteksi gagal: $e\n$st');
    } finally {
      _processing = false;
    }
  }

  void _apply(
    List<ApdDetection> results,
    double aspect,
    CameraImage image,
    int rotation,
    bool mirrored,
  ) {
    // Log keluaran mentah model (sebelum difilter) untuk mencari penyebab
    // APD yang tidak terdeteksi. Hanya aktif di mode debug.
    if (kDebugMode) {
      for (final d in results) {
        debugPrint('RAW ${d.id} conf=${d.confidence.toStringAsFixed(2)}');
      }
    }

    // Ambil deteksi dengan confidence tertinggi per jenis APD.
    final best = <String, ApdDetection>{};
    for (final d in results) {
      final minConf = _kClassMinConfidence[d.id] ?? _kMinConfidence;
      if (d.confidence < minConf) continue;

      // Helm proyek (kuning) bukan helm las penutup muka: abaikan.
      if (d.id == 'helm_las') {
        final kuning = _fraksiKuning(image, d.box, rotation, mirrored);
        if (kDebugMode) {
          debugPrint('helm_las kuning=${kuning.toStringAsFixed(2)}');
        }
        if (kuning >= _kHelmKuningMin) continue;
      }

      final cur = best[d.id];
      if (cur == null || d.confidence > cur.confidence) best[d.id] = d;
    }

    final next = state.items.map((item) {
      final hit = best[item.id];
      if (hit != null) {
        _misses[item.id] = 0;
        final hits = ((_hits[item.id] ?? 0) + 1).clamp(0, 5).toInt();
        _hits[item.id] = hits;
        // Belum cukup frame berturut-turut: pertahankan status lama.
        final needed = _kClassConfirmFrames[item.id] ?? _kConfirmFrames;
        if (hits < needed) return item;
        return ApdItem(
          id: item.id,
          name: item.name,
          isDetected: true,
          confidence: hit.confidence,
          box: hit.box,
        );
      }
      // Satu frame yang meleset hanya mengurangi 1, tidak mengulang dari nol.
      _hits[item.id] = ((_hits[item.id] ?? 0) - 1).clamp(0, 5).toInt();
      final miss = (_misses[item.id] ?? 0) + 1;
      _misses[item.id] = miss;
      if (item.isDetected && miss < _kHoldFrames) return item;
      return ApdItem(id: item.id, name: item.name, isDetected: false);
    }).toList();

    state = state.copyWith(
      items: List.unmodifiable(next),
      previewAspect: aspect,
    );
  }

  void _clear() {
    _misses.clear();
    _hits.clear();
    state = state.copyWith(items: _emptyItems);
  }

  void reset() => _clear();
}

final deteksiProvider = NotifierProvider<DeteksiNotifier, DeteksiState>(
  DeteksiNotifier.new,
);