
import 'package:apdeteksi/services/api_service.dart';
import 'package:apdeteksi/history/data/detection_record_model.dart';

abstract class HistoryDataSource {
  Future<List<DetectionRecordModel>> fetchRecords();
  Future<void> deleteRecord(String id);
}

class HistoryApiDataSource implements HistoryDataSource {
  @override
  Future<List<DetectionRecordModel>> fetchRecords() async {
    final data = await ApiService.getDeteksi();

    return data
        .map((item) => DetectionRecordModel.fromMap(
              item as Map<String, dynamic>,
            ))
        .toList();
  }

  @override
  Future<void> deleteRecord(String id) async {
    await ApiService.hapusDeteksi(id);
  }
}
