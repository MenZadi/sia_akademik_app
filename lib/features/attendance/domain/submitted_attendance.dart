import 'package:sia_akademik/shared/models/enums.dart';
import 'attendance_models.dart';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Absensi satu sesi pada satu tanggal yang sudah tersimpan.
class SubmittedAttendance {
  const SubmittedAttendance({
    required this.id,
    required this.sessionId,
    required this.teacherId,
    required this.date,
    required this.className,
    required this.subjectName,
    required this.startMin,
    required this.endMin,
    required this.students,
    required this.records,
  });

  final String id;
  final String sessionId;
  final String teacherId;
  final DateTime date;
  final String className;
  final String subjectName;
  final int startMin;
  final int endMin;
  final List<Student> students;
  final List<AttendanceRecord> records;

  Map<AttendanceStatus, int> get counts {
    final m = {for (final s in AttendanceStatus.values) s: 0};
    for (final r in records) {
      m[r.status] = m[r.status]! + 1;
    }
    return m;
  }

  /// Guru hanya boleh mengubah pada hari yang sama dengan tanggal absensi.
  bool canTeacherEdit(DateTime now) => isSameDay(date, now);

  SubmittedAttendance withRecords(List<AttendanceRecord> newRecords) =>
      SubmittedAttendance(
        id: id,
        sessionId: sessionId,
        teacherId: teacherId,
        date: date,
        className: className,
        subjectName: subjectName,
        startMin: startMin,
        endMin: endMin,
        students: students,
        records: newRecords,
      );
}

enum ChangeRequestStatus {
  pending('Menunggu'),
  done('Selesai'),
  rejected('Ditolak');

  const ChangeRequestStatus(this.label);
  final String label;
}

/// Permintaan guru agar admin mengubah absensi yang sudah lewat harinya.
class ChangeRequest {
  const ChangeRequest({
    required this.id,
    required this.attendanceId,
    required this.reason,
    required this.createdAt,
    this.status = ChangeRequestStatus.pending,
    this.response,
  });
  final String id;
  final String attendanceId;
  final String reason;
  final DateTime createdAt;
  final ChangeRequestStatus status;

  /// Alasan penolakan dari admin.
  final String? response;

  ChangeRequest copyWith({ChangeRequestStatus? status, String? response}) =>
      ChangeRequest(
        id: id,
        attendanceId: attendanceId,
        reason: reason,
        createdAt: createdAt,
        status: status ?? this.status,
        response: response ?? this.response,
      );
}