import 'package:flutter/material.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';

Future<AttendanceRecord?> showStatusEditor(
    BuildContext context, {
      required Student student,
      required AttendanceRecord record,
    }) {
  if (context.isCompact) {
    return showModalBottomSheet<AttendanceRecord>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _StatusEditor(student: student, record: record, inSheet: true),
    );
  }
  return showDialog<AttendanceRecord>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: _StatusEditor(student: student, record: record, inSheet: false),
      ),
    ),
  );
}

class _StatusEditor extends StatefulWidget {
  const _StatusEditor({
    required this.student,
    required this.record,
    required this.inSheet,
  });
  final Student student;
  final AttendanceRecord record;
  final bool inSheet;

  @override
  State<_StatusEditor> createState() => _StatusEditorState();
}

class _StatusEditorState extends State<_StatusEditor> {
  late AttendanceStatus _status = widget.record.status;
  late final TextEditingController _note =
  TextEditingController(text: widget.record.note ?? '');
  String? _noteError;

  /// Hadir tidak perlu catatan. Status lain wajib.
  bool get _needsNote => _status != AttendanceStatus.present;

  String get _hint => switch (_status) {
    AttendanceStatus.sick => 'Contoh: demam, surat dokter menyusul',
    AttendanceStatus.permit => 'Contoh: acara keluarga',
    AttendanceStatus.absent => 'Contoh: tidak ada kabar dari orang tua',
    AttendanceStatus.late => 'Contoh: macet, tiba pukul 07.20',
    AttendanceStatus.present => '',
  };

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final note = _note.text.trim();
    if (_needsNote && note.length < 3) {
      setState(() => _noteError =
      'Catatan wajib diisi untuk status ${_status.label} (min. 3 karakter)');
      return;
    }
    Navigator.of(context).pop(AttendanceRecord(
      studentId: widget.student.id,
      status: _status,
      note: _needsNote ? note : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final inset =
    widget.inSheet ? MediaQuery.viewInsetsOf(context).bottom : 0.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, widget.inSheet ? 0 : 20, 20, 20 + inset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.student.name,
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            Text('NIS ${widget.student.nis}',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            Text('Status kehadiran', style: tt.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in AttendanceStatus.values)
                  ChoiceChip(
                    label: Text(s.label),
                    avatar: Icon(
                      AppColors.attendanceIcon(s),
                      size: 18,
                      color: attendanceTone(context, s),
                    ),
                    selected: _status == s,
                    showCheckmark: false,
                    selectedColor:
                    AppColors.attendance(s).withValues(alpha: 0.16),
                    side: _status == s
                        ? BorderSide(color: AppColors.attendance(s))
                        : null,
                    onSelected: (_) => setState(() {
                      _status = s;
                      _noteError = null;
                    }),
                  ),
              ],
            ),
            if (_needsNote) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _note,
                maxLength: 120,
                minLines: 1,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (_noteError != null) setState(() => _noteError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Catatan (wajib)',
                  hintText: _hint,
                  errorText: _noteError,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _save, child: const Text('Simpan')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}