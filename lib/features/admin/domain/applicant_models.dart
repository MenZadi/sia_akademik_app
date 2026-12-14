import 'package:sia_akademik/shared/models/enums.dart';

/// Guru yang mendaftar dan menunggu keputusan admin.
class Applicant {
  const Applicant({
    required this.id,
    required this.name,
    required this.nip,
    required this.email,
    required this.phone,
    required this.status,
    required this.createdAt,
    this.rejectReason,
  });

  final String id;
  final String name;
  final String nip;
  final String email;
  final String phone;
  final AccountStatus status;
  final DateTime createdAt;
  final String? rejectReason;

  factory Applicant.fromJson(Map<String, dynamic> j) => Applicant(
    id: j['id'].toString(),
    name: j['name'] as String,
    nip: j['nip'] as String? ?? '',
    email: j['email'] as String,
    phone: j['phone'] as String? ?? '',
    status: AccountStatus.fromApi(j['accountStatus'] as String),
    createdAt: DateTime.parse(j['createdAt'] as String).toLocal(),
    rejectReason: j['rejectReason'] as String?,
  );
}