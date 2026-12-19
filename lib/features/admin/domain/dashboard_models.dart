import 'package:sia_akademik/shared/models/enums.dart';

class DayRate {
  const DayRate({required this.date, required this.rate});
  final DateTime date;

  /// Persen hadir; null = tidak ada data (libur).
  final double? rate;
}

class ClassRate {
  const ClassRate({required this.name, required this.rate});
  final String name;
  final double rate;
}

class DashboardSummary {
  const DashboardSummary({
    required this.studentCount,
    required this.classCount,
    required this.teacherCount,
    required this.sessionsToday,
    required this.sessionsSubmitted,
    required this.todayRate,
    required this.week,
    required this.monthCounts,
    required this.classRates,
    required this.pendingApplicants,
    required this.pendingChanges,
    required this.failedWa,
  });

  final int studentCount;
  final int classCount;
  final int teacherCount;
  final int sessionsToday;
  final int sessionsSubmitted;
  final double? todayRate;
  final List<DayRate> week;
  final Map<AttendanceStatus, int> monthCounts;
  final List<ClassRate> classRates; // urut dari terendah
  final int pendingApplicants;
  final int pendingChanges;
  final int failedWa;

  int get sessionsPending => sessionsToday - sessionsSubmitted;
}