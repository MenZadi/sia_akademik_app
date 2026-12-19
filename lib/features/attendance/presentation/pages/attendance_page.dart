import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/features/attendance/domain/attendance_models.dart';
import 'package:sia_akademik/features/attendance/presentation/providers/attendance_providers.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/attendance_summary.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/confirm_submit_dialog.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/status_editor.dart';
import 'package:sia_akademik/features/attendance/presentation/widgets/student_tile.dart';
import 'package:sia_akademik/features/home/presentation/providers/schedule_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';

class AttendancePage extends ConsumerWidget {
  const AttendancePage({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheet = ref.watch(attendanceSheetProvider(sessionId));
    return sheet.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Absensi')),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: 8,
          separatorBuilder: (context, i) => const SizedBox(height: 8),
          itemBuilder: (context, i) => const SkeletonBox(height: 64),
        ),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Absensi')),
        body: ErrorState(
          message: 'Daftar siswa gagal dimuat.',
          onRetry: () => ref.invalidate(attendanceSheetProvider(sessionId)),
        ),
      ),
      data: (s) => _AttendanceView(sheet: s),
    );
  }
}

class _AttendanceView extends ConsumerStatefulWidget {
  const _AttendanceView({required this.sheet});
  final AttendanceSheet sheet;

  @override
  ConsumerState<_AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends ConsumerState<_AttendanceView> {
  late Map<String, AttendanceRecord> _records = _initialRecords();
  bool _allowPop = false;

  Map<String, AttendanceRecord> _initialRecords() => {
    for (final s in widget.sheet.students)
      s.id: widget.sheet.existing[s.id] ?? AttendanceRecord(studentId: s.id),
  };

  late final Map<String, AttendanceRecord> _baseline = _initialRecords();
  bool get _isEditing => widget.sheet.existing.isNotEmpty;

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

  void _resetAll() => setState(() => _records = {
    for (final s in widget.sheet.students)
      s.id: AttendanceRecord(studentId: s.id),
  });

  /// Keluar halaman tanpa memicu konfirmasi "buang perubahan".
  void _leave() {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  Future<void> _save() async {
    final records = [for (final s in widget.sheet.students) _records[s.id]!];

    final result = await showDialog<SubmitResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConfirmSubmitDialog(
        students: widget.sheet.students,
        records: records,
        onConfirm: (sendWa) => ref.read(attendanceRepositoryProvider).submit(
          AttendanceSubmission(
            sessionId: widget.sheet.sessionId,
            date: DateTime.now(),
            records: records,
            sendWhatsApp: sendWa,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;

    ref.invalidate(todayScheduleProvider);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result.waQueued > 0
          ? 'Absensi tersimpan. ${result.waQueued} pesan WhatsApp masuk antrean.'
          : 'Absensi tersimpan.'),
    ));
    _leave();
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Perubahan absensi belum disimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjut mengisi'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) _leave();
  }

  Widget _list(EdgeInsets padding) {
    final students = widget.sheet.students;
    return ListView.separated(
      padding: padding,
      itemCount: students.length,
      separatorBuilder: (context, i) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final s = students[i];
        return StudentTile(
          index: i + 1,
          student: s,
          record: _records[s.id]!,
          onTap: () => _edit(s),
        );
      },
    );
  }

  Widget _saveButton() => FilledButton.icon(
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    onPressed: _save,
    icon: const Icon(Icons.send_outlined),
    label: Text(_isEditing ? 'Simpan perubahan' : 'Simpan & Kirim WA'),
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final sheet = widget.sheet;
    final counts = _counts;
    final total = sheet.students.length;

    final appBar = AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(sheet.subjectName,
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          Text(
            '${sheet.className} · ${formatLongDate(DateTime.now())}',
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        if (_dirty)
          IconButton(
            tooltip: 'Setel semua Hadir',
            icon: const Icon(Icons.restart_alt),
            onPressed: _resetAll,
          ),
      ],
    );

    return PopScope(
      canPop: _allowPop || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= Breakpoints.expanded;

        if (wide) {
          return Scaffold(
            appBar: appBar,
            body: MaxWidthBox(
              maxWidth: 1120,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _list(EdgeInsets.zero)),
                    const SizedBox(width: 24),
                    SizedBox(
                      width: 320,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ringkasan · $total siswa',
                                  style: tt.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 8),
                              AttendanceSummary(
                                  counts: counts, total: total, vertical: true),
                              const SizedBox(height: 16),
                              _saveButton(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;
        return Scaffold(
          appBar: appBar,
          body: MaxWidthBox(
            maxWidth: 720,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, 12, pad, 12),
                  child: AttendanceSummary(counts: counts, total: total),
                ),
                const Divider(height: 1),
                Expanded(child: _list(EdgeInsets.fromLTRB(pad, 12, pad, 12))),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: cs.outlineVariant)),
              ),
              padding: EdgeInsets.fromLTRB(pad, 12, pad, 12),
              child: Align(
                heightFactor: 1, // tinggi mengikuti isi, tidak memenuhi layar
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: _saveButton(),
                ),
              ),
            ),
          ),
        );          // menutup Scaffold
      }),           // menutup LayoutBuilder
    );              // menutup PopScope
  }
}