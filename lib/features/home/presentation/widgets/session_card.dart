import 'package:flutter/material.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/core/utils/date_time_utils.dart';
import 'package:sia_akademik/features/home/domain/teaching_session.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.status,
    required this.now,
    required this.onAttendance,
    this.isFirst = false,
    this.isLast = false,
  });

  final TeachingSession session;
  final SessionStatus status;
  final DateTime now;
  final VoidCallback onAttendance;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: _TimeLabel(session: session, status: status),
          ),
          SizedBox(
            width: 24,
            child: _TimelineRail(
                status: status, isFirst: isFirst, isLast: isLast),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: _CardBody(
                session: session,
                status: status,
                now: now,
                onAttendance: onAttendance,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeLabel extends StatelessWidget {
  const _TimeLabel({required this.session, required this.status});
  final TeachingSession session;
  final SessionStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final finished = status == SessionStatus.finished;
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatClock(session.startTime),
            style: tt.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: finished ? cs.onSurfaceVariant : cs.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formatClock(session.endTime),
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _TimelineRail extends StatelessWidget {
  const _TimelineRail({
    required this.status,
    required this.isFirst,
    required this.isLast,
  });
  final SessionStatus status;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final line = cs.outlineVariant;

    final Widget dot = switch (status) {
      SessionStatus.ongoing => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: cs.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: cs.primary.withValues(alpha: 0.25), spreadRadius: 4),
          ],
        ),
      ),
      SessionStatus.upcoming => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: cs.surface,
          shape: BoxShape.circle,
          border: Border.all(color: cs.outline, width: 2),
        ),
      ),
      SessionStatus.finished => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: cs.outline, shape: BoxShape.circle),
      ),
    };

    return Column(
      children: [
        Container(
            width: 2, height: 20, color: isFirst ? Colors.transparent : line),
        dot,
        Expanded(
          child: Container(
              width: 2, color: isLast ? Colors.transparent : line),
        ),
      ],
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.session,
    required this.status,
    required this.now,
    required this.onAttendance,
  });
  final TeachingSession session;
  final SessionStatus status;
  final DateTime now;
  final VoidCallback onAttendance;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final ongoing = status == SessionStatus.ongoing;
    final finished = status == SessionStatus.finished;

    final bg = ongoing
        ? Color.alphaBlend(cs.primary.withValues(alpha: 0.06), cs.surface)
        : cs.surface;
    final titleColor = finished ? cs.onSurfaceVariant : cs.onSurface;

    return AppCard(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: ongoing ? cs.primary : cs.outlineVariant,
          width: ongoing ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        // Sesi yang belum mulai tidak bisa diabsen.
        onTap: status == SessionStatus.upcoming ? null : onAttendance,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      session.subjectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700, color: titleColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusBadge(status),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _Meta(Icons.groups_outlined, session.className),
                  if (session.room != null)
                    _Meta(Icons.meeting_room_outlined, session.room!),
                ],
              ),
              if (ongoing) ...[
                const SizedBox(height: 12),
                _Progress(session: session, now: now),
              ],
              ..._footer(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _footer(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (session.attendanceSubmitted) {
      return [
        const SizedBox(height: 12),
        Row(children: [
          Icon(Icons.check_circle,
              size: 16,
              color: AppColors.attendance(AttendanceStatus.present)),
          const SizedBox(width: 6),
          Text('Absensi tersimpan',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ];
    }

    switch (status) {
      case SessionStatus.ongoing:
        return [
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onAttendance,
            icon: const Icon(Icons.fact_check_outlined, size: 18),
            label: const Text('Isi Absensi'),
          ),
        ];
      case SessionStatus.finished:
        return [
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.error_outline, size: 16, color: cs.error),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Absensi belum diisi',
                  style: tt.bodySmall?.copyWith(color: cs.error)),
            ),
            TextButton(
              onPressed: onAttendance,
              child: const Text('Lengkapi'),
            ),
          ]),
        ];
      case SessionStatus.upcoming:
        return const [];
    }
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(text,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.session, required this.now});
  final TeachingSession session;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = session.endTime.difference(session.startTime).inSeconds;
    final elapsed = now.difference(session.startTime).inSeconds;
    final value = total <= 0 ? 1.0 : (elapsed / total).clamp(0.0, 1.0);
    final remaining = session.endTime.difference(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 4,
            backgroundColor: cs.primary.withValues(alpha: 0.15),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sisa ${countdownLabel(remaining)}',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status);
  final SessionStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (status) {
      SessionStatus.upcoming =>
      ('Akan datang', cs.surfaceContainerHigh, cs.onSurfaceVariant),
      SessionStatus.ongoing => ('Berlangsung', cs.primary, cs.onPrimary),
      SessionStatus.finished =>
      ('Selesai', Colors.transparent, cs.onSurfaceVariant),
    };
    final Widget lead = switch (status) {
      SessionStatus.ongoing => _PulsingDot(color: fg),
      SessionStatus.upcoming => Icon(Icons.schedule, size: 14, color: fg),
      SessionStatus.finished => Icon(Icons.check, size: 14, color: fg),
    };

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: status == SessionStatus.finished ? 0 : 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          lead,
          const SizedBox(width: 6),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color});
  final Color color;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
    );
    if (MediaQuery.disableAnimationsOf(context)) return dot;
    return FadeTransition(
      opacity: Tween<double>(begin: 0.3, end: 1).animate(_c),
      child: dot,
    );
  }
}