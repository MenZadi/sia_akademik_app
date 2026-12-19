import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/classes/data/class_repository.dart';
import 'package:sia_akademik/features/classes/data/mock_class_repository.dart';
import 'package:sia_akademik/features/classes/domain/class_models.dart';

/// Satu-satunya titik pergantian mock <-> API untuk kelas guru.
final classRepositoryProvider = Provider<ClassRepository>((ref) {
  if (AppConfig.useMock) return MockClassRepository();
  throw UnimplementedError('RemoteClassRepository belum dibuat');
});

final teachingClassesProvider = FutureProvider<List<TeachingClass>>((ref) {
  final id = ref.watch(authControllerProvider.select((u) => u?.id));
  if (id == null) return const [];
  return ref.watch(classRepositoryProvider).getTeachingClasses(id);
});

final classStudentsProvider =
FutureProvider.autoDispose.family<List<ClassStudent>, String>(
      (ref, classId) => ref.watch(classRepositoryProvider).getStudents(classId),
);