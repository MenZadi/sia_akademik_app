const dayNames = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

/// Menit sejak tengah malam -> "07:30"
String fmtMin(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

int _parseMin(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// Pasangan id + nama (guru, kelas, atau mata pelajaran).
class RefItem {
  const RefItem(this.id, this.name);
  final String id;
  final String name;

  factory RefItem.fromJson(Map<String, dynamic> j) =>
      RefItem(j['id'].toString(), j['name'] as String);
}

class ScheduleOptions {
  const ScheduleOptions({
    required this.teachers,
    required this.classes,
    required this.subjects,
  });
  final List<RefItem> teachers;
  final List<RefItem> classes;
  final List<RefItem> subjects;
}

/// Satu baris jadwal: guru + mata pelajaran + kelas + hari + jam.
class ScheduleSlot {
  const ScheduleSlot({
    required this.id,
    required this.teacher,
    required this.classItem,
    required this.subject,
    required this.day,
    required this.startMin,
    required this.endMin,
    this.room,
  });

  /// Kosong = jadwal baru.
  final String id;
  final RefItem teacher;
  final RefItem classItem;
  final RefItem subject;

  /// 1 = Senin ... 6 = Sabtu
  final int day;
  final int startMin;
  final int endMin;
  final String? room;

  ScheduleSlot withId(String newId) => ScheduleSlot(
    id: newId,
    teacher: teacher,
    classItem: classItem,
    subject: subject,
    day: day,
    startMin: startMin,
    endMin: endMin,
    room: room,
  );

  Map<String, dynamic> toJson() => {
    'teacherId': teacher.id,
    'classId': classItem.id,
    'subjectId': subject.id,
    'day': day,
    'startTime': fmtMin(startMin),
    'endTime': fmtMin(endMin),
    if (room != null) 'room': room,
  };

  factory ScheduleSlot.fromJson(Map<String, dynamic> j) => ScheduleSlot(
    id: j['id'].toString(),
    teacher: RefItem(j['teacherId'].toString(), j['teacherName'] as String),
    classItem: RefItem(j['classId'].toString(), j['className'] as String),
    subject: RefItem(j['subjectId'].toString(), j['subjectName'] as String),
    day: j['day'] as int,
    startMin: _parseMin(j['startTime'] as String),
    endMin: _parseMin(j['endTime'] as String),
    room: j['room'] as String?,
  );
}

/// Jadwal bentrok (guru atau kelas sudah terpakai). Pesannya aman ditampilkan.
class ScheduleConflictException implements Exception {
  const ScheduleConflictException(this.message);
  final String message;
}