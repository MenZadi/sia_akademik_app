import 'package:sia_akademik/features/admin/data/mock_schedule_admin_repository.dart';
import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import '../domain/teaching_session.dart';
import 'schedule_repository.dart';

/// Membaca jadwal buatan admin (mock), lalu menyaring milik guru + hari ini.
/// Id sesi = id slot. Di backend nanti, sesi dibuat dari slot + tanggal.
class MockScheduleRepository implements ScheduleRepository {
  @override
  Future<TodaySchedule> getTodaySchedule(String teacherId) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final now = DateTime.now();
    DateTime at(int minutes) =>
        DateTime(now.year, now.month, now.day).add(Duration(minutes: minutes));

    final slots = MockScheduleAdminRepository.allSlots()
        .where((s) => s.teacher.id == teacherId && s.day == now.weekday);

    return TodaySchedule(
      serverTime: now,
      sessions: [
        for (final s in slots)
          TeachingSession(
            id: s.id,
            classId: s.classItem.id,
            className: s.classItem.name,
            subjectId: s.subject.id,
            subjectName: s.subject.name,
            teacherName: s.teacher.name,
            room: s.room,
            startTime: at(s.startMin),
            endTime: at(s.endMin),
            attendanceSubmitted:
            MockAttendanceRepository.submittedIds.contains(s.id),
          ),
      ],
    );
  }
}