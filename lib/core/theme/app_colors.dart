import 'package:flutter/material.dart';
import 'package:sia_akademik/shared/models/enums.dart';

class AppColors {
  static const seed = Color(0xFF3949AB);

  static Color attendance(AttendanceStatus s) => switch (s) {
    AttendanceStatus.present => const Color(0xFF2E7D32),
    AttendanceStatus.sick => const Color(0xFF1565C0),
    AttendanceStatus.permit => const Color(0xFF6A1B9A),
    AttendanceStatus.absent => const Color(0xFFC62828),
    AttendanceStatus.late => const Color(0xFFEF6C00),
  };

  static IconData attendanceIcon(AttendanceStatus s) => switch (s) {
    AttendanceStatus.present => Icons.check_circle,
    AttendanceStatus.sick => Icons.local_hospital,
    AttendanceStatus.permit => Icons.description,
    AttendanceStatus.absent => Icons.cancel,
    AttendanceStatus.late => Icons.schedule,
  };
}