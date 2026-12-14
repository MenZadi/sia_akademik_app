import '../domain/applicant_models.dart';

abstract interface class ApplicantRepository {
  Future<List<Applicant>> getApplicants();
  Future<void> approve(String id);
  Future<void> reject(String id, String reason);
}