import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';
import '../domain/history_models.dart';
import 'history_repository.dart';

class MockHistoryRepository implements HistoryRepository {
  @override
  Future<List<HistoryEntry>> getHistory(String teacherId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final list = <HistoryEntry>[];

    for (final h in MockAttendanceRepository.history) {
      if (h.teacherId != teacherId) continue;
      final reqs = MockAttendanceRepository.changeRequests
          .where((r) => r.attendanceId == h.id)
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      list.add(HistoryEntry(
        attendance: h,
        changeRequested:
        reqs.any((r) => r.status == ChangeRequestStatus.pending),
        latest: reqs.isEmpty ? null : reqs.last,
      ));
    }

    list.sort((a, b) {
      final d = b.attendance.date.compareTo(a.attendance.date);
      return d != 0
          ? d
          : b.attendance.startMin.compareTo(a.attendance.startMin);
    });
    return list;
  }

  @override
  Future<void> requestChange({
    required String attendanceId,
    required String reason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final requests = MockAttendanceRepository.changeRequests;
    requests.add(ChangeRequest(
      id: 'r${requests.length + 1}',
      attendanceId: attendanceId,
      reason: reason,
      createdAt: DateTime.now(),
    ));
  }
}