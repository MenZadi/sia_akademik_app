import '../domain/auth_models.dart';

abstract interface class AuthRepository {
  Future<AppUser> login({required String email, required String password});
  Future<AppUser> register(RegisterData data);

  /// Ambil data terbaru akun (untuk memeriksa status approval).
  Future<AppUser> refreshUser(String id);
  Future<void> logout();
}