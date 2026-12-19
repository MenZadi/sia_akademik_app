import 'dart:math';

import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';
import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/dashboard_models.dart';
import 'dashboard_repository.dart';
import 'mock_admin_repository.dart';
import 'mock_master_repository.dart';
import 'mock_schedule_admin_repository.dart';

/// Angka diturunkan dari mock lain, jadi ikut berubah saat data berubah.
/// Di backend nanti: satu endpoint GET /admin/dashboard.
class MockDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardSummary> getSummary() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final recapFuture = MockAdminRepository()
        .getRecap(month: DateTime(now.year, now.month));
    final failedFuture =
    MockAdminRepository().getWaLogs(status: WaStatus.failed);
    final recap = await recapFuture;
    final failed = await failedFuture;

    // Master
    final classes = MockMasterRepository.classes();
    final students = classes.fold<int>(
        0, (s, c) => s + MockMasterRepository.studentsOf(c.id).length);

    final accounts = MockAuthRepository.accounts();
    final teachers = accounts
        .where((a) => !a.user.isAdmin && a.user.status == AccountStatus.approved)
        .length;
    final pendingApplicants = accounts
        .where((a) => !a.user.isAdmin && a.user.status == AccountStatus.pending)
        .length;

    // Sesi hari ini
    final slots = MockScheduleAdminRepository.allSlots()
        .where((s) => s.day == now.weekday)
        .toList();
    final submitted = slots
        .where((s) => MockAttendanceRepository.submittedIds.contains(s.id))
        .length;

    // Kehadiran hari ini dari absensi yang sudah tersimpan
    var total = 0;
    var present = 0;
    for (final h in MockAttendanceRepository.history) {
      if (!isSameDay(h.date, now)) continue;
      for (final r in h.records) {
        total++;
        if (r.status == AttendanceStatus.present) present++;
      }
    }
    final double? todayRate = total == 0 ? null : present / total * 100;

    // 7 hari terakhir (data hari sebelumnya dummy yang stabil)
    final week = <DayRate>[];
    for (var i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      double? rate;
      if (i == 0) {
        rate = todayRate;
      } else if (d.weekday != DateTime.sunday) {
        rate = 92 + Random(d.year * 1000 + d.month * 40 + d.day).nextInt(70) / 10;
      }
      week.add(DayRate(date: d, rate: rate));
    }

    // Komposisi status bulan ini + rata-rata per kelas
    final counts = {for (final s in AttendanceStatus.values) s: 0};
    final byClass = <String, List<double>>{};
    for (final r in recap) {
      for (final s in AttendanceStatus.values) {
        counts[s] = counts[s]! + r.countOf(s);
      }
      byClass.putIfAbsent(r.className, () => []).add(r.attendanceRate);
    }
    final classRates = [
      for (final e in byClass.entries)
        ClassRate(
          name: e.key,
          rate: e.value.fold<double>(0, (s, v) => s + v) / e.value.length,
        ),
    ]..sort((a, b) => a.rate.compareTo(b.rate));

    final pendingChanges = MockAttendanceRepository.changeRequests
        .where((r) => r.status == ChangeRequestStatus.pending)
        .length;

    return DashboardSummary(
      studentCount: students,
      classCount: classes.length,
      teacherCount: teachers,
      sessionsToday: slots.length,
      sessionsSubmitted: submitted,
      todayRate: todayRate,
      week: week,
      monthCounts: counts,
      classRates: classRates,
      pendingApplicants: pendingApplicants,
      pendingChanges: pendingChanges,
      failedWa: failed.length,
    );
  }
}