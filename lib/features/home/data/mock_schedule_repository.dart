import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import '../domain/teaching_session.dart';
import 'schedule_repository.dart';

class MockScheduleRepository implements ScheduleRepository {
  @override
  Future<TodaySchedule> getTodaySchedule() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    DateTime at(int minutes) => base.add(Duration(minutes: minutes));
    bool done(String id) => MockAttendanceRepository.submittedIds.contains(id);

    const teacher = 'Budi Santoso, S.Pd.';
    return TodaySchedule(
      serverTime: now,
      sessions: [
        TeachingSession(
          id: 's1', classId: 'c1', className: 'X IPA 1',
          subjectId: 'm1', subjectName: 'Matematika', teacherName: teacher,
          room: 'R. 101', startTime: at(-135), endTime: at(-90),
          attendanceSubmitted: true,
        ),
        TeachingSession(
          id: 's2', classId: 'c2', className: 'XI IPS 2',
          subjectId: 'm2', subjectName: 'Ekonomi', teacherName: teacher,
          room: 'R. 204', startTime: at(-45), endTime: at(10),
          attendanceSubmitted: done('s2'),
        ),
        TeachingSession(
          id: 's3', classId: 'c3', className: 'XII IPA 3',
          subjectId: 'm3', subjectName: 'Matematika Lanjut', teacherName: teacher,
          room: 'Lab. Komputer', startTime: at(16), endTime: at(61),
          attendanceSubmitted: done('s3'),
        ),
        TeachingSession(
          id: 's4', classId: 'c4', className: 'X IPA 2',
          subjectId: 'm1', subjectName: 'Matematika', teacherName: teacher,
          room: 'R. 102', startTime: at(130), endTime: at(175),
          attendanceSubmitted: done('s4'),
        ),
      ],
    );
  }
}