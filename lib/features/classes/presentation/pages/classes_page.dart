import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/features/admin/domain/schedule_models.dart';
import 'package:sia_akademik/features/classes/domain/class_models.dart';
import 'package:sia_akademik/features/classes/presentation/providers/class_providers.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';
import 'package:sia_akademik/shared/widgets/page_header.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';

class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({super.key});

  @override
  ConsumerState<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends ConsumerState<ClassesPage> {
  String _query = '';

  void _openStudents(TeachingClass k) {
    if (context.isCompact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          builder: (_, controller) =>
              _StudentList(item: k, controller: controller),
        ),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
            child: _StudentList(item: k),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(teachingClassesProvider);
    final today = DateTime.now().weekday;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;

          return RefreshIndicator(
            onRefresh: () => ref.refresh(teachingClassesProvider.future),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
              child: MaxWidthBox(
                maxWidth: 1400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PageHeader(
                      title: 'Kelas Saya',
                      subtitle: 'Kelas dan mata pelajaran yang Anda ampu.',
                    ),
                    const SizedBox(height: 16),
                    classes.when(
                      loading: () => const Column(children: [
                        SkeletonBox(height: 110),
                        SizedBox(height: 12),
                        SkeletonBox(height: 150),
                      ]),
                      error: (e, _) => ErrorState(
                        message: 'Daftar kelas gagal dimuat.',
                        onRetry: () => ref.invalidate(teachingClassesProvider),
                      ),
                      data: (all) {
                        if (all.isEmpty) {
                          return const EmptyState(
                            icon: Icons.class_outlined,
                            title: 'Belum ada kelas',
                            message:
                            'Admin belum menetapkan jadwal mengajar untuk Anda.',
                          );
                        }
                        final students =
                        all.fold<int>(0, (s, k) => s + k.studentCount);
                        final meetings =
                        all.fold<int>(0, (s, k) => s + k.meetings.length);
                        final todayCount =
                            all.where((k) => k.hasMeetingOn(today)).length;

                        final q = _query.trim().toLowerCase();
                        final list = all
                            .where((k) =>
                        q.isEmpty ||
                            k.className.toLowerCase().contains(q) ||
                            k.subjectName.toLowerCase().contains(q))
                            .toList()
                          ..sort((a, b) {
                            final ta = a.hasMeetingOn(today) ? 0 : 1;
                            final tb = b.hasMeetingOn(today) ? 0 : 1;
                            return ta != tb
                                ? ta.compareTo(tb)
                                : a.className.compareTo(b.className);
                          });

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MetricGrid(children: [
                              MetricCard(
                                icon: Icons.class_outlined,
                                color: const Color(0xFF3949AB),
                                label: 'Kelas diampu',
                                value: '${all.length}',
                                sub: 'kelas dan mapel',
                              ),
                              MetricCard(
                                icon: Icons.groups_outlined,
                                color: const Color(0xFF00897B),
                                label: 'Total siswa',
                                value: '$students',
                                sub: 'di seluruh kelas',
                              ),
                              MetricCard(
                                icon: Icons.event_repeat_outlined,
                                color: const Color(0xFFEF6C00),
                                label: 'Jadwal mingguan',
                                value: '$meetings',
                                sub: 'pertemuan per minggu',
                              ),
                              MetricCard(
                                icon: Icons.today_outlined,
                                color: const Color(0xFF2E7D32),
                                label: 'Mengajar hari ini',
                                value: '$todayCount',
                                sub: 'kelas',
                              ),
                            ]),
                            const SizedBox(height: 20),
                            ConstrainedBox(
                              constraints:
                              const BoxConstraints(maxWidth: 480),
                              child: TextField(
                                decoration: const InputDecoration(
                                  hintText: 'Cari kelas atau mata pelajaran',
                                  prefixIcon: Icon(Icons.search),
                                  isDense: true,
                                ),
                                onChanged: (v) => setState(() => _query = v),
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (list.isEmpty)
                              const EmptyState(
                                icon: Icons.search_off,
                                title: 'Kelas tidak ditemukan',
                              )
                            else
                              AdaptiveGrid(
                                minColumnWidth: 360,
                                children: [
                                  for (final k in list)
                                    _ClassCard(
                                      item: k,
                                      today: today,
                                      onTap: () => _openStudents(k),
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
            ),
          );
        }),
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.item,
    required this.today,
    required this.onTap,
  });
  final TeachingClass item;
  final int today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isToday = item.hasMeetingOn(today);

    return AppCard(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isToday ? cs.primary : cs.outlineVariant,
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.groups_outlined,
                      color: cs.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.className,
                          style: tt.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(item.subjectName,
                          style: tt.bodyMedium
                              ?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (isToday)
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('Hari ini',
                        style: tt.labelMedium?.copyWith(
                            color: cs.onPrimary, fontWeight: FontWeight.w600)),
                  ),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Icon(Icons.people_outline,
                    size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Text('${item.studentCount} siswa',
                    style:
                    tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              ]),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              for (final m in item.meetings)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    SizedBox(
                      width: 64,
                      child: Text(
                        dayNames[m.day - 1],
                        style: tt.bodyMedium?.copyWith(
                          fontWeight: m.day == today ? FontWeight.w700 : null,
                          color: m.day == today ? cs.primary : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        m.room == null
                            ? m.timeLabel
                            : '${m.timeLabel} · ${m.room}',
                        style: tt.bodyMedium
                            ?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ),
                  ]),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text('Lihat siswa',
                    style: tt.labelLarge?.copyWith(
                        color: cs.primary, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentList extends ConsumerWidget {
  const _StudentList({required this.item, this.controller});
  final TeachingClass item;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final students = ref.watch(classStudentsProvider(item.classId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.className} · ${item.subjectName}',
                  style:
                  tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text('${item.studentCount} siswa',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: students.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorState(
              message: 'Daftar siswa gagal dimuat.',
              onRetry: () =>
                  ref.invalidate(classStudentsProvider(item.classId)),
            ),
            data: (list) => ListView.separated(
              controller: controller,
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) => ListTile(
                dense: true,
                leading: SizedBox(
                  width: 28,
                  child: Text('${i + 1}',
                      style:
                      tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ),
                title: Text(list[i].name),
                subtitle: Text('NIS ${list[i].nis}'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}