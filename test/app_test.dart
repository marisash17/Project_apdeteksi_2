import 'package:flutter_test/flutter_test.dart';

import 'package:apdeteksi/deteksi/domain/usecases/forward_chaining.dart';

void main() {
  test('semua APD terdeteksi menghasilkan status lengkap', () {
    final hasil = forwardChain({
      'apron',
      'sepatu',
      'kacamata',
      'helm_las',
      'sarung_tangan',
    });
    expect(hasil.status, StatusApd.lengkap);
  });
}
