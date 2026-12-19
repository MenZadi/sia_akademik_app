import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart'
    show FilterState;
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/history/data/history_repository.dart';
import 'package:sia_akademik/features/history/data/mock_history_repository.dart';
import 'package:sia_akademik/features/history/domain/history_models.dart';

/// Satu-satunya titik pergantian mock <-> API untuk riwayat.
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  if (AppConfig.useMock) return MockHistoryRepository();
  throw UnimplementedError('RemoteHistoryRepository belum dibuat');
});

final historyProvider = FutureProvider<List<HistoryEntry>>((ref) {
  final id = ref.watch(authControllerProvider.select((u) => u?.id));
  if (id == null) return const [];
  return ref.watch(historyRepositoryProvider).getHistory(id);
});

final historyMonthProvider =
NotifierProvider<FilterState<DateTime>, DateTime>(() {
  final n = DateTime.now();
  return FilterState(DateTime(n.year, n.month));
});

final historyClassProvider =
NotifierProvider<FilterState<String?>, String?>(
        () => FilterState<String?>(null));