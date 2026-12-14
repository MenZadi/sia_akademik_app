import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/admin_models.dart';

abstract interface class AdminRepository {
  Future<List<String>> getClassNames();

  /// [month] selalu tanggal 1 pada bulan yang dipilih.
  Future<List<RecapRow>> getRecap({required DateTime month, String? className});

  Future<List<WaLog>> getWaLogs({WaStatus? status});

  /// Mengembalikan nama file. Mekanisme asli (stream/URL) menunggu backend.
  Future<String> exportRecap({
    required ExportFormat format,
    required DateTime month,
    String? className,
  });
}