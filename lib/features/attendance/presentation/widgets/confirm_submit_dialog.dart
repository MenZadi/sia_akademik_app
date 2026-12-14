import 'package:flutter/material.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';

class ConfirmSubmitDialog extends StatefulWidget {
  const ConfirmSubmitDialog({
    super.key,
    required this.students,
    required this.records,
    required this.onConfirm,
  });

  final List<Student> students;
  final List<AttendanceRecord> records;
  final Future<SubmitResult> Function(bool sendWhatsApp) onConfirm;

  @override
  State<ConfirmSubmitDialog> createState() => _ConfirmSubmitDialogState();
}

class _ConfirmSubmitDialogState extends State<ConfirmSubmitDialog> {
  bool _sendWa = true;
  bool _loading = false;
  String? _error;

  List<(Student, AttendanceRecord)> get _exceptions {
    final byId = {for (final s in widget.students) s.id: s};
    return [
      for (final r in widget.records)
        if (r.status != AttendanceStatus.present) (byId[r.studentId]!, r),
    ];
  }

  Map<AttendanceStatus, int> get _counts {
    final m = {for (final s in AttendanceStatus.values) s: 0};
    for (final r in widget.records) {
      m[r.status] = m[r.status]! + 1;
    }
    return m;
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.onConfirm(_sendWa);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal menyimpan. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final exceptions = _exceptions;
    final notify = exceptions.length;
    final counts = _counts;
    const maxShown = 5;

    final subtitle = notify == 0
        ? 'Semua siswa hadir, tidak ada pesan yang perlu dikirim.'
        : _sendWa
        ? '$notify pesan akan dikirim ke orang tua/wali siswa yang tidak hadir.'
        : 'Absensi disimpan tanpa mengirim pesan.';

    return AlertDialog(
      scrollable: true,
      title: const Text('Simpan absensi?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.records.length} siswa akan disimpan dengan rincian:',
                style: tt.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in AttendanceStatus.values)
                  if (counts[s]! > 0) AttendanceStatusChip(s, count: counts[s]),
              ],
            ),
            if (exceptions.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Perlu perhatian',
                  style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final e in exceptions.take(maxShown))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(e.$1.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        AttendanceStatusChip(e.$2.status),
                      ]),
                      if ((e.$2.note ?? '').isNotEmpty)
                        Text(e.$2.note!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              if (exceptions.length > maxShown)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('+${exceptions.length - maxShown} siswa lainnya',
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ),
            ],
            const SizedBox(height: 8),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _sendWa && notify > 0,
              onChanged:
              (_loading || notify == 0) ? null : (v) => setState(() => _sendWa = v),
              title: const Text('Kirim notifikasi WhatsApp'),
              subtitle: Text(subtitle),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: tt.bodyMedium?.copyWith(color: cs.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Periksa lagi'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : Text(_sendWa && notify > 0 ? 'Simpan & Kirim WA' : 'Simpan'),
        ),
      ],
    );
  }
}