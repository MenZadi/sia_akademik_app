import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/features/home/domain/teaching_session.dart';
import 'package:sia_akademik/features/home/presentation/providers/schedule_providers.dart';

class UpcomingClassBanner extends ConsumerWidget {
  const UpcomingClassBanner({super.key, required this.session});
  final TeachingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final now = ref.watch(clockProvider).value ?? DateTime.now();
    final remaining = session.startTime.difference(now);

    final details = [
      formatTimeRange(session.startTime, session.endTime),
      if (session.room != null) session.room!,
    ].join(' · ');

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kelas dimulai dalam ${countdownLabel(remaining)}',
          style: tt.titleMedium?.copyWith(
            color: cs.onTertiaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text('${session.subjectName} · ${session.className}',
            style: tt.bodyLarge?.copyWith(color: cs.onTertiaryContainer)),
        Text(details,
            style: tt.bodyMedium?.copyWith(color: cs.onTertiaryContainer)),
      ],
    );

    final action = FilledButton.icon(
      onPressed: () => context.push('/attendance/${session.id}'),
      icon: const Icon(Icons.fact_check_outlined),
      label: const Text('Mulai Absensi'),
    );

    final close = IconButton(
      tooltip: 'Tutup',
      icon: Icon(Icons.close, color: cs.onTertiaryContainer),
      onPressed: () =>
          ref.read(dismissedAlertsProvider.notifier).dismiss(session.id),
    );

    final icon = Icon(Icons.notifications_active_outlined,
        size: 28, color: cs.onTertiaryContainer);

    return Semantics(
      container: true,
      child: Material(
        color: cs.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(builder: (context, c) {
            if (c.maxWidth >= 520) {
              return Row(children: [
                icon,
                const SizedBox(width: 12),
                Expanded(child: info),
                const SizedBox(width: 12),
                action,
                close,
              ]);
            }
            return Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                icon,
                const SizedBox(width: 12),
                Expanded(child: info),
                close,
              ]),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: action),
            ]);
          }),
        ),
      ),
    );
  }
}