import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/domain/change_request_models.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/change_request_providers.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/attendance_summary.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/status_editor.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/student_tile.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';

class AdminAttendanceEditPage extends ConsumerWidget {
  const AdminAttendanceEditPage({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(changeRequestItemProvider(requestId));
    return item.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Ubah absensi')),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 6,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, _) => const SkeletonBox(height: 64),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Ubah absensi')),
        body: ErrorState(
          message: 'Data absensi gagal dimuat.',
          onRetry: () => ref.invalidate(changeRequestItemProvider(requestId)),
        ),
      ),
      data: (i) => _EditView(item: i),
    );
  }
}

class _EditView extends ConsumerStatefulWidget {
  const _EditView({required this.item});
  final ChangeRequestItem item;

  @override
  ConsumerState<_EditView> createState() => _EditViewState();
}

class _EditViewState extends ConsumerState<_EditView> {
  late final Map<String, AttendanceRecord> _baseline = {
    for (final r in widget.item.attendance.records) r.studentId: r,
  };
  late Map<String, AttendanceRecord> _records = Map.of(_baseline);
  bool _saving = false;

  bool get _dirty => _records.entries.any((e) {
    final b = _baseline[e.key]!;
    return e.value.status != b.status ||
        (e.value.note ?? '') != (b.note ?? '');
  });

  Map<AttendanceStatus, int> get _counts {
    final m = {for (final s in AttendanceStatus.values) s: 0};
    for (final r in _records.values) {
      m[r.status] = m[r.status]! + 1;
    }
    return m;
  }

  Future<void> _edit(Student s) async {
    final result = await showStatusEditor(
      context,
      student: s,
      record: _records[s.id]!,
    );
    if (result != null && mounted) {
      setState(() => _records[s.id] = result);
    }
  }

  Future<void> _save() async {
    final a = widget.item.attendance;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simpan perubahan?'),
        content: Text('Absensi ${a.subjectName} · ${a.className} '
            '(${formatLongDate(a.date)}) akan diperbarui dan permintaan '
            'ditandai selesai.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(changeRequestRepositoryProvider).applyChange(
        requestId: widget.item.request.id,
        records: [for (final s in a.students) _records[s.id]!],
      );
      ref.invalidate(changeRequestsProvider);
      messenger.showSnackBar(const SnackBar(
          content: Text('Absensi diperbarui. Permintaan selesai.')));
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(
          content: Text('Gagal menyimpan. Periksa koneksi lalu coba lagi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final a = widget.item.attendance;
    final counts = _counts;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${a.subjectName} · ${a.className}',
                style:
                tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            Text(
              '${formatLongDate(a.date)} · ${fmtMin(a.startMin)}–${fmtMin(a.endMin)}',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: MaxWidthBox(
        maxWidth: 720,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Permintaan ${displayNameOf(widget.item.teacherName)}',
                      style: tt.labelLarge?.copyWith(
                          color: cs.onTertiaryContainer,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(widget.item.request.reason,
                      style: tt.bodyMedium
                          ?.copyWith(color: cs.onTertiaryContainer)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AttendanceSummary(
                    counts: counts, total: a.students.length),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: a.students.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final s = a.students[i];
                  return StudentTile(
                    index: i + 1,
                    student: s,
                    record: _records[s.id]!,
                    onTap: () => _edit(s),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Align(
            heightFactor: 1,
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                onPressed: (_dirty && !_saving) ? _save : null,
                icon: _saving
                    ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(_dirty
                    ? 'Simpan perubahan & selesaikan'
                    : 'Belum ada perubahan'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}