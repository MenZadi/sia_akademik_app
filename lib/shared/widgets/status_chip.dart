import 'package:flutter/material.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/shared/models/enums.dart';

Color attendanceTone(BuildContext context, AttendanceStatus s) {
  final base = AppColors.attendance(s);
  return Theme.of(context).brightness == Brightness.dark
      ? Color.lerp(base, Colors.white, 0.45)!
      : base;
}

class AttendanceStatusChip extends StatelessWidget {
  const AttendanceStatusChip(this.status, {super.key, this.count});
  final AttendanceStatus status;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final tone = attendanceTone(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.attendance(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppColors.attendanceIcon(status), size: 14, color: tone),
          const SizedBox(width: 6),
          Text(
            count == null ? status.label : '${status.label} $count',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: tone, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}