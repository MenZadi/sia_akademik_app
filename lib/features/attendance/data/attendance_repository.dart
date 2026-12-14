import '../domain/attendance_models.dart';

abstract interface class AttendanceRepository {
  Future<AttendanceSheet> getSheet(String sessionId);
  Future<SubmitResult> submit(AttendanceSubmission submission);
}