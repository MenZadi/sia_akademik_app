import 'package:sia_akademik/features/admin/domain/schedule_models.dart';

/// Satu waktu mengajar mingguan.
class ClassMeeting {
  const ClassMeeting({
    required this.day,
    required this.startMin,
    required this.endMin,
    this.room,
  });
  final int day; // 1 = Senin ... 6 = Sabtu
  final int startMin;
  final int endMin;
  final String? room;

  String get timeLabel => '${fmtMin(startMin)}–${fmtMin(endMin)}';
}

/// Kelas yang diampu guru untuk satu mata pelajaran.
class TeachingClass {
  const TeachingClass({
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    required this.studentCount,
    required this.meetings,
  });
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;
  final int studentCount;
  final List<ClassMeeting> meetings;

  bool hasMeetingOn(int day) => meetings.any((m) => m.day == day);
}

class ClassStudent {
  const ClassStudent({required this.nis, required this.name});
  final String nis;
  final String name;
}