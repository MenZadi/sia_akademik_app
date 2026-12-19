import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';

/// Permintaan guru beserta absensi yang dimaksud.
class ChangeRequestItem {
  const ChangeRequestItem({
    required this.request,
    required this.attendance,
    required this.teacherName,
  });
  final ChangeRequest request;
  final SubmittedAttendance attendance;
  final String teacherName;
}