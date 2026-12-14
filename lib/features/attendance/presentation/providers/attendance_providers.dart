import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/attendance/data/attendance_repository.dart';
import 'package:sia_akademik/features/attendance/data/mock_attendance_repository.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  if (AppConfig.useMock) return MockAttendanceRepository();
  throw UnimplementedError('RemoteAttendanceRepository belum dibuat');
});

final attendanceSheetProvider =
FutureProvider.autoDispose.family<AttendanceSheet, String>((ref, id) {
  return ref.watch(attendanceRepositoryProvider).getSheet(id);
});