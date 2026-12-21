import 'package:flutter/material.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

class StudentTile extends StatelessWidget {
  const StudentTile({
    super.key,
    required this.index,
    required this.student,
    required this.record,
    required this.onTap,
  });

  final int index;
  final Student student;
  final AttendanceRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final status = record.status;
    final changed = status != AttendanceStatus.present;
    final color = AppColors.attendance(status);
    final note = record.note;

    return Semantics(
      button: true,
      label: '${student.name}, ${status.label}. Ketuk untuk mengubah.',
      child: AppCard(
        color: cs.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: changed ? color.withValues(alpha: 0.6) : cs.outlineVariant,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text('$index',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text('NIS ${student.nis}',
                          style: tt.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant)),
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(children: [
                          Icon(Icons.sticky_note_2_outlined,
                              size: 14, color: cs.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(note,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    fontStyle: FontStyle.italic)),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AttendanceStatusChip(status),
                Icon(Icons.expand_more, size: 20, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}