import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/mock_schedule_admin_repository.dart';
import 'package:sia_akademik/features/admin/data/schedule_admin_repository.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart'
    show FilterState;

/// Satu-satunya titik pergantian mock <-> API untuk jadwal.
final scheduleAdminRepositoryProvider = Provider<ScheduleAdminRepository>((ref) {
  if (AppConfig.useMock) return MockScheduleAdminRepository();
  throw UnimplementedError('RemoteScheduleAdminRepository belum dibuat');
});

final scheduleOptionsProvider = FutureProvider<ScheduleOptions>(
      (ref) => ref.watch(scheduleAdminRepositoryProvider).getOptions(),
);

final scheduleSlotsProvider = FutureProvider<List<ScheduleSlot>>(
      (ref) => ref.watch(scheduleAdminRepositoryProvider).getSlots(),
);

final scheduleDayProvider = NotifierProvider<FilterState<int>, int>(() {
  final d = DateTime.now().weekday; // 1..7
  return FilterState(d > 6 ? 1 : d);
});

final scheduleClassFilterProvider =
NotifierProvider<FilterState<String?>, String?>(
        () => FilterState<String?>(null));

final scheduleTeacherFilterProvider =
NotifierProvider<FilterState<String?>, String?>(
        () => FilterState<String?>(null));

/// Jadwal pada hari terpilih, sudah difilter dan diurutkan menurut jam.
final daySlotsProvider = Provider<AsyncValue<List<ScheduleSlot>>>((ref) {
  final day = ref.watch(scheduleDayProvider);
  final cls = ref.watch(scheduleClassFilterProvider);
  final teacher = ref.watch(scheduleTeacherFilterProvider);
  return ref.watch(scheduleSlotsProvider).whenData((all) {
    final list = all
        .where((s) =>
    s.day == day &&
        (cls == null || s.classItem.id == cls) &&
        (teacher == null || s.teacher.id == teacher))
        .toList();
    list.sort((a, b) => a.startMin.compareTo(b.startMin));
    return list;
  });
});