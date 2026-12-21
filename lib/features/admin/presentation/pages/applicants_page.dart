import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/domain/applicant_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/applicant_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/features/admin/presentation/providers/schedule_admin_providers.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

String _date(DateTime t) => DateFormat('d MMM y, HH:mm', 'id_ID').format(t);

Future<void> _approve(
    BuildContext context, WidgetRef ref, Applicant a) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Setujui akun?'),
      content: Text('${displayNameOf(a.name)} (NIP ${a.nip}) akan bisa '
          'masuk ke aplikasi dan dipilih pada Jadwal Mengajar.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Setujui'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(applicantRepositoryProvider).approve(a.id);
    ref.invalidate(applicantsProvider);
    ref.invalidate(scheduleOptionsProvider);
    messenger.showSnackBar(
        SnackBar(content: Text('Akun ${displayNameOf(a.name)} disetujui.')));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan. Coba lagi.')));
  }
}

Future<void> _reject(BuildContext context, WidgetRef ref, Applicant a) async {
  final reason = await showDialog<String>(
    context: context,
    builder: (_) => _RejectDialog(name: displayNameOf(a.name)),
  );
  if (reason == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ref.read(applicantRepositoryProvider).reject(a.id, reason);
    ref.invalidate(applicantsProvider);
    messenger.showSnackBar(
        SnackBar(content: Text('Akun ${displayNameOf(a.name)} ditolak.')));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan. Coba lagi.')));
  }
}

class ApplicantsPage extends ConsumerWidget {
  const ApplicantsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final tab = ref.watch(applicantTabProvider);
    final all = ref.watch(applicantsProvider);

    int count(AccountStatus s) =>
        all.value?.where((a) => a.status == s).length ?? 0;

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
                    'Periksa data guru yang mendaftar, lalu setujui atau tolak.',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => ref.invalidate(applicantsProvider),
                ),
              ]),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final s in AccountStatus.values) ...[
                    if (s != AccountStatus.values.first)
                      const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('${_tabLabel(s)} (${count(s)})'),
                      selected: tab == s,
                      onSelected: (_) =>
                          ref.read(applicantTabProvider.notifier).set(s),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 16),
              all.when(
                loading: () => const Column(children: [
                  SkeletonBox(height: 132),
                  SizedBox(height: 8),
                  SkeletonBox(height: 132),
                ]),
                error: (e, _) => ErrorState(
                  message: 'Data pendaftar gagal dimuat.',
                  onRetry: () => ref.invalidate(applicantsProvider),
                ),
                data: (list) {
                  final shown = list.where((a) => a.status == tab).toList();
                  if (shown.isEmpty) {
                    return EmptyState(
                      icon: Icons.how_to_reg_outlined,
                      title: 'Tidak ada akun ${_tabLabel(tab).toLowerCase()}',
                    );
                  }
                  return AdaptiveGrid(
                    spacing: 8,
                    minColumnWidth: 480,
                    children: [
                      for (final a in shown)
                        _ApplicantCard(
                          applicant: a,
                          onApprove: () => _approve(context, ref, a),
                          onReject: () => _reject(context, ref, a),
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

String _tabLabel(AccountStatus s) => switch (s) {
  AccountStatus.pending => 'Menunggu',
  AccountStatus.approved => 'Disetujui',
  AccountStatus.rejected => 'Ditolak',
};

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.applicant,
    required this.onApprove,
    required this.onReject,
  });
  final Applicant applicant;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final a = applicant;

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
              CircleAvatar(
                backgroundColor: cs.primaryContainer,
                child: Text(initialsOf(a.name),
                    style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name,
                        style: tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text('NIP ${a.nip}',
                        style: tt.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              _StatusBadge(a.status),
            ]),
            const SizedBox(height: 8),
            line(Icons.mail_outline, a.email),
            line(Icons.phone_outlined, a.phone),
            line(Icons.schedule, 'Mendaftar ${_date(a.createdAt)}'),
            if (a.status == AccountStatus.rejected &&
                (a.rejectReason ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cs.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Alasan penolakan: ${a.rejectReason}',
                    style: tt.bodySmall?.copyWith(color: cs.onErrorContainer)),
              ),
            ],
            if (a.status != AccountStatus.approved) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (a.status == AccountStatus.pending)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor: cs.error),
                        onPressed: onReject,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Tolak'),
                      ),
                    FilledButton.icon(
                      onPressed: onApprove,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Setujui'),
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
  final AccountStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      AccountStatus.pending => (const Color(0xFFEF6C00), Icons.schedule),
      AccountStatus.approved => (const Color(0xFF2E7D32), Icons.check_circle),
      AccountStatus.rejected => (const Color(0xFFC62828), Icons.cancel),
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
        Text(_tabLabel(status),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: tone, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.name});
  final String name;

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
    return AlertDialog(
      title: Text('Tolak ${widget.name}?'),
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
            hintText: 'Contoh: NIP tidak ditemukan pada data sekolah',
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
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _submit,
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}