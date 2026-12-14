import 'package:sia_akademik/shared/models/enums.dart';

enum UserRole {
  teacher('teacher', 'Guru'),
  admin('admin', 'Admin');

  const UserRole(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static UserRole fromApi(String v) =>
      values.firstWhere((e) => e.apiValue == v);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.nip,
  });

  final String id;
  final String name;
  final String? nip; // null untuk admin
  final String email;
  final String phone;
  final UserRole role;
  final AccountStatus status;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({AccountStatus? status}) => AppUser(
    id: id,
    name: name,
    nip: nip,
    email: email,
    phone: phone,
    role: role,
    status: status ?? this.status,
  );

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'].toString(),
    name: json['name'] as String,
    nip: json['nip'] as String?,
    email: json['email'] as String,
    phone: json['phone'] as String? ?? '',
    role: UserRole.fromApi(json['role'] as String),
    status: AccountStatus.fromApi(json['accountStatus'] as String),
  );
}

class RegisterData {
  const RegisterData({
    required this.name,
    required this.nip,
    required this.email,
    required this.phone,
    required this.password,
  });
  final String name;
  final String nip;
  final String email;
  final String phone;
  final String password;

  Map<String, dynamic> toJson() => {
    'name': name,
    'nip': nip,
    'email': email,
    'phone': phone,
    'password': password,
  };
}

/// Error yang pesannya aman ditampilkan langsung ke pengguna.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}