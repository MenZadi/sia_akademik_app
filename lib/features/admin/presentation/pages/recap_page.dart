import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/features/admin/domain/admin_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/status_chip.dart';
import 'package:sia_akademik/core/theme/app_colors.dart';

String _monthLabel(DateTime m) => DateFormat('MMMM y', 'id_ID').format(m);

class RecapPage extends ConsumerStatefulWidget {
  const RecapPage({super.key});

  @override
  ConsumerState<RecapPage> createState() => _RecapPageState();
}

class _RecapPageState extends ConsumerState<RecapPage> {
  ExportFormat? _exporting;

  Future<void> _export(ExportFormat format) async {
    setState(() => _exporting = format);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final name = await ref.read(adminRepositoryProvider).exportRecap(
        format: format,
        month: ref.read(recapMonthProvider),
        className: ref.read(recapClassProvider),
      );
      messenger.showSnackBar(
          SnackBar(content: Text('$name siap diunduh (mock).')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Ekspor gagal. Silakan coba lagi.')));
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Filter rekap',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            const Align(
                alignment: Alignment.centerLeft, child: _MonthStepper()),
            const SizedBox(height: 16),
            const _ClassDropdown(),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final rows = ref.watch(filteredRecapProvider);
    final month = ref.watch(recapMonthProvider);
    final cls = ref.watch(recapClassProvider);

    return LayoutBuilder(builder: (context, c) {
      final compact = c.maxWidth < Breakpoints.medium;
      final pad = compact ? 16.0 : 24.0;

      final exportButtons = _ExportButtons(
        exporting: _exporting,
        onExport: _export,
        expand: compact,
      );

      final header = compact
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Rekap kehadiran siswa per bulan',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 12),
          exportButtons,
        ],
      )
          : Row(
        children: [
          Expanded(
            child: Text('Rekap kehadiran siswa per bulan',
                style:
                tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
          ),
          exportButtons,
        ],
      );

      final filters = compact
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: _SearchField()),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Filter bulan dan kelas',
              icon: const Icon(Icons.tune),
              onPressed: _openFilterSheet,
            ),
          ]),
          const SizedBox(height: 12),
          Text('${_monthLabel(month)} · ${cls ?? 'Semua kelas'}',
              style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
        ],
      )
          : const Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _MonthStepper(),
          SizedBox(width: 200, child: _ClassDropdown()),
          SizedBox(width: 280, child: _SearchField()),
        ],
      );

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 16),
              filters,
              const SizedBox(height: 16),
              rows.when(
                loading: () => const Column(children: [
                  SkeletonBox(height: 72),
                  SizedBox(height: 12),
                  SkeletonBox(height: 280),
                ]),
                error: (e, _) => ErrorState(
                  message: 'Rekap gagal dimuat.',
                  onRetry: () => ref.invalidate(recapProvider),
                ),
                data: (list) {
                  if (list.isEmpty) {
                    return const EmptyState(
                      icon: Icons.search_off,
                      title: 'Data tidak ditemukan',
                      message: 'Ubah bulan, kelas, atau kata pencarian.',
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RecapStats(rows: list),
                      const SizedBox(height: 16),
                      _GroupedRecap(rows: list, compact: compact),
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

// ---------- Filter ----------

class _MonthStepper extends ConsumerWidget {
  const _MonthStepper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final month = ref.watch(recapMonthProvider);
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    void move(int d) => ref
        .read(recapMonthProvider.notifier)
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
              child: Text(_monthLabel(month),
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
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

class _ClassDropdown extends ConsumerWidget {
  const _ClassDropdown();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(recapClassProvider);
    final classes = ref.watch(classNamesProvider).value ?? const <String>[];

    return DropdownButtonFormField<String?>(
      key: ValueKey(selected),
      initialValue: selected,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Kelas', isDense: true),
      items: [
        const DropdownMenuItem<String?>(
            value: null, child: Text('Semua kelas')),
        for (final c in classes)
          DropdownMenuItem<String?>(value: c, child: Text(c)),
      ],
      onChanged: (v) => ref.read(recapClassProvider.notifier).set(v),
    );
  }
}

class _SearchField extends ConsumerWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextField(
      decoration: const InputDecoration(
        hintText: 'Cari nama siswa',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
      onChanged: (v) => ref.read(recapQueryProvider.notifier).set(v),
    );
  }
}

class _ExportButtons extends StatelessWidget {
  const _ExportButtons({
    required this.exporting,
    required this.onExport,
    required this.expand,
  });
  final ExportFormat? exporting;
  final void Function(ExportFormat) onExport;
  final bool expand;

  Widget _btn(ExportFormat f, IconData icon) {
    final busy = exporting == f;
    return OutlinedButton.icon(
      onPressed: exporting == null ? () => onExport(f) : null,
      icon: busy
          ? const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(icon, size: 18),
      label: Text('Ekspor ${f.label}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final excel = _btn(ExportFormat.excel, Icons.table_chart_outlined);
    final pdf = _btn(ExportFormat.pdf, Icons.picture_as_pdf_outlined);
    if (expand) {
      return Row(children: [
        Expanded(child: excel),
        const SizedBox(width: 8),
        Expanded(child: pdf),
      ]);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: [
      excel,
      const SizedBox(width: 8),
      pdf,
    ]);
  }
}

// ---------- Data ----------

class _RecapStats extends StatelessWidget {
  const _RecapStats({required this.rows});
  final List<RecapRow> rows;

  @override
  Widget build(BuildContext context) {
    final avg =
        rows.fold<double>(0, (s, r) => s + r.attendanceRate) / rows.length;
    final withAbsent = rows.where((r) => r.absent > 0).length;
    return Row(children: [
      Expanded(child: _Stat('${rows.length}', 'Siswa')),
      const SizedBox(width: 12),
      Expanded(child: _Stat('${avg.toStringAsFixed(1)}%', 'Rata-rata hadir')),
      const SizedBox(width: 12),
      Expanded(
        child: _Stat('$withAbsent', 'Siswa ada Alfa',
            color: withAbsent > 0 ? Theme.of(context).colorScheme.error : null),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.color});
  final String value;
  final String label;
  final Color? color;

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
          Text(value,
              style: tt.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700, color: color)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _GroupedRecap extends StatelessWidget {
  const _GroupedRecap({required this.rows, required this.compact});
  final List<RecapRow> rows;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<RecapRow>>{};
    for (final r in rows) {
      groups.putIfAbsent(r.className, () => []).add(r);
    }
    final firstKey = groups.keys.first;
    final single = groups.length == 1;

    return Column(
      children: [
        for (final e in groups.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ClassSection(
              key: PageStorageKey('recap-${e.key}'),
              className: e.key,
              rows: e.value,
              compact: compact,
              initiallyExpanded: !compact || single || e.key == firstKey,
            ),
          ),
      ],
    );
  }
}

class _ClassSection extends StatelessWidget {
  const _ClassSection({
    super.key,
    required this.className,
    required this.rows,
    required this.compact,
    required this.initiallyExpanded,
  });
  final String className;
  final List<RecapRow> rows;
  final bool compact;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final avg =
        rows.fold<double>(0, (s, r) => s + r.attendanceRate) / rows.length;
    final absentTotal = rows.fold<int>(0, (s, r) => s + r.absent);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(className,
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          subtitle: Text.rich(
            TextSpan(
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              children: [
                TextSpan(
                    text: '${rows.length} siswa · '
                        'rata-rata hadir ${avg.toStringAsFixed(1)}%'),
                if (absentTotal > 0)
                  TextSpan(
                    text: ' · Alfa $absentTotal',
                    style: TextStyle(
                        color: cs.error, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          children: [
            const Divider(height: 1),
            compact
                ? _ClassStudentList(rows: rows)
                : _ClassTable(rows: rows),
          ],
        ),
      ),
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.entries, this.showSubject = false});
  final List<AbsenceEntry> entries;
  final bool showSubject;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fmt = DateFormat('d MMM', 'id_ID');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 52,
                  child: Text(fmt.format(e.date),
                      style: tt.bodySmall
                          ?.copyWith(color: cs.onSurfaceVariant)),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(AppColors.attendanceIcon(e.status),
                      size: 14, color: attendanceTone(context, e.status)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: e.status.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: attendanceTone(context, e.status),
                        ),
                      ),
                      TextSpan(text: ' · ${e.note}'),
                      if (showSubject && e.subjectName != null)
                        TextSpan(
                          text: '\n${e.subjectName}',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                    ]),
                    style: tt.bodySmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

void _showDetail(BuildContext context, RecapRow r) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(r.studentName),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: _EntryList(entries: r.entries, showSubject: true),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

class _ClassStudentList extends StatelessWidget {
  const _ClassStudentList({required this.rows});
  final List<RecapRow> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(rows[i].studentName,
                        style: tt.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  Text(
                    '${rows[i].attendanceRate.toStringAsFixed(0)}%',
                    style: tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: rows[i].attendanceRate < 75 ? cs.error : null,
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in AttendanceStatus.values)
                      if (rows[i].countOf(s) > 0)
                        AttendanceStatusChip(s, count: rows[i].countOf(s)),
                  ],
                ),
                if (rows[i].entries.isNotEmpty)
                  _EntryList(entries: rows[i].entries),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ClassTable extends StatelessWidget {
  const _ClassTable({required this.rows});
  final List<RecapRow> rows;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: c.maxWidth),
          child: DataTable(
            headingRowHeight: 44,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 48,
            columnSpacing: 24,
            columns: [
              const DataColumn(label: Text('Siswa')),
              for (final s in AttendanceStatus.values)
                DataColumn(label: Text(s.label), numeric: true),
              const DataColumn(label: Text('% Hadir'), numeric: true),
              const DataColumn(label: Text('Catatan')),
            ],
            rows: [
              for (final r in rows)
                DataRow(cells: [
                  DataCell(Text(r.studentName,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
                  for (final s in AttendanceStatus.values)
                    DataCell(Text(
                      '${r.countOf(s)}',
                      style: TextStyle(
                        color: s == AttendanceStatus.absent && r.absent > 0
                            ? attendanceTone(context, s)
                            : null,
                        fontWeight: s == AttendanceStatus.absent && r.absent > 0
                            ? FontWeight.w700
                            : null,
                      ),
                    )),
                  DataCell(Text(
                    '${r.attendanceRate.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: r.attendanceRate < 75 ? cs.error : null,
                    ),
                  )),
                  DataCell(
                    r.entries.isEmpty
                        ? const Text('—')
                        : TextButton.icon(
                      onPressed: () => _showDetail(context, r),
                      icon: const Icon(Icons.notes, size: 16),
                      label: Text('${r.entries.length} catatan'),
                    ),
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}