enum SessionStatus { upcoming, ongoing, finished }

class TeachingSession {
  const TeachingSession({
    required this.id,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    required this.teacherName,
    required this.startTime,
    required this.endTime,
    this.room,
    this.attendanceSubmitted = false,
  });

  final String id;
  final String classId;
  final String className;
  final String subjectId;
  final String subjectName;
  final String teacherName;
  final DateTime startTime;
  final DateTime endTime;
  final String? room;
  final bool attendanceSubmitted;

  SessionStatus statusAt(DateTime now) {
    if (now.isBefore(startTime)) return SessionStatus.upcoming;
    if (now.isBefore(endTime)) return SessionStatus.ongoing;
    return SessionStatus.finished;
  }

  factory TeachingSession.fromJson(Map<String, dynamic> json) => TeachingSession(
    id: json['id'].toString(),
    classId: json['classId'].toString(),
    className: json['className'] as String,
    subjectId: json['subjectId'].toString(),
    subjectName: json['subjectName'] as String,
    teacherName: json['teacherName'] as String,
    startTime: DateTime.parse(json['startTime'] as String).toLocal(),
    endTime: DateTime.parse(json['endTime'] as String).toLocal(),
    room: json['room'] as String?,
    attendanceSubmitted: json['attendanceSubmitted'] as bool? ?? false,
  );
}

class TodaySchedule {
  TodaySchedule({
    required this.serverTime,
    required List<TeachingSession> sessions,
  })  : sessions = List.unmodifiable(
    [...sessions]..sort((a, b) => a.startTime.compareTo(b.startTime)),
  ),
        clockOffset = serverTime.difference(DateTime.now());

  final DateTime serverTime;
  final List<TeachingSession> sessions;

  final Duration clockOffset;

  factory TodaySchedule.fromJson(Map<String, dynamic> json) => TodaySchedule(
    serverTime: DateTime.parse(json['serverTime'] as String).toLocal(),
    sessions: (json['sessions'] as List)
        .map((e) => TeachingSession.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}