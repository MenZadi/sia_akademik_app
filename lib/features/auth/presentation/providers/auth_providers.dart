import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/auth/data/auth_repository.dart';
import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/shared/models/enums.dart';

/// Satu-satunya titik pergantian mock <-> API untuk autentikasi.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.useMock) return MockAuthRepository();
  throw UnimplementedError('RemoteAuthRepository belum dibuat');
});

/// State = user yang sedang login (null = belum login).
/// Router mendengarkan provider ini untuk redirect otomatis.
class AuthController extends Notifier<AppUser?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AppUser? build() => null;

  Future<void> login({required String email, required String password}) async {
    state = await _repo.login(email: email, password: password);
  }

  Future<void> register(RegisterData data) async {
    state = await _repo.register(data);
  }

  /// Memeriksa ulang status akun. Mengembalikan status terbaru.
  Future<AccountStatus> refresh() async {
    final current = state;
    if (current == null) return AccountStatus.pending;
    final fresh = await _repo.refreshUser(current.id);
    state = fresh.status == AccountStatus.rejected ? null : fresh;
    return fresh.status;
  }

  Future<void> logout() async {
    await _repo.logout();
    state = null;
  }
}

final authControllerProvider =
NotifierProvider<AuthController, AppUser?>(AuthController.new);