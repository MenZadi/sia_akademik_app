import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/master_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_master_repository.dart';
import 'package:sia_akademik/features/admin/domain/master_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart'
    show FilterState;
import 'package:sia_akademik/features/admin/presentation/providers/schedule_admin_providers.dart';
import 'package:sia_akademik/features/classes/presentation/providers/class_providers.dart';

/// Satu-satunya titik pergantian mock <-> API untuk Data Master.
final masterRepositoryProvider = Provider<MasterRepository>((ref) {
  if (AppConfig.useMock) return MockMasterRepository();
  throw UnimplementedError('RemoteMasterRepository belum dibuat');
});

final masterClassesProvider = FutureProvider<List<MasterClass>>(
        (ref) => ref.watch(masterRepositoryProvider).getClasses());

final masterSubjectsProvider = FutureProvider<List<MasterSubject>>(
        (ref) => ref.watch(masterRepositoryProvider).getSubjects());

final masterStudentsProvider = FutureProvider<List<MasterStudent>>(
        (ref) => ref.watch(masterRepositoryProvider).getStudents());

/// 0 = Siswa, 1 = Kelas, 2 = Mata Pelajaran
final masterTabProvider =
NotifierProvider<FilterState<int>, int>(() => FilterState<int>(0));

/// null = semua kelas
final masterClassFilterProvider =
NotifierProvider<FilterState<String?>, String?>(
        () => FilterState<String?>(null));

/// Memuat ulang semua data yang bergantung pada Data Master.
void refreshMaster(WidgetRef ref) {
  ref.invalidate(masterClassesProvider);
  ref.invalidate(masterSubjectsProvider);
  ref.invalidate(masterStudentsProvider);
  ref.invalidate(scheduleOptionsProvider); // dropdown di Jadwal
  ref.invalidate(teachingClassesProvider); // jumlah siswa di Kelas guru
}