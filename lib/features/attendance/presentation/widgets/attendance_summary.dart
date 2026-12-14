import 'package:flutter/material.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';

class AttendanceSummary extends StatelessWidget {
  const AttendanceSummary({
    super.key,
    required this.counts,
    required this.total,
    this.vertical = false,
  });

  final Map<AttendanceStatus, int> counts;
  final int total;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (vertical) {
      return Column(
        children: [
          for (final s in AttendanceStatus.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Icon(AppColors.attendanceIcon(s),
                    size: 18, color: attendanceTone(context, s)),
                const SizedBox(width: 12),
                Expanded(child: Text(s.label)),
                Text('${counts[s] ?? 0}',
                    style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$total siswa',
            style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in AttendanceStatus.values)
              Opacity(
                opacity: (counts[s] ?? 0) == 0 ? 0.45 : 1,
                child: AttendanceStatusChip(s, count: counts[s] ?? 0),
              ),
          ],
        ),
      ],
    );
  }
}