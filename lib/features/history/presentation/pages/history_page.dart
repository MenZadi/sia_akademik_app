import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';
import 'package:sia_akademik/features/history/domain/history_models.dart';
import 'package:sia_akademik/features/history/presentation/providers/history_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';
import 'package:sia_akademik/shared/widgets/page_header.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  Future<void> _edit(
      BuildContext context, WidgetRef ref, SubmittedAttendance a) async {
    await context.push('/attendance/${a.sessionId}');
    ref.invalidate(historyProvider);
  }

  Future<void> _request(
      BuildContext context, WidgetRef ref, SubmittedAttendance a) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RequestDialog(attendance: a),
    );
    if (reason == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(historyRepositoryProvider)
          .requestChange(attendanceId: a.id, reason: reason);
      ref.invalidate(historyProvider);
      messenger.showSnackBar(const SnackBar(
          content: Text('Permintaan perubahan dikirim ke admin.')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal mengirim. Coba lagi.')));
    }
  }

  void _detail(BuildContext context, SubmittedAttendance a) {
    final body = _DetailBody(attendance: a);
    if (context.isCompact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => body,
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: body,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final history = ref.watch(historyProvider);
    final month = ref.watch(historyMonthProvider);
    final cls = ref.watch(historyClassProvider);
    final now = DateTime.now();

    final classNames = <String>{
      for (final e in history.value ?? const <HistoryEntry>[])
        e.attendance.className,
    }.toList()
      ..sort();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;

          return RefreshIndicator(
            onRefresh: () => ref.refresh(historyProvider.future),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
              child: MaxWidthBox(
                maxWidth: 1400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHeader(
                      title: 'Riwayat Absensi',
                      subtitle: 'Absensi hanya bisa diubah di hari yang sama. '
                          'Setelah itu, ajukan perubahan ke admin.',
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const _MonthStepper(),
                        SizedBox(
                          width: 220,
                          child: DropdownButtonFormField<String?>(
                            key: ValueKey('hcls-$cls'),
                            initialValue: cls,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Kelas', isDense: true),
                            items: [
                              const DropdownMenuItem<String?>(
                                  value: null, child: Text('Semua kelas')),
                              for (final n in classNames)
                                DropdownMenuItem<String?>(
                                    value: n, child: Text(n)),
                            ],
                            onChanged: (v) => ref
                                .read(historyClassProvider.notifier)
                                .set(v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    history.when(
                      loading: () => const Column(children: [
                        SkeletonBox(height: 110),
                        SizedBox(height: 12),
                        SkeletonBox(height: 120),
                      ]),
                      error: (e, _) => ErrorState(
                        message: 'Riwayat gagal dimuat.',
                        onRetry: () => ref.invalidate(historyProvider),
                      ),
                      data: (all) {
                        final shown = all.where((e) {
                          final d = e.attendance.date;
                          return d.year == month.year &&
                              d.month == month.month &&
                              (cls == null || e.attendance.className == cls);
                        }).toList();

                        if (shown.isEmpty) {
                          return const EmptyState(
                            icon: Icons.history,
                            title: 'Belum ada riwayat',
                            message:
                            'Tidak ada absensi pada bulan dan kelas ini.',
                          );
                        }

                        final totalRecords = shown.fold<int>(
                            0, (s, e) => s + e.attendance.records.length);
                        final present = shown.fold<int>(
                            0,
                                (s, e) =>
                            s +
                                e.attendance.counts[AttendanceStatus.present]!);
                        final rate = totalRecords == 0
                            ? null
                            : present / totalRecords * 100;
                        final waiting =
                            shown.where((e) => e.changeRequested).length;

                        final groups = <DateTime, List<HistoryEntry>>{};
                        for (final e in shown) {
                          final d = e.attendance.date;
                          groups
                              .putIfAbsent(
                              DateTime(d.year, d.month, d.day), () => [])
                              .add(e);
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MetricGrid(children: [
                              MetricCard(
                                icon: Icons.fact_check_outlined,
                                color: const Color(0xFF3949AB),
                                label: 'Sesi tercatat',
                                value: '${shown.length}',
                                sub: 'pada periode ini',
                              ),
                              MetricCard(
                                icon: Icons.how_to_reg_outlined,
                                color: const Color(0xFF2E7D32),
                                label: 'Rata-rata hadir',
                                value: rate == null
                                    ? '–'
                                    : '${rate.toStringAsFixed(1)}%',
                                sub: 'dari seluruh siswa',
                              ),
                              MetricCard(
                                icon: Icons.person_off_outlined,
                                color: const Color(0xFFC62828),
                                label: 'Tidak hadir',
                                value: '${totalRecords - present}',
                                sub: 'sakit, izin, alfa, terlambat',
                              ),
                              MetricCard(
                                icon: Icons.hourglass_top_rounded,
                                color: const Color(0xFFEF6C00),
                                label: 'Menunggu admin',
                                value: '$waiting',
                                sub: 'permintaan perubahan',
                              ),
                            ]),
                            const SizedBox(height: 12),
                            for (final g in groups.entries) ...[
                              Padding(
                                padding:
                                const EdgeInsets.only(top: 12, bottom: 8),
                                child: Text(
                                  isSameDay(g.key, now)
                                      ? '${formatLongDate(g.key)} · Hari ini'
                                      : formatLongDate(g.key),
                                  style: tt.labelLarge?.copyWith(
                                      color: cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              AdaptiveGrid(
                                spacing: 8,
                                minColumnWidth: 520,
                                children: [
                                  for (final e in g.value)
                                    _HistoryCard(
                                      entry: e,
                                      now: now,
                                      onOpen: () =>
                                          _detail(context, e.attendance),
                                      onEdit: () =>
                                          _edit(context, ref, e.attendance),
                                      onRequest: () =>
                                          _request(context, ref, e.attendance),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _MonthStepper extends ConsumerWidget {
  const _MonthStepper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final month = ref.watch(historyMonthProvider);
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    void move(int d) => ref
        .read(historyMonthProvider.notifier)
        .set(DateTime(month.year, month.month + d));

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: cs.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Bulan sebelumnya',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => move(-1),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120),
            child: Center(
              child: Text(
                DateFormat('MMMM y', 'id_ID').format(month),
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Bulan berikutnya',
            icon: const Icon(Icons.chevron_right),
            onPressed: isCurrent ? null : () => move(1),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.now,
    required this.onOpen,
    required this.onEdit,
    required this.onRequest,
  });
  final HistoryEntry entry;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final a = entry.attendance;
    final counts = a.counts;
    final editable = a.canTeacherEdit(now);
    final latest = entry.latest;

    final Widget footer;
    if (editable) {
      footer = Align(
        alignment: Alignment.centerRight,
        child: FilledButton.tonalIcon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Ubah absensi'),
        ),
      );
    } else if (entry.changeRequested) {
      footer = Row(children: [
        Icon(Icons.hourglass_top_rounded, size: 16, color: cs.tertiary),
        const SizedBox(width: 6),
        Expanded(
          child: Text('Permintaan perubahan terkirim · menunggu admin',
              style: tt.bodySmall?.copyWith(
                  color: cs.tertiary, fontWeight: FontWeight.w600)),
        ),
      ]);
    } else {
      footer = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (latest?.status == ChangeRequestStatus.done)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Icon(Icons.check_circle,
                    size: 16,
                    color: attendanceTone(context, AttendanceStatus.present)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('Telah diubah oleh admin',
                      style: tt.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          if (latest?.status == ChangeRequestStatus.rejected)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('Permintaan ditolak: ${latest?.response ?? '-'}',
                  style: tt.bodySmall?.copyWith(color: cs.error)),
            ),
          Row(children: [
            Icon(Icons.lock_outline, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Terkunci',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ),
            TextButton.icon(
              onPressed: onRequest,
              icon: const Icon(Icons.edit_note, size: 18),
              label: Text(latest == null
                  ? 'Minta perubahan ke admin'
                  : 'Ajukan lagi'),
            ),
          ]),
        ],
      );
    }

    return AppCard(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('${a.subjectName} · ${a.className}',
                      style: tt.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text('${fmtMin(a.startMin)}–${fmtMin(a.endMin)}',
                    style:
                    tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
              ]),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in AttendanceStatus.values)
                    if (counts[s]! > 0)
                      AttendanceStatusChip(s, count: counts[s]),
                ],
              ),
              const SizedBox(height: 10),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.attendance});
  final SubmittedAttendance attendance;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final a = attendance;
    final byId = {for (final s in a.students) s.id: s};
    final exceptions =
    a.records.where((r) => r.status != AttendanceStatus.present).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${a.subjectName} · ${a.className}',
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            Text(
                '${formatLongDate(a.date)} · '
                    '${fmtMin(a.startMin)}–${fmtMin(a.endMin)}',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            if (exceptions.isEmpty)
              Row(children: [
                Icon(Icons.check_circle,
                    size: 18,
                    color: attendanceTone(context, AttendanceStatus.present)),
                const SizedBox(width: 8),
                Text('Semua ${a.students.length} siswa hadir.'),
              ])
            else ...[
              Text('Siswa tidak hadir atau terlambat',
                  style:
                  tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final r in exceptions)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(child: Text(byId[r.studentId]?.name ?? '-')),
                        AttendanceStatusChip(r.status),
                      ]),
                      if ((r.note ?? '').isNotEmpty)
                        Text(r.note!,
                            style: tt.bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text('Siswa lain (${a.students.length - exceptions.length}) hadir.',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}

class _RequestDialog extends StatefulWidget {
  const _RequestDialog({required this.attendance});
  final SubmittedAttendance attendance;

  @override
  State<_RequestDialog> createState() => _RequestDialogState();
}

class _RequestDialogState extends State<_RequestDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _controller.text.trim();
    if (t.length < 10) {
      setState(() =>
      _error = 'Jelaskan perubahan yang diminta (min. 10 karakter)');
      return;
    }
    Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attendance;
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Minta perubahan absensi'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${a.subjectName} · ${a.className}\n${formatLongDate(a.date)}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(
                'Absensi ini sudah lewat harinya, jadi hanya admin yang dapat '
                    'mengubahnya.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                autofocus: true,
                maxLength: 200,
                minLines: 3,
                maxLines: 4,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  labelText: 'Perubahan yang diminta (wajib)',
                  hintText:
                  'Contoh: Dimas Saputra seharusnya Sakit, bukan Alfa',
                  errorText: _error,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Kirim')),
      ],
    );
  }
}