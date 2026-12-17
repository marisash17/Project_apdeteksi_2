import 'dart:typed_data';

/// Gambar hasil scan (sudah tegak) beserta rasio lebar/tingginya.
class ApdSnapshot {
  const ApdSnapshot({required this.png, required this.aspect});

  final Uint8List png;

  /// lebar / tinggi gambar tegak, dipakai untuk memetakan bounding box.
  final double aspect;
}
