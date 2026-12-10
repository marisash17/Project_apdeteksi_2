
import 'package:apdeteksi/history/domain/detection_record.dart';

class DetectionRecordModel extends DetectionRecord {
  const DetectionRecordModel({
    required super.id,
    required super.detectedAt,
    required super.isComplete,
    required super.place,
    required super.detail,
    super.status,
    super.missing,
  });

  factory DetectionRecordModel.fromMap(Map<String, dynamic> map) {
    final apron = map['apron'] == true;
    final sepatu = map['sepatu'] == true;
    final kacamata = map['kacamata'] == true;
    final sarungTangan = map['sarung_tangan'] == true;
    final helmLas = map['helm_las'] == true;

    // Simpan ID APD, bukan nama tampilannya.
    final missing = <String>[];

    if (!apron) missing.add('apron');
    if (!sepatu) missing.add('sepatu');
    if (!sarungTangan) missing.add('sarung_tangan');

    // Kacamata dan helm las merupakan alternatif pelindung mata.
    if (!kacamata && !helmLas) {
      missing.add('kacamata');
      missing.add('helm_las');
    }

    final status = map['status']?.toString() ?? '';

    final namaKurang = <String>[];
    if (!apron) namaKurang.add('Apron');
    if (!sepatu) namaKurang.add('Sepatu Safety');
    if (!sarungTangan) namaKurang.add('Sarung Tangan');
    if (!kacamata && !helmLas) {
      namaKurang.add('Kacamata atau Helm Las');
    }

    final detail = namaKurang.isEmpty
        ? 'Seluruh APD wajib terdeteksi'
        : '${namaKurang.join(', ')} tidak terdeteksi';

    return DetectionRecordModel(
      id: map['id'].toString(),
      detectedAt: DateTime.parse(map['waktu'].toString()).toLocal(),
      isComplete: status == 'LENGKAP',
      place: map['lokasi']?.toString() ?? 'Lingkungan Praktik',
      detail: detail,
      status: status,
      missing: missing,
    );
  }
}
