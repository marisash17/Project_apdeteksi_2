class DetectionRecord {
  final String id;
  final DateTime detectedAt;
  final bool isComplete;
  final String place;
  final String detail;
  final String status; // LENGKAP / PERINGATAN / BAHAYA
  final List<String> missing;

  const DetectionRecord({
    required this.id,
    required this.detectedAt,
    required this.isComplete,
    required this.place,
    required this.detail,
    this.status = '',
    this.missing = const [],
  });
}

enum HistoryFilter { all, complete, incomplete }
