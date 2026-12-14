import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/applicant_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_applicant_repository.dart';
import 'package:sia_akademik/features/admin/domain/applicant_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart'
    show FilterState;
import 'package:sia_akademik/shared/models/enums.dart';

/// Satu-satunya titik pergantian mock <-> API untuk persetujuan akun.
final applicantRepositoryProvider = Provider<ApplicantRepository>((ref) {
  if (AppConfig.useMock) return MockApplicantRepository();
  throw UnimplementedError('RemoteApplicantRepository belum dibuat');
});

final applicantsProvider = FutureProvider<List<Applicant>>(
      (ref) => ref.watch(applicantRepositoryProvider).getApplicants(),
);

final applicantTabProvider =
NotifierProvider<FilterState<AccountStatus>, AccountStatus>(
        () => FilterState<AccountStatus>(AccountStatus.pending));

/// Jumlah pendaftar yang menunggu, untuk badge di menu.
final pendingCountProvider = Provider<int>((ref) {
  final list = ref.watch(applicantsProvider).value;
  if (list == null) return 0;
  return list.where((a) => a.status == AccountStatus.pending).length;
});