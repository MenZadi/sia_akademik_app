import 'package:sia_akademik/shared/models/enums.dart';

enum ExportFormat {
  excel('xlsx', 'Excel'),
  pdf('pdf', 'PDF');

  const ExportFormat(this.extension, this.label);
  final String extension;
  final String label;
}

/// Satu kejadian tidak hadir/terlambat beserta catatan dari guru.
class AbsenceEntry {
  const AbsenceEntry({
    required this.date,
    required this.status,
    required this.note,
    this.subjectName,
  });

  final DateTime date;
  final AttendanceStatus status;
  final String note;
  final String? subjectName;

  factory AbsenceEntry.fromJson(Map<String, dynamic> j) => AbsenceEntry(
    date: DateTime.parse(j['date'] as String).toLocal(),
    status: AttendanceStatus.fromApi(j['status'] as String),
    note: j['note'] as String? ?? '',
    subjectName: j['subjectName'] as String?,
  );
}

class RecapRow {
  const RecapRow({
    required this.studentId,
    required this.studentName,
    required this.className,
    required this.present,
    required this.sick,
    required this.permit,
    required this.absent,
    required this.tardy,
    this.entries = const [],
  });

  final String studentId;
  final String studentName;
  final String className;
  final int present;
  final int sick;
  final int permit;
  final int absent;
  final int tardy;
  final List<AbsenceEntry> entries;

  int get total => present + sick + permit + absent + tardy;
  double get attendanceRate => total == 0 ? 0 : present / total * 100;

  int countOf(AttendanceStatus s) => switch (s) {
    AttendanceStatus.present => present,
    AttendanceStatus.sick => sick,
    AttendanceStatus.permit => permit,
    AttendanceStatus.absent => absent,
    AttendanceStatus.late => tardy,
  };

  factory RecapRow.fromJson(Map<String, dynamic> j) => RecapRow(
    studentId: j['studentId'].toString(),
    studentName: j['studentName'] as String,
    className: j['className'] as String,
    present: j['hadir'] as int,
    sick: j['sakit'] as int,
    permit: j['izin'] as int,
    absent: j['alfa'] as int,
    tardy: j['terlambat'] as int,
    entries: ((j['entries'] as List?) ?? const [])
        .map((e) => AbsenceEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class WaLog {
  const WaLog({
    required this.id,
    required this.studentName,
    required this.recipient,
    required this.message,
    required this.status,
    required this.sentAt,
    this.errorMessage,
  });

  final String id;
  final String studentName;
  final String recipient;
  final String message;
  final WaStatus status;
  final DateTime sentAt;
  final String? errorMessage;

  factory WaLog.fromJson(Map<String, dynamic> j) => WaLog(
    id: j['id'].toString(),
    studentName: j['studentName'] as String,
    recipient: j['recipient'] as String,
    message: j['message'] as String,
    status: WaStatus.fromApi(j['status'] as String),
    sentAt: DateTime.parse(j['sentAt'] as String).toLocal(),
    errorMessage: j['errorMessage'] as String?,
  );
}