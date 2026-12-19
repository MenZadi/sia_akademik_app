import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';

class HistoryEntry {
  const HistoryEntry({
    required this.attendance,
    required this.changeRequested,
    this.latest,
  });
  final SubmittedAttendance attendance;

  /// Ada permintaan perubahan yang masih menunggu admin.
  final bool changeRequested;

  /// Permintaan terbaru untuk absensi ini (selesai/ditolak/menunggu).
  final ChangeRequest? latest;
}