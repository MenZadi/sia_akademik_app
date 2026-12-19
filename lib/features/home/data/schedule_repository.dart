import '../domain/teaching_session.dart';

abstract interface class ScheduleRepository {
  Future<TodaySchedule> getTodaySchedule(String teacherId);
}