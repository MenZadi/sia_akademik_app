import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/data/dashboard_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_dashboard_repository.dart';
import 'package:sia_akademik/features/admin/domain/dashboard_models.dart';

/// Satu-satunya titik pergantian mock <-> API untuk dashboard.
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (AppConfig.useMock) return MockDashboardRepository();
  throw UnimplementedError('RemoteDashboardRepository belum dibuat');
});

/// autoDispose: data dimuat ulang setiap dashboard dibuka kembali.
final dashboardProvider = FutureProvider.autoDispose<DashboardSummary>(
      (ref) => ref.watch(dashboardRepositoryProvider).getSummary(),
);