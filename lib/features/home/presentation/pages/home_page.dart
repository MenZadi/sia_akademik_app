import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/features/home/domain/teaching_session.dart';
import 'package:sia_akademik/features/home/presentation/providers/schedule_providers.dart';
import 'package:sia_akademik/features/home/presentation/widgets/session_card.dart';
import 'package:sia_akademik/features/home/presentation/widgets/upcoming_class_banner.dart';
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

    final header = _Header(now: now, name: name);

    final banner = AnimatedSize(
      duration: const Duration(milliseconds: 250),
      alignment: Alignment.topCenter,
      child: alert == null
          ? const SizedBox(width: double.infinity)
          : Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: UpcomingClassBanner(
            key: ValueKey(alert.id), session: alert),
      ),
    );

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
          maxWidth: wide ? 1120 : 720,
          child: wide
              ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header,
                    const SizedBox(height: 20),
                    banner,
                    list,
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(flex: 2, child: _SummaryCard(stats: stats)),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 20),
              banner,
              _StatsRow(stats: stats),
              const SizedBox(height: 24),
              list,
            ],
          ),
        ),
      );
    });
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.now, required this.name});
  final DateTime now;
  final String name;

  String get _displayName => name.split(',').first.trim();

  String get _initials {
    final parts = _displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final second = parts.length > 1 ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: cs.primaryContainer,
              child: Text(
                _initials,
                style: tt.titleMedium?.copyWith(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greetingFor(now),
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 14, color: cs.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(
                formatLongDate(now),
                style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});
  final _DayStats stats;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(child: _StatTile(value: stats.total, label: 'Total sesi')),
        const SizedBox(width: 12),
        Expanded(child: _StatTile(value: stats.finished, label: 'Selesai')),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            value: stats.pending,
            label: 'Belum diabsen',
            valueColor: stats.pending > 0 ? cs.error : null,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label, this.valueColor});
  final int value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$value',
              style: tt.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700, color: valueColor)),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _ScheduleSection extends StatelessWidget {
  const _ScheduleSection({
    required this.sessions,
    required this.now,
    required this.onAttendance,
  });
  final List<TeachingSession> sessions;
  final DateTime now;
  final void Function(TeachingSession) onAttendance;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Jadwal Hari Ini',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (sessions.isEmpty)
          const EmptyState(
            icon: Icons.event_available_outlined,
            title: 'Tidak ada jadwal mengajar hari ini',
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.stats});
  final _DayStats stats;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, int value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        Text('$value',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      ]),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ringkasan Hari Ini',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            row(Icons.event_note_outlined, 'Total sesi', stats.total),
            const Divider(height: 1),
            row(Icons.play_circle_outline, 'Berlangsung', stats.ongoing),
            const Divider(height: 1),
            row(Icons.check_circle_outline, 'Selesai', stats.finished),
            const Divider(height: 1),
            row(Icons.pending_actions_outlined, 'Absensi belum diisi',
                stats.pending),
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
      maxWidth: 720,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonBox(height: 44, width: 260),
          SizedBox(height: 20),
          SkeletonBox(height: 72),
          SizedBox(height: 24),
          SkeletonBox(height: 110),
          SizedBox(height: 12),
          SkeletonBox(height: 110),
          SizedBox(height: 12),
          SkeletonBox(height: 110),
        ],
      ),
    );
  }
}