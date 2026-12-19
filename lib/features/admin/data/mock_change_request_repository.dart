import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';
import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import '../domain/change_request_models.dart';
import 'change_request_repository.dart';

class MockChangeRequestRepository implements ChangeRequestRepository {
  ChangeRequestItem? _build(ChangeRequest r) {
    final att =
    MockAttendanceRepository.history.where((h) => h.id == r.attendanceId);
    if (att.isEmpty) return null;
    final a = att.first;
    final teacher =
    MockAuthRepository.accounts().where((x) => x.user.id == a.teacherId);
    return ChangeRequestItem(
      request: r,
      attendance: a,
      teacherName: teacher.isEmpty ? '-' : teacher.first.user.name,
    );
  }

  @override
  Future<List<ChangeRequestItem>> getRequests() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final list = <ChangeRequestItem>[];
    for (final r in MockAttendanceRepository.changeRequests) {
      final item = _build(r);
      if (item != null) list.add(item);
    }
    list.sort((a, b) => b.request.createdAt.compareTo(a.request.createdAt));
    return list;
  }

  @override
  Future<ChangeRequestItem> getRequest(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final r = MockAttendanceRepository.changeRequests
        .where((e) => e.id == id)
        .toList();
    final item = r.isEmpty ? null : _build(r.first);
    if (item == null) throw Exception('Permintaan tidak ditemukan');
    return item;
  }

  @override
  Future<void> applyChange({
    required String requestId,
    required List<AttendanceRecord> records,
  }) async {
    await Future.delayed(const Duration(milliseconds: 700));
    final requests = MockAttendanceRepository.changeRequests;
    final history = MockAttendanceRepository.history;
    final ri = requests.indexWhere((r) => r.id == requestId);
    if (ri < 0) throw Exception('Permintaan tidak ditemukan');
    final hi = history.indexWhere((h) => h.id == requests[ri].attendanceId);
    if (hi < 0) throw Exception('Absensi tidak ditemukan');

    history[hi] = history[hi].withRecords(records);
    requests[ri] = requests[ri].copyWith(status: ChangeRequestStatus.done);
  }

  @override
  Future<void> reject({
    required String requestId,
    required String reason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final requests = MockAttendanceRepository.changeRequests;
    final ri = requests.indexWhere((r) => r.id == requestId);
    if (ri < 0) throw Exception('Permintaan tidak ditemukan');
    requests[ri] = requests[ri]
        .copyWith(status: ChangeRequestStatus.rejected, response: reason);
  }
}