import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/applicant_models.dart';
import 'applicant_repository.dart';

/// Memakai data akun yang sama dengan mock login, jadi keputusan admin
/// langsung berlaku saat guru login atau menekan "Periksa status".
class MockApplicantRepository implements ApplicantRepository {
  @override
  Future<List<Applicant>> getApplicants() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final list = [
      for (final a in MockAuthRepository.accounts())
        if (!a.user.isAdmin)
          Applicant(
            id: a.user.id,
            name: a.user.name,
            nip: a.user.nip ?? '',
            email: a.user.email,
            phone: a.user.phone,
            status: a.user.status,
            createdAt: a.createdAt,
            rejectReason: a.rejectReason,
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> approve(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    MockAuthRepository.setStatus(id, AccountStatus.approved);
  }

  @override
  Future<void> reject(String id, String reason) async {
    await Future.delayed(const Duration(milliseconds: 500));
    MockAuthRepository.setStatus(id, AccountStatus.rejected, reason: reason);
  }
}