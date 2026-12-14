import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/admin_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_admin_repository.dart';
import 'package:sia_akademik/features/admin/domain/admin_models.dart';
import 'package:sia_akademik/shared/models/enums.dart';

/// Satu-satunya titik pergantian mock <-> API untuk admin.
final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (AppConfig.useMock) return MockAdminRepository();
  throw UnimplementedError('RemoteAdminRepository belum dibuat');
});

/// Penyimpan satu nilai filter yang bisa diubah dari UI.
class FilterState<T> extends Notifier<T> {
  FilterState(this._initial);
  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;
}

final recapMonthProvider =
NotifierProvider<FilterState<DateTime>, DateTime>(() {
  final n = DateTime.now();
  return FilterState(DateTime(n.year, n.month));
});

final recapClassProvider =
NotifierProvider<FilterState<String?>, String?>(
        () => FilterState<String?>(null));

final recapQueryProvider =
NotifierProvider<FilterState<String>, String>(() => FilterState(''));

final waStatusFilterProvider =
NotifierProvider<FilterState<WaStatus?>, WaStatus?>(
        () => FilterState<WaStatus?>(null));

final classNamesProvider = FutureProvider<List<String>>(
      (ref) => ref.watch(adminRepositoryProvider).getClassNames(),
);

/// Bulan dan kelas dikirim ke repository (nanti jadi query API).
final recapProvider = FutureProvider<List<RecapRow>>((ref) {
  final month = ref.watch(recapMonthProvider);
  final cls = ref.watch(recapClassProvider);
  return ref
      .watch(adminRepositoryProvider)
      .getRecap(month: month, className: cls);
});

/// Pencarian nama dilakukan di sisi klien agar tidak memanggil API tiap ketikan.
final filteredRecapProvider = Provider<AsyncValue<List<RecapRow>>>((ref) {
  final q = ref.watch(recapQueryProvider).trim().toLowerCase();
  return ref.watch(recapProvider).whenData(
        (rows) => q.isEmpty
        ? rows
        : rows.where((r) => r.studentName.toLowerCase().contains(q)).toList(),
  );
});

final waLogsProvider = FutureProvider<List<WaLog>>((ref) {
  final status = ref.watch(waStatusFilterProvider);
  return ref.watch(adminRepositoryProvider).getWaLogs(status: status);
});