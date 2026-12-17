/// Rule-based system dengan forward chaining (aturan sama dengan versi Python).
enum StatusApd { lengkap, peringatan, bahaya }

extension StatusApdLabel on StatusApd {
  String get label => name.toUpperCase();
}

class Aturan {
  const Aturan(this.id, this.jika, this.maka);
  final String id;
  final List<String> jika; // awalan 'NOT ' hanya dipakai pada fakta dasar
  final String maka;

  String get teks => '$id: IF ${jika.join(' AND ')} THEN $maka';
}

const kAturan = <Aturan>[
  Aturan('R1', ['helm_las'], 'head_protected'),
  Aturan('R2', ['kacamata'], 'eye_protected'),
  Aturan('R3', ['sarung_tangan'], 'hand_protected'),
  Aturan('R4', ['apron'], 'body_protected'),
  Aturan('R5', ['sepatu'], 'foot_protected'),
  Aturan('R6', ['NOT helm_las'], 'missing_helmet'),
  Aturan('R7', ['NOT kacamata'], 'missing_glasses'),
  Aturan('R8', ['NOT sarung_tangan'], 'missing_gloves'),
  Aturan('R9', ['NOT apron'], 'missing_apron'),
  Aturan('R10', ['NOT sepatu'], 'missing_shoes'),
  Aturan('R11', ['head_protected', 'eye_protected'], 'head_face_ok'),
  Aturan('R12', ['hand_protected', 'body_protected'], 'upper_body_ok'),
  Aturan('R13', ['head_face_ok', 'upper_body_ok', 'foot_protected'], 'status_lengkap'),
  Aturan('R14', ['missing_helmet'], 'status_bahaya'),
  Aturan('R15', ['missing_glasses'], 'status_bahaya'),
  Aturan('R16', ['missing_gloves'], 'status_bahaya'),
  Aturan('R17', ['head_face_ok', 'hand_protected', 'missing_apron'], 'status_peringatan'),
  Aturan('R18', ['head_face_ok', 'hand_protected', 'missing_shoes'], 'status_peringatan'),
];

const kNamaApd = <String, String>{
  'helm_las': 'Helm las',
  'kacamata': 'Kacamata',
  'sarung_tangan': 'Sarung tangan',
  'apron': 'Apron',
  'sepatu': 'Sepatu',
};

const kRekomendasi = <String, String>{
  'helm_las': 'Gunakan helm/pelindung kepala.',
  'kacamata': 'Gunakan kacamata/pelindung mata.',
  'sarung_tangan': 'Gunakan sarung tangan las.',
  'apron': 'Gunakan apron pelindung badan.',
  'sepatu': 'Gunakan sepatu keselamatan.',
};

class HasilInferensi {
  const HasilInferensi(this.status, this.jejak, this.kurang);
  final StatusApd status;
  final List<Aturan> jejak;
  final List<String> kurang; // id APD yang tidak terdeteksi
}

HasilInferensi forwardChain(Set<String> fakta) {
  final memori = {...fakta};
  final terpakai = <String>{};
  final jejak = <Aturan>[];
  var berubah = true;
  while (berubah) {
    berubah = false;
    for (final r in kAturan) {
      if (terpakai.contains(r.id)) continue;
      final cocok = r.jika.every(
        (c) => c.startsWith('NOT ') ? !memori.contains(c.substring(4)) : memori.contains(c),
      );
      if (!cocok) continue;
      terpakai.add(r.id);
      if (memori.add(r.maka)) {
        jejak.add(r);
        berubah = true;
      }
    }
  }
  final status = memori.contains('status_bahaya')
      ? StatusApd.bahaya
      : memori.contains('status_peringatan')
          ? StatusApd.peringatan
          : memori.contains('status_lengkap')
              ? StatusApd.lengkap
              : StatusApd.bahaya;
  return HasilInferensi(
    status,
    jejak,
    kNamaApd.keys.where((k) => !fakta.contains(k)).toList(),
  );
}
