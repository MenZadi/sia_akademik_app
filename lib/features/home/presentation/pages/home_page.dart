import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/home/domain/teaching_session.dart';
import 'package:sia_akademik/features/home/presentation/providers/schedule_providers.dart';
import 'package:sia_akademik/features/home/presentation/widgets/session_card.dart';
import 'package:sia_akademik/features/home/presentation/widgets/upcoming_class_banner.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';
import 'package:sia_akademik/shared/widgets/page_header.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(todayScheduleProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: schedule.when(
          loading: () => const _HomeSkeleton(),
          error: (e, _) => ErrorState(
            message: 'Jadwal gagal dimuat.',
            onRetry: () => ref.invalidate(todayScheduleProvider),
          ),
          data: (data) => RefreshIndicator(
            onRefresh: () => ref.refresh(todayScheduleProvider.future),
            child: _HomeContent(schedule: data),
          ),
        ),
      ),
    );
  }
}

class _DayStats {
  _DayStats(List<TeachingSession> sessions, DateTime now)
      : total = sessions.length,
        finished = sessions
            .where((s) => s.statusAt(now) == SessionStatus.finished)
            .length,
        ongoing = sessions
            .where((s) => s.statusAt(now) == SessionStatus.ongoing)
            .length,
        pending = sessions
            .where((s) =>
        s.statusAt(now) != SessionStatus.upcoming &&
            !s.attendanceSubmitted)
            .length;

  final int total;
  final int finished;
  final int ongoing;
  final int pending;
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.schedule});
  final TodaySchedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider).value ?? schedule.serverTime;
    final alert = ref.watch(upcomingAlertProvider);
    final name = ref.watch(currentTeacherNameProvider);
    final sessions = schedule.sessions;
    final stats = _DayStats(sessions, now);

    final banner = AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: alert == null
          ? const SizedBox(width: double.infinity)
          : Padding(
        padding: const EdgeInsets.only(top: 16),
        child: UpcomingClassBanner(
            key: ValueKey(alert.id), session: alert),
      ),
    );

    final metrics = MetricGrid(children: [
      MetricCard(
        icon: Icons.event_note_outlined,
        color: const Color(0xFF3949AB),
        label: 'Total sesi',
        value: '${stats.total}',
        sub: 'hari ini',
      ),
      MetricCard(
        icon: Icons.play_circle_outline,
        color: const Color(0xFFEF6C00),
        label: 'Berlangsung',
        value: '${stats.ongoing}',
        sub: stats.ongoing > 0 ? 'sedang mengajar' : 'tidak ada',
      ),
      MetricCard(
        icon: Icons.check_circle_outline,
        color: const Color(0xFF2E7D32),
        label: 'Selesai',
        value: '${stats.finished}',
        sub: 'sesi',
      ),
      MetricCard(
        icon: Icons.pending_actions_outlined,
        color: stats.pending > 0
            ? const Color(0xFFC62828)
            : const Color(0xFF607D8B),
        label: 'Belum diabsen',
        value: '${stats.pending}',
        sub: stats.pending > 0 ? 'segera lengkapi' : 'semua beres',
      ),
    ]);

    final list = _ScheduleSection(
      sessions: sessions,
      now: now,
      onAttendance: (s) => context.push('/attendance/${s.id}'),
    );

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= Breakpoints.expanded;
      final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;

      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GreetingBanner(now: now, name: name, total: stats.total),
              banner,
              const SizedBox(height: 16),
              metrics,
              const SizedBox(height: 24),
              // Judul di atas Row supaya kartu kiri dan kanan sejajar.
              if (wide) ...[
                const PageHeader(
                    title: 'Jadwal Hari Ini',
                    subtitle: 'Urutan sesi mengajar Anda hari ini.'),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _ScheduleSection(
                        sessions: sessions,
                        now: now,
                        showHeader: false,
                        onAttendance: (s) =>
                            context.push('/attendance/${s.id}'),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _NextUp(
                            sessions: sessions,
                            now: now,
                            onAttendance: (s) =>
                                context.push('/attendance/${s.id}'),
                          ),
                          const SizedBox(height: 16),
                          const _Shortcuts(),
                        ],
                      ),
                    ),
                  ],
                ),
              ] else ...[
                list,
                const SizedBox(height: 24),
                const _Shortcuts(),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _GreetingBanner extends StatelessWidget {
  const _GreetingBanner({
    required this.now,
    required this.name,
    required this.total,
  });
  final DateTime now;
  final String name;
  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fg = cs.onPrimary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.25), cs.primary),
          ],
        ),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final showCount = c.maxWidth >= 560;
        return Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: cs.primaryContainer,
            child: Text(initialsOf(name),
                style: tt.titleLarge?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greetingFor(now),
                    style: tt.bodyMedium
                        ?.copyWith(color: fg.withValues(alpha: 0.85))),
                Text(displayNameOf(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleLarge
                        ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.calendar_today_outlined, size: 14, color: fg),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(formatLongDate(now),
                          overflow: TextOverflow.ellipsis,
                          style: tt.labelLarge?.copyWith(color: fg)),
                    ),
                  ]),
                ),
              ],
            ),
          ),
          if (showCount) ...[
            const SizedBox(width: 16),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$total',
                  style: tt.displaySmall
                      ?.copyWith(color: fg, fontWeight: FontWeight.w800)),
              Text('sesi hari ini',
                  style: tt.bodySmall
                      ?.copyWith(color: fg.withValues(alpha: 0.85))),
            ]),
          ],
        ]);
      }),
    );
  }
}

class _ScheduleSection extends StatelessWidget {
  const _ScheduleSection({
    required this.sessions,
    required this.now,
    required this.onAttendance,
    this.showHeader = true,
  });
  final List<TeachingSession> sessions;
  final DateTime now;
  final void Function(TeachingSession) onAttendance;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          const PageHeader(
              title: 'Jadwal Hari Ini',
              subtitle: 'Urutan sesi mengajar Anda hari ini.'),
          const SizedBox(height: 16),
        ],
        if (sessions.isEmpty)
          const EmptyState(
            icon: Icons.event_available_outlined,
            title: 'Tidak ada jadwal mengajar hari ini',
            message: 'Nikmati harimu. Jadwal berikutnya tampil di sini.',
          )
        else
          for (var i = 0; i < sessions.length; i++)
            SessionCard(
              session: sessions[i],
              status: sessions[i].statusAt(now),
              now: now,
              isFirst: i == 0,
              isLast: i == sessions.length - 1,
              onAttendance: () => onAttendance(sessions[i]),
            ),
      ],
    );
  }
}

/// Sesi yang sedang berlangsung atau berikutnya.
class _NextUp extends StatelessWidget {
  const _NextUp({
    required this.sessions,
    required this.now,
    required this.onAttendance,
  });
  final List<TeachingSession> sessions;
  final DateTime now;
  final void Function(TeachingSession) onAttendance;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    TeachingSession? s;
    for (final x in sessions) {
      if (x.statusAt(now) != SessionStatus.finished) {
        s = x;
        break;
      }
    }
    final ongoing = s?.statusAt(now) == SessionStatus.ongoing;

    return AppCard(
      lift: false,
      pressable: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              if (ongoing)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 8),
                  decoration:
                  BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                ),
              Text(ongoing ? 'Sedang berlangsung' : 'Sesi berikutnya',
                  style: tt.labelLarge?.copyWith(
                      color: ongoing ? cs.primary : cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),
            if (s == null)
              Row(children: [
                Icon(Icons.check_circle_outline, color: cs.outline),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Tidak ada sesi tersisa hari ini.',
                      style: tt.bodyMedium
                          ?.copyWith(color: cs.onSurfaceVariant)),
                ),
              ])
            else ...[
              Text(s.subjectName,
                  style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                [
                  s.className,
                  if (s.room != null) s.room!,
                ].join(' · '),
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(formatTimeRange(s.startTime, s.endTime),
                  style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              if (ongoing && !s.attendanceSubmitted)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => onAttendance(s!),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('Isi Absensi'),
                  ),
                )
              else if (ongoing)
                Row(children: [
                  const Icon(Icons.check_circle,
                      size: 18, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 6),
                  Text('Absensi tersimpan', style: tt.bodyMedium),
                ])
              else
                Text(
                    'Mulai dalam ${countdownLabel(s.startTime.difference(now))}',
                    style: tt.bodyMedium?.copyWith(color: cs.primary)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    Widget tile(IconData icon, String label, String path) => ListTile(
      dense: true,
      leading: Icon(icon, color: cs.primary),
      title: Text(label),
      trailing: Icon(Icons.chevron_right, color: cs.outline),
      onTap: () => context.go(path),
    );

    return AppCard(
      lift: false,
      pressable: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text('Pintasan',
                  style: tt.labelLarge?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700)),
            ),
            tile(Icons.class_outlined, 'Kelas saya', '/classes'),
            tile(Icons.history, 'Riwayat absensi', '/history'),
            tile(Icons.person_outline, 'Profil', '/profile'),
          ],
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return MaxWidthBox(
      maxWidth: 1400,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonBox(height: 110),
          SizedBox(height: 16),
          SkeletonBox(height: 120),
          SizedBox(height: 24),
          SkeletonBox(height: 110),
          SizedBox(height: 12),
          SkeletonBox(height: 110),
        ],
      ),
    );
  }
}
  