enum AttendanceStatus {
  present('present', 'Hadir'),
  sick('sick', 'Sakit'),
  permit('permit', 'Izin'),
  absent('absent', 'Alfa'),
  late('late', 'Terlambat');

  const AttendanceStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static AttendanceStatus fromApi(String v) =>
      values.firstWhere((e) => e.apiValue == v);
}

enum AccountStatus {
  pending('pending', 'Menunggu persetujuan'),
  approved('approved', 'Disetujui'),
  rejected('rejected', 'Ditolak');

  const AccountStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static AccountStatus fromApi(String v) =>
      values.firstWhere((e) => e.apiValue == v);
}

enum WaStatus {
  queued('queued', 'Antre'),
  sent('sent', 'Terkirim'),
  failed('failed', 'Gagal');

  const WaStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static WaStatus fromApi(String v) =>
      values.firstWhere((e) => e.apiValue == v);
}