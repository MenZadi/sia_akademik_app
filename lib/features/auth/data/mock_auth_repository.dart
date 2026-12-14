import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/auth_models.dart';
import 'auth_repository.dart';

class _Account {
  _Account(
      this.user,
      this.password, {
        DateTime? createdAt,
        this.rejectReason,
      }) : createdAt = createdAt ?? DateTime.now();

  AppUser user;
  final String password;
  final DateTime createdAt;
  String? rejectReason;
}

DateTime _ago(Duration d) => DateTime.now().subtract(d);

class MockAuthRepository implements AuthRepository {
  static const _delay = Duration(milliseconds: 700);
  static int _seq = 100;

  /// static agar akun hasil Register dan keputusan admin tetap ada
  /// selama aplikasi berjalan.
  static final Map<String, _Account> _byEmail = {
    'guru@sekolah.id': _Account(
      const AppUser(
        id: 'u1',
        name: 'Budi Santoso, S.Pd.',
        nip: '198503122010011005',
        email: 'guru@sekolah.id',
        phone: '081234567890',
        role: UserRole.teacher,
        status: AccountStatus.approved,
      ),
      'password123',
      createdAt: _ago(const Duration(days: 60)),
    ),
    'pending@sekolah.id': _Account(
      const AppUser(
        id: 'u2',
        name: 'Rina Marlina, S.Si.',
        nip: '199001202015032002',
        email: 'pending@sekolah.id',
        phone: '081298765432',
        role: UserRole.teacher,
        status: AccountStatus.pending,
      ),
      'password123',
      createdAt: _ago(const Duration(hours: 5)),
    ),
    'ditolak@sekolah.id': _Account(
      const AppUser(
        id: 'u3',
        name: 'Tono Wijaya',
        nip: '198811052012011003',
        email: 'ditolak@sekolah.id',
        phone: '081211112222',
        role: UserRole.teacher,
        status: AccountStatus.rejected,
      ),
      'password123',
      createdAt: _ago(const Duration(days: 3)),
      rejectReason: 'NIP tidak ditemukan pada data kepegawaian sekolah.',
    ),
    'admin@sekolah.id': _Account(
      const AppUser(
        id: 'u4',
        name: 'Admin Sekolah',
        email: 'admin@sekolah.id',
        phone: '081200000000',
        role: UserRole.admin,
        status: AccountStatus.approved,
      ),
      'password123',
    ),
    'agus@sekolah.id': _Account(
      const AppUser(
        id: 'u8',
        name: 'Agus Salim, S.Kom.',
        nip: '199205172019031004',
        email: 'agus@sekolah.id',
        phone: '081377778888',
        role: UserRole.teacher,
        status: AccountStatus.pending,
      ),
      'password123',
      createdAt: _ago(const Duration(days: 1, hours: 2)),
    ),
    'dewi@sekolah.id': _Account(
      const AppUser(
        id: 'u9',
        name: 'Dewi Lestari, M.Pd.',
        nip: '198707092011012006',
        email: 'dewi@sekolah.id',
        phone: '085211223344',
        role: UserRole.teacher,
        status: AccountStatus.pending,
      ),
      'password123',
      createdAt: _ago(const Duration(minutes: 40)),
    ),
    'fajar@sekolah.id': _Account(
      const AppUser(
        id: 'u10',
        name: 'Fajar Nugroho, S.Pd.',
        nip: '199103252016021001',
        email: 'fajar@sekolah.id',
        phone: '081955556666',
        role: UserRole.teacher,
        status: AccountStatus.approved,
      ),
      'password123',
      createdAt: _ago(const Duration(days: 20)),
    ),
  };

  /// Khusus mock: daftar akun beserta metadata, dipakai halaman admin.
  static List<({AppUser user, DateTime createdAt, String? rejectReason})>
  accounts() => [
    for (final a in _byEmail.values)
      (
      user: a.user,
      createdAt: a.createdAt,
      rejectReason: a.rejectReason,
      ),
  ];

  /// Khusus mock: mensimulasikan keputusan admin.
  static void setStatus(String userId, AccountStatus status,
      {String? reason}) {
    for (final a in _byEmail.values) {
      if (a.user.id == userId) {
        a.user = a.user.copyWith(status: status);
        a.rejectReason = status == AccountStatus.rejected ? reason : null;
      }
    }
  }

  /// Dipakai tombol "Simulasikan disetujui" di halaman menunggu.
  static void approve(String userId) =>
      setStatus(userId, AccountStatus.approved);

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    await Future.delayed(_delay);
    final account = _byEmail[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthException('Email atau kata sandi salah.');
    }
    if (account.user.status == AccountStatus.rejected) {
      final reason = account.rejectReason;
      throw AuthException(
        reason == null || reason.isEmpty
            ? 'Pendaftaran akun Anda ditolak. Hubungi tata usaha sekolah.'
            : 'Pendaftaran akun Anda ditolak. Alasan: $reason',
      );
    }
    return account.user;
  }

  @override
  Future<AppUser> register(RegisterData data) async {
    await Future.delayed(_delay);
    final key = data.email.trim().toLowerCase();
    if (_byEmail.containsKey(key)) {
      throw const AuthException('Email sudah terdaftar.');
    }
    if (_byEmail.values.any((a) => a.user.nip == data.nip)) {
      throw const AuthException('NIP sudah terdaftar.');
    }
    final user = AppUser(
      id: 'u${_seq++}',
      name: data.name,
      nip: data.nip,
      email: key,
      phone: data.phone,
      role: UserRole.teacher,
      status: AccountStatus.pending,
    );
    _byEmail[key] = _Account(user, data.password);
    return user;
  }

  @override
  Future<AppUser> refreshUser(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _byEmail.values.firstWhere((a) => a.user.id == id).user;
  }

  @override
  Future<void> logout() async {}
}