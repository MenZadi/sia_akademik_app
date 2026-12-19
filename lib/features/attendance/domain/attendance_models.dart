import 'package:sia_akademik/shared/models/enums.dart';

class Student {
  const Student({required this.id, required this.nis, required this.name});
  final String id;
  final String nis;
  final String name;

  factory Student.fromJson(Map<String, dynamic> json) => Student(
    id: json['id'].toString(),
    nis: json['nis'].toString(),
    name: json['name'] as String,
  );
}

class AttendanceSheet {
  const AttendanceSheet({
    required this.sessionId,
    required this.className,
    required this.subjectName,
    required this.students,
    this.existing = const {},
  });
  final String sessionId;
  final String className;
  final String subjectName;
  final List<Student> students;

  /// Absensi yang sudah tersimpan untuk sesi ini hari ini (kunci = studentId).
  /// Kosong = belum pernah diabsen.
  final Map<String, AttendanceRecord> existing;

  factory AttendanceSheet.fromJson(Map<String, dynamic> json) =>
      AttendanceSheet(
        sessionId: json['sessionId'].toString(),
        className: json['className'] as String,
        subjectName: json['subjectName'] as String,
        students: (json['students'] as List)
            .map((e) => Student.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.studentId,
    this.status = AttendanceStatus.present,
    this.note,
  });
  final String studentId;
  final AttendanceStatus status;
  final String? note;

  Map<String, dynamic> toJson() => {
    'studentId': studentId,
    'status': status.apiValue,
    if (note != null) 'note': note,
  };
}

class AttendanceSubmission {
  const AttendanceSubmission({
    required this.sessionId,
    required this.date,
    required this.records,
    required this.sendWhatsApp,
  });
  final String sessionId;
  final DateTime date;
  final List<AttendanceRecord> records;
  final bool sendWhatsApp;

  Map<String, dynamic> toJson() => {
    'sessionId': sessionId,
    'date': date.toIso8601String(),
    'sendWhatsApp': sendWhatsApp,
    'records': records.map((r) => r.toJson()).toList(),
  };
}

class SubmitResult {
  const SubmitResult({required this.savedCount, required this.waQueued});
  final int savedCount;
  final int waQueued;

  factory SubmitResult.fromJson(Map<String, dynamic> json) => SubmitResult(
    savedCount: json['savedCount'] as int,
    waQueued: json['waQueued'] as int? ?? 0,
  );
}