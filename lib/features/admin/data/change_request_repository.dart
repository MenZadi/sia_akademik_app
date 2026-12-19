import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import '../domain/change_request_models.dart';

abstract interface class ChangeRequestRepository {
  Future<List<ChangeRequestItem>> getRequests();
  Future<ChangeRequestItem> getRequest(String id);

  /// Menyimpan perubahan absensi (tanpa batas hari) dan menandai
  /// permintaan selesai.
  Future<void> applyChange({
    required String requestId,
    required List<AttendanceRecord> records,
  });

  Future<void> reject({required String requestId, required String reason});
}