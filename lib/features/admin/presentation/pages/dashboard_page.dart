import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';
import 'package:sia_akademik/features/attendance/domain/submitted_attendance.dart'
    show isSameDay;
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/domain/dashboard_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/dashboard_providers.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dashboardProvider);

    return LayoutBuilder(builder: (context, c) {
      final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;
      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: data.when(
            loading: () => const _DashboardSkeleton(),
            error: (e, _) => ErrorState(
              message: 'Dashboard gagal dimuat.',
              onRetry: () => ref.invalidate(dashboardProvider),
            ),
            data: (s) => _Content(summary: s, width: c.maxWidth - pad * 2),
          ),
        ),
      );
    });
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.summary, required this.width});
  final DashboardSummary summary;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = summary;
    final wide = width >= 900;
    const gap = 16.0;

    final weekCard = _WeekCard(week: s.week);
    final donutCard = _StatusCard(counts: s.monthCounts);
    final actionCard = _ActionsCard(summary: s);
    final classCard = _ClassRatesCard(rates: s.classRates);

    Widget pair(Widget a, Widget b, {int fa = 1, int fb = 1}) => wide
        ? IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: fa, child: a),
          const SizedBox(width: gap),
          Expanded(flex: fb, child: b),
        ],
      ),
    )
        : Column(children: [a, const SizedBox(height: gap), b]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Banner(summary: s),
        const SizedBox(height: gap),
        _StatGrid(summary: s, width: width),
        const SizedBox(height: gap),
        pair(weekCard, donutCard, fa: 3, fb: 2),
        const SizedBox(height: gap),
        pair(actionCard, classCard),
      ],
    );
  }
}

// ---------------- Banner ----------------

class _Banner extends ConsumerWidget {
  const _Banner({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final user = ref.watch(authControllerProvider);
    final s = summary;
    final todo = s.pendingApplicants + s.pendingChanges;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Selamat datang, ${displayNameOf(user?.name ?? 'Admin')}!',
            style: tt.titleLarge?.copyWith(
                color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          'Hari ini ${s.sessionsSubmitted} dari ${s.sessionsToday} sesi sudah '
              'diabsen.${todo > 0 ? ' Ada $todo hal menunggu tindakan Anda.' : ' Tidak ada yang menunggu tindakan.'}',
          style: tt.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(
            onPressed: () => context.go('/admin/recap'),
            child: const Text('Buka rekap absensi'),
          ),
          if (todo > 0)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onPrimaryContainer,
                  side: BorderSide(color: cs.onPrimaryContainer)),
              onPressed: () => context.go(s.pendingApplicants > 0
                  ? '/admin/applicants'
                  : '/admin/change-requests'),
              child: const Text('Tinjau sekarang'),
            ),
        ]),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Expanded(child: text),
        if (MediaQuery.sizeOf(context).width >= 600) ...[
          const SizedBox(width: 16),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: cs.onPrimaryContainer.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.insights_rounded,
                size: 48, color: cs.onPrimaryContainer),
          ),
        ],
      ]),
    );
  }
}

// ---------------- Kartu statistik ----------------

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.summary, required this.width});
  final DashboardSummary summary;
  final double width;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    const gap = 12.0;
    final cols = width >= 900 ? 4 : 2;
    final w = (width - gap * (cols - 1)) / cols;

    final items = [
      _StatCard(
        icon: Icons.groups_outlined,
        color: const Color(0xFF3949AB),
        label: 'Siswa',
        value: '${s.studentCount}',
        sub: 'di ${s.classCount} kelas',
      ),
      _StatCard(
        icon: Icons.school_outlined,
        color: const Color(0xFF00897B),
        label: 'Guru aktif',
        value: '${s.teacherCount}',
        sub: s.pendingApplicants > 0
            ? '${s.pendingApplicants} menunggu persetujuan'
            : 'Semua akun diproses',
      ),
      _StatCard(
        icon: Icons.event_available_outlined,
        color: const Color(0xFFEF6C00),
        label: 'Sesi hari ini',
        value: '${s.sessionsSubmitted}/${s.sessionsToday}',
        sub: 'sudah diabsen',
      ),
      _StatCard(
        icon: Icons.how_to_reg_outlined,
        color: const Color(0xFF2E7D32),
        label: 'Kehadiran hari ini',
        value: s.todayRate == null ? '–' : '${s.todayRate!.toStringAsFixed(1)}%',
        sub: s.todayRate == null
            ? 'Belum ada absensi'
            : 'dari sesi yang sudah diabsen',
      ),
    ];

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [for (final i in items) SizedBox(width: w, child: i)],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.sub,
  });
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 12),
            Text(label,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 2),
            Text(value,
                style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

// ---------------- Kartu dasar ----------------

class _Panel extends StatelessWidget {
  const _Panel({required this.title, this.subtitle, required this.child});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (subtitle != null)
              Text(subtitle!,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

// ---------------- Grafik batang ----------------

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week});
  final List<DayRate> week;

  static const _min = 70.0; // skala mulai 70%
  static const _barArea = 140.0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fmt = DateFormat('E', 'id_ID');
    final today = DateTime.now();

    return _Panel(
      title: 'Kehadiran 7 hari terakhir',
      subtitle: 'Persentase siswa hadir per hari (skala mulai 70%)',
      child: SizedBox(
        height: _barArea + 52,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final d in week)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      d.rate == null ? 'Libur' : '${d.rate!.round()}%',
                      style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 28,
                      height: d.rate == null
                          ? 6
                          : math.max(
                          8,
                          ((d.rate! - _min) / (100 - _min))
                              .clamp(0.0, 1.0) *
                              _barArea),
                      decoration: BoxDecoration(
                        color: d.rate == null
                            ? cs.surfaceContainerHighest
                            : isSameDay(d.date, today)
                            ? cs.primary
                            : cs.primary.withValues(alpha: 0.28),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(fmt.format(d.date),
                        style: tt.labelMedium?.copyWith(
                            fontWeight: isSameDay(d.date, today)
                                ? FontWeight.w700
                                : null)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Donat ----------------

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.counts});
  final Map<AttendanceStatus, int> counts;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final presentPct =
    total == 0 ? 0.0 : (counts[AttendanceStatus.present]! / total * 100);

    return _Panel(
      title: 'Komposisi bulan ini',
      subtitle: DateFormat('MMMM y', 'id_ID').format(DateTime.now()),
      child: Column(
        children: [
          SizedBox(
            width: 160,
            height: 160,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(160, 160),
                  painter: _DonutPainter(
                    values: [
                      for (final s in AttendanceStatus.values)
                        (counts[s] ?? 0).toDouble()
                    ],
                    colors: [
                      for (final s in AttendanceStatus.values)
                        AppColors.attendance(s)
                    ],
                    track: cs.surfaceContainerHighest,
                  ),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${presentPct.toStringAsFixed(1)}%',
                      style: tt.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  Text('Hadir',
                      style:
                      tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final s in AttendanceStatus.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.attendance(s),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(s.label, style: tt.bodyMedium)),
                Text('${counts[s] ?? 0}',
                    style: tt.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.track,
  });
  final List<double> values;
  final List<Color> colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 20.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: math.min(size.width, size.height) / 2 - stroke / 2,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);

    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;

    var start = -math.pi / 2;
    const gap = 0.03;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = values[i] / total * math.pi * 2;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = colors[i];
      canvas.drawArc(rect, start, math.max(0.0, sweep - gap), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values != values || old.track != track;
}

// ---------------- Perlu tindakan ----------------

class _ActionsCard extends StatelessWidget {
  const _ActionsCard({required this.summary});
  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final rows = [
      (Icons.how_to_reg_outlined, 'Pendaftar guru menunggu',
      s.pendingApplicants, '/admin/applicants'),
      (Icons.edit_note, 'Permintaan perubahan absensi', s.pendingChanges,
      '/admin/change-requests'),
      (Icons.error_outline, 'Pesan WhatsApp gagal terkirim', s.failedWa,
      '/admin/wa-logs'),
      (Icons.pending_actions_outlined, 'Sesi hari ini belum diabsen',
      s.sessionsPending, '/admin/recap'),
    ];
    final allClear = rows.every((r) => r.$3 == 0);

    return _Panel(
      title: 'Perlu tindakan',
      subtitle: allClear ? 'Semua beres.' : 'Ketuk untuk membuka halamannya',
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          _ActionRow(
            icon: rows[i].$1,
            label: rows[i].$2,
            count: rows[i].$3,
            onTap: () => context.go(rows[i].$4),
          ),
        ],
      ]),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final active = count > 0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(children: [
          Icon(icon, color: active ? cs.primary : cs.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                style: tt.bodyMedium?.copyWith(
                    color: active ? null : cs.onSurfaceVariant)),
          ),
          if (active)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$count',
                  style: tt.labelLarge?.copyWith(
                      color: cs.onErrorContainer,
                      fontWeight: FontWeight.w700)),
            )
          else
            Icon(Icons.check_circle,
                size: 20, color: AppColors.attendance(AttendanceStatus.present)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: cs.outline),
        ]),
      ),
    );
  }
}

// ---------------- Kehadiran per kelas ----------------

class _ClassRatesCard extends StatelessWidget {
  const _ClassRatesCard({required this.rates});
  final List<ClassRate> rates;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return _Panel(
      title: 'Kehadiran per kelas',
      subtitle: 'Bulan ini, dari yang terendah',
      child: rates.isEmpty
          ? const Text('Belum ada data.')
          : Column(children: [
        for (final r in rates)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(r.name,
                        style: tt.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  Text('${r.rate.toStringAsFixed(1)}%',
                      style: tt.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: r.rate < 75 ? cs.error : null)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (r.rate / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: r.rate < 75 ? cs.error : cs.primary,
                    backgroundColor: cs.surfaceContainerHighest,
                  ),
                ),
              ],
            ),
          ),
      ]),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(children: [
      SkeletonBox(height: 130),
      SizedBox(height: 16),
      Row(children: [
        Expanded(child: SkeletonBox(height: 130)),
        SizedBox(width: 12),
        Expanded(child: SkeletonBox(height: 130)),
      ]),
      SizedBox(height: 16),
      SkeletonBox(height: 260),
    ]);
  }
}