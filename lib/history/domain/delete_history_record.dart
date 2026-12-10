import 'package:apdeteksi/history/domain/history_repository.dart';

class DeleteHistoryRecord {
  final HistoryRepository _repository;
  const DeleteHistoryRecord(this._repository);

  Future<void> call(String id) => _repository.deleteRecord(id);
}