import '../domain/history_models.dart';

abstract interface class HistoryRepository {
  Future<List<HistoryEntry>> getHistory(String teacherId);
  Future<void> requestChange({
    required String attendanceId,
    required String reason,
  });
}