import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/domain/change_request_models.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/change_request_providers.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

String _dt(DateTime t) => DateFormat('d MMM y, HH:mm', 'id_ID').format(t);

Future<void> _reject(
    BuildContext context, WidgetRef ref, ChangeRequestItem item) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (_) => _RejectDialog(teacher: displayNameOf(item.teacherName)),
  );
  if (reason == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref
        .read(changeRequestRepositoryProvider)
        .reject(requestId: item.request.id, reason: reason);
    ref.invalidate(changeRequestsProvider);
    messenger.showSnackBar(
        const SnackBar(content: Text('Permintaan ditolak.')));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan. Coba lagi.')));
  }
}

class ChangeRequestsPage extends ConsumerWidget {
  const ChangeRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final tab = ref.watch(changeTabProvider);
    final all = ref.watch(changeRequestsProvider);

    int count(ChangeRequestStatus s) =>
        all.value?.where((e) => e.request.status == s).length ?? 0;

    return LayoutBuilder(builder: (context, c) {
      final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    'Permintaan guru untuk mengubah absensi yang sudah lewat harinya.',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => ref.invalidate(changeRequestsProvider),
                ),
              ]),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final s in ChangeRequestStatus.values) ...[
                    if (s != ChangeRequestStatus.values.first)
                      const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('${s.label} (${count(s)})'),
                      selected: tab == s,
                      onSelected: (_) =>
                          ref.read(changeTabProvider.notifier).set(s),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 16),
              all.when(
                loading: () => const Column(children: [
                  SkeletonBox(height: 170),
                  SizedBox(height: 8),
                  SkeletonBox(height: 170),
                ]),
                error: (e, _) => ErrorState(
                  message: 'Permintaan gagal dimuat.',
                  onRetry: () => ref.invalidate(changeRequestsProvider),
                ),
                data: (list) {
                  final shown =
                  list.where((e) => e.request.status == tab).toList();
                  if (shown.isEmpty) {
                    return EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'Tidak ada permintaan ${tab.label.toLowerCase()}',
                    );
                  }
                  return AdaptiveGrid(
                    spacing: 8,
                    minColumnWidth: 480,
                    children: [
                      for (final e in shown)
                        _RequestCard(
                          item: e,
                          onEdit: () => context.push(
                              '/admin/change-requests/${e.request.id}/edit'),
                          onReject: () => _reject(context, ref, e),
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

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.item,
    required this.onEdit,
    required this.onReject,
  });
  final ChangeRequestItem item;
  final VoidCallback onEdit;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final a = item.attendance;
    final r = item.request;

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
        ),
      ]),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('${a.subjectName} · ${a.className}',
                    style: tt.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              _StatusBadge(r.status),
            ]),
            const SizedBox(height: 4),
            line(Icons.person_outline, item.teacherName),
            line(Icons.event_outlined,
                'Absensi ${formatLongDate(a.date)} · '
                    '${fmtMin(a.startMin)}–${fmtMin(a.endMin)}'),
            line(Icons.schedule, 'Diajukan ${_dt(r.createdAt)}'),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Permintaan guru',
                      style: tt.labelMedium
                          ?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(r.reason, style: tt.bodyMedium),
                ],
              ),
            ),
            if (r.status == ChangeRequestStatus.rejected &&
                (r.response ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Alasan penolakan: ${r.response}',
                    style: tt.bodySmall?.copyWith(color: cs.onErrorContainer)),
              ),
            ],
            if (r.status == ChangeRequestStatus.pending) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: cs.error),
                      onPressed: onReject,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Tolak'),
                    ),
                    FilledButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah absensi'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status);
  final ChangeRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      ChangeRequestStatus.pending => (const Color(0xFFEF6C00), Icons.schedule),
      ChangeRequestStatus.done =>
      (const Color(0xFF2E7D32), Icons.check_circle),
      ChangeRequestStatus.rejected => (const Color(0xFFC62828), Icons.cancel),
    };
    final tone = Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(color, Colors.white, 0.45)!
        : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: tone),
        const SizedBox(width: 6),
        Text(status.label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: tone, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.teacher});
  final String teacher;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _controller.text.trim();
    if (t.length < 3) {
      setState(() => _error = 'Alasan wajib diisi (min. 3 karakter)');
      return;
    }
    Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text('Tolak permintaan ${widget.teacher}?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 150,
          minLines: 2,
          maxLines: 3,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: 'Alasan penolakan (wajib)',
            hintText: 'Contoh: Surat dokter belum diterima',
            errorText: _error,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          onPressed: _submit,
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}