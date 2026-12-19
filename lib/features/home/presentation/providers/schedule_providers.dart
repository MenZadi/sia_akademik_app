import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/home/data/mock_schedule_repository.dart';
import 'package:sia_akademik/features/home/data/schedule_repository.dart';
import 'package:sia_akademik/features/home/domain/teaching_session.dart';
import 'package:sia_akademik/features/home/domain/upcoming_alert.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  if (AppConfig.useMock) return MockScheduleRepository();
  throw UnimplementedError('RemoteScheduleRepository belum dibuat');
});

final todayScheduleProvider = FutureProvider<TodaySchedule>((ref) {
  final teacherId = ref.watch(authControllerProvider.select((u) => u?.id));
  if (teacherId == null) {
    return TodaySchedule(serverTime: DateTime.now(), sessions: const []);
  }
  return ref.watch(scheduleRepositoryProvider).getTodaySchedule(teacherId);
});

final clockProvider = StreamProvider<DateTime>((ref) async* {
  final offset = ref.watch(
    todayScheduleProvider.select((s) => s.value?.clockOffset),
  ) ??
      Duration.zero;
  yield DateTime.now().add(offset);
  yield* Stream.periodic(
    const Duration(seconds: 10),
        (_) => DateTime.now().add(offset),
  );
});

class DismissedAlerts extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};
  void dismiss(String id) => state = {...state, id};
}

final dismissedAlertsProvider =
NotifierProvider<DismissedAlerts, Set<String>>(DismissedAlerts.new);

final upcomingAlertProvider = Provider<TeachingSession?>((ref) {
  final schedule = ref.watch(todayScheduleProvider).value;
  final now = ref.watch(clockProvider).value;
  if (schedule == null || now == null) return null;
  return UpcomingAlert.find(
    schedule.sessions,
    now,
    lead: AppConfig.alertLead,
    dismissed: ref.watch(dismissedAlertsProvider),
  );
});

final currentTeacherNameProvider = Provider<String>(
      (ref) => ref.watch(authControllerProvider)?.name ?? '',
);