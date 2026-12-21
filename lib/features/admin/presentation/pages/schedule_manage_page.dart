import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/schedule_admin_providers.dart';
import 'package:sia_akademik/features/auth/presentation/widgets/auth_scaffold.dart'
    show AuthErrorBanner;
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
      ScheduleSlot? initial,
    }) async {
  final options = await ref.read(scheduleOptionsProvider.future);
  if (!context.mounted) return;
  final form = _SlotForm(
    options: options,
    initial: initial,
    defaultDay: ref.read(scheduleDayProvider),
  );

  final saved = context.isCompact
      ? await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => form,
  )
      : await showDialog<bool>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: form,
      ),
    ),
  );

  if (saved == true && context.mounted) {
    ref.invalidate(scheduleSlotsProvider);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Jadwal tersimpan.'),
    ));
  }
}

Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ScheduleSlot s,
    ) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus jadwal?'),
      content: Text('${s.subject.name} · ${s.classItem.name} · '
          '${s.teacher.name}\n${dayNames[s.day - 1]}, '
          '${fmtMin(s.startMin)}–${fmtMin(s.endMin)}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  await ref.read(scheduleAdminRepositoryProvider).delete(s.id);
  ref.invalidate(scheduleSlotsProvider);
}

class ScheduleManagePage extends ConsumerWidget {
  const ScheduleManagePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final day = ref.watch(scheduleDayProvider);
    final slots = ref.watch(daySlotsProvider);
    final options = ref.watch(scheduleOptionsProvider).value;
    final clsFilter = ref.watch(scheduleClassFilterProvider);
    final teacherFilter = ref.watch(scheduleTeacherFilterProvider);

    return LayoutBuilder(builder: (context, c) {
      final compact = c.maxWidth < Breakpoints.medium;
      final pad = compact ? 16.0 : 24.0;
      final fieldW = compact ? c.maxWidth - pad * 2 : 240.0;

      final addButton = FilledButton.icon(
        onPressed: () => _openForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah jadwal'),
      );

      final intro = Text(
        'Tetapkan guru, mata pelajaran, kelas, dan jam mengajar. '
            'Jadwal ini tampil di Beranda guru.',
        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      );

      final header = compact
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [intro, const SizedBox(height: 12), addButton],
      )
          : Row(children: [Expanded(child: intro), const SizedBox(width: 16), addButton]);

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var d = 1; d <= 6; d++) ...[
                    if (d > 1) const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(dayNames[d - 1]),
                      selected: day == d,
                      onSelected: (_) =>
                          ref.read(scheduleDayProvider.notifier).set(d),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: fieldW,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('cls-$clsFilter'),
                      initialValue: clsFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Kelas', isDense: true),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('Semua kelas')),
                        for (final i in options?.classes ?? const <RefItem>[])
                          DropdownMenuItem<String?>(
                              value: i.id, child: Text(i.name)),
                      ],
                      onChanged: (v) => ref
                          .read(scheduleClassFilterProvider.notifier)
                          .set(v),
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('tch-$teacherFilter'),
                      initialValue: teacherFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Guru', isDense: true),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('Semua guru')),
                        for (final i in options?.teachers ?? const <RefItem>[])
                          DropdownMenuItem<String?>(
                              value: i.id,
                              child: Text(i.name,
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => ref
                          .read(scheduleTeacherFilterProvider.notifier)
                          .set(v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              slots.when(
                loading: () => const Column(children: [
                  SkeletonBox(height: 84),
                  SizedBox(height: 8),
                  SkeletonBox(height: 84),
                ]),
                error: (e, _) => ErrorState(
                  message: 'Jadwal gagal dimuat.',
                  onRetry: () => ref.invalidate(scheduleSlotsProvider),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return EmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Belum ada jadwal hari ${dayNames[day - 1]}',
                      message: 'Tekan "Tambah jadwal" untuk menambahkan.',
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${list.length} jadwal · ${dayNames[day - 1]}',
                          style: tt.labelLarge
                              ?.copyWith(color: cs.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      AdaptiveGrid(
                        spacing: 8,
                        children: [
                          for (final s in list)
                            _SlotCard(
                              slot: s,
                              onEdit: () =>
                                  _openForm(context, ref, initial: s),
                              onDelete: () => _confirmDelete(context, ref, s),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.onEdit,
    required this.onDelete,
  });
  final ScheduleSlot slot;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    Widget meta(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fmtMin(slot.startMin),
                      style: tt.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(fmtMin(slot.endMin),
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            Container(
                width: 1, height: 44, color: cs.outlineVariant),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(slot.subject.name,
                      style: tt.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 2,
                    children: [
                      meta(Icons.groups_outlined, slot.classItem.name),
                      meta(Icons.person_outline, slot.teacher.name),
                      if (slot.room != null)
                        meta(Icons.meeting_room_outlined, slot.room!),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Ubah',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: Icon(Icons.delete_outline, color: cs.error),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Form tambah / ubah ----------------

class _SlotForm extends ConsumerStatefulWidget {
  const _SlotForm({
    required this.options,
    required this.defaultDay,
    this.initial,
  });
  final ScheduleOptions options;
  final ScheduleSlot? initial;
  final int defaultDay;

  @override
  ConsumerState<_SlotForm> createState() => _SlotFormState();
}

class _SlotFormState extends ConsumerState<_SlotForm> {
  late int _day = widget.initial?.day ?? widget.defaultDay;
  late String? _classId = widget.initial?.classItem.id;
  late String? _subjectId = widget.initial?.subject.id;
  late String? _teacherId = widget.initial?.teacher.id;
  late int? _start = widget.initial?.startMin;
  late int? _end = widget.initial?.endMin;
  late final TextEditingController _room =
  TextEditingController(text: widget.initial?.room ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _room.dispose();
    super.dispose();
  }

  Future<void> _pick(bool isStart) async {
    final cur = (isStart ? _start : _end) ?? 7 * 60;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
    );
    if (t == null) return;
    final m = t.hour * 60 + t.minute;
    setState(() {
      _error = null;
      if (isStart) {
        _start = m;
        // Bantu: otomatis isi jam selesai 45 menit kemudian jika masih kosong.
        if (_end == null || _end! <= m) _end = (m + 45).clamp(0, 24 * 60 - 1);
      } else {
        _end = m;
      }
    });
  }

  Future<void> _save() async {
    if (_classId == null || _subjectId == null || _teacherId == null) {
      setState(() => _error = 'Pilih kelas, mata pelajaran, dan guru.');
      return;
    }
    if (_start == null || _end == null) {
      setState(() => _error = 'Jam mulai dan jam selesai wajib diisi.');
      return;
    }
    if (_end! <= _start!) {
      setState(() => _error = 'Jam selesai harus setelah jam mulai.');
      return;
    }

    final o = widget.options;
    final room = _room.text.trim();
    final slot = ScheduleSlot(
      id: widget.initial?.id ?? '',
      teacher: o.teachers.firstWhere((e) => e.id == _teacherId),
      classItem: o.classes.firstWhere((e) => e.id == _classId),
      subject: o.subjects.firstWhere((e) => e.id == _subjectId),
      day: _day,
      startMin: _start!,
      endMin: _end!,
      room: room.isEmpty ? null : room,
    );

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(scheduleAdminRepositoryProvider).save(slot);
      if (mounted) Navigator.of(context).pop(true);
    } on ScheduleConflictException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _error = 'Gagal menyimpan. Periksa koneksi lalu coba lagi.';
        _saving = false;
      });
    }
  }

  Widget _drop(
      String label,
      String? value,
      List<RefItem> items,
      ValueChanged<String?> onChanged,
      ) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final i in items)
            DropdownMenuItem(
                value: i.id,
                child: Text(i.name, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: _saving
            ? null
            : (v) {
          setState(() => _error = null);
          onChanged(v);
        },
      );

  Widget _timeButton(String label, int? value, bool isStart) => OutlinedButton(
    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    onPressed: _saving ? null : () => _pick(isStart),
    child: Text(value == null ? label : '$label  ${fmtMin(value)}'),
  );

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final o = widget.options;
    final editing = widget.initial != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(editing ? 'Ubah jadwal' : 'Tambah jadwal',
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            if (_error != null) ...[
              AuthErrorBanner(_error!),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<int>(
              initialValue: _day,
              decoration: const InputDecoration(labelText: 'Hari'),
              items: [
                for (var d = 1; d <= 6; d++)
                  DropdownMenuItem(value: d, child: Text(dayNames[d - 1])),
              ],
              onChanged: _saving
                  ? null
                  : (v) => setState(() {
                _day = v ?? _day;
                _error = null;
              }),
            ),
            const SizedBox(height: 12),
            _drop('Kelas', _classId, o.classes, (v) => _classId = v),
            const SizedBox(height: 12),
            _drop('Mata pelajaran', _subjectId, o.subjects,
                    (v) => _subjectId = v),
            const SizedBox(height: 12),
            _drop('Guru pengampu', _teacherId, o.teachers,
                    (v) => _teacherId = v),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _timeButton('Mulai', _start, true)),
              const SizedBox(width: 12),
              Expanded(child: _timeButton('Selesai', _end, false)),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: _room,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Ruang (opsional)',
                hintText: 'Contoh: R. 101',
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Simpan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}