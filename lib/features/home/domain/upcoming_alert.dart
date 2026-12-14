import 'teaching_session.dart';

class UpcomingAlert {
  static TeachingSession? find(
      List<TeachingSession> sessions,
      DateTime now, {
        required Duration lead,
        Set<String> dismissed = const {},
      }) {
    final candidates = sessions.where((s) {
      if (dismissed.contains(s.id) || s.attendanceSubmitted) return false;
      if (!now.isBefore(s.startTime)) return false; // sudah mulai
      return s.startTime.difference(now) <= lead;
    }).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return candidates.isEmpty ? null : candidates.first;
  }
}