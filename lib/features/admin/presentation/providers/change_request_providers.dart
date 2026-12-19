import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/change_request_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_change_request_repository.dart';
import 'package:sia_akademik/features/admin/domain/change_request_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart'
    show FilterState;
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';

/// Satu-satunya titik pergantian mock <-> API untuk permintaan perubahan.
final changeRequestRepositoryProvider =
Provider<ChangeRequestRepository>((ref) {
  if (AppConfig.useMock) return MockChangeRequestRepository();
  throw UnimplementedError('RemoteChangeRequestRepository belum dibuat');
});

final changeRequestsProvider =
FutureProvider.autoDispose<List<ChangeRequestItem>>(
      (ref) => ref.watch(changeRequestRepositoryProvider).getRequests(),
);

final changeRequestItemProvider = FutureProvider.autoDispose
    .family<ChangeRequestItem, String>(
      (ref, id) => ref.watch(changeRequestRepositoryProvider).getRequest(id),
);

final changeTabProvider =
NotifierProvider<FilterState<ChangeRequestStatus>, ChangeRequestStatus>(
        () => FilterState<ChangeRequestStatus>(ChangeRequestStatus.pending));

/// Jumlah permintaan yang menunggu, untuk badge di menu.
final pendingChangeCountProvider = Provider<int>((ref) {
  final list = ref.watch(changeRequestsProvider).value;
  if (list == null) return 0;
  return list
      .where((e) => e.request.status == ChangeRequestStatus.pending)
      .length;
});