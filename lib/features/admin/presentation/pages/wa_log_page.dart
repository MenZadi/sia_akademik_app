import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/features/admin/domain/admin_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/admin_providers.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/state_views.dart';

String _time(DateTime t) => DateFormat('d MMM y, HH:mm', 'id_ID').format(t);

class WaLogPage extends ConsumerWidget {
  const WaLogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final selected = ref.watch(waStatusFilterProvider);
    final logs = ref.watch(waLogsProvider);

    return LayoutBuilder(builder: (context, c) {
      final table = c.maxWidth >= 720;
      final pad = c.maxWidth < 600 ? 16.0 : 24.0;

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('Status pengiriman WhatsApp',
                      style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
                ),
                IconButton(
                  tooltip: 'Muat ulang',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => ref.invalidate(waLogsProvider),
                ),
              ]),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: selected == null,
                      onSelected: (_) =>
                          ref.read(waStatusFilterProvider.notifier).set(null),
                    ),
                    for (final s in WaStatus.values) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(s.label),
                        selected: selected == s,
                        onSelected: (_) =>
                            ref.read(waStatusFilterProvider.notifier).set(s),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              logs.when(
                loading: () => const Column(children: [
                  SkeletonBox(height: 72),
                  SizedBox(height: 8),
                  SkeletonBox(height: 72),
                  SizedBox(height: 8),
                  SkeletonBox(height: 72),
                ]),
                error: (e, _) => ErrorState(
                  message: 'Log gagal dimuat.',
                  onRetry: () => ref.invalidate(waLogsProvider),
                ),
                data: (list) => list.isEmpty
                    ? const EmptyState(
                  icon: Icons.chat_outlined,
                  title: 'Belum ada log',
                  message: 'Tidak ada pesan dengan status ini.',
                )
                    : (table ? _LogTable(logs: list) : _LogCards(logs: list)),
              ),
            ],
          ),
        ),
      );
    });
  }
}

IconData _waIcon(WaStatus s) => switch (s) {
  WaStatus.queued => Icons.schedule,
  WaStatus.sent => Icons.done_all,
  WaStatus.failed => Icons.error_outline,
};

Color _waColor(WaStatus s) => switch (s) {
  WaStatus.queued => const Color(0xFFEF6C00),
  WaStatus.sent => const Color(0xFF2E7D32),
  WaStatus.failed => const Color(0xFFC62828),
};

Color _waTone(BuildContext context, WaStatus s) =>
    Theme.of(context).brightness == Brightness.dark
        ? Color.lerp(_waColor(s), Colors.white, 0.45)!
        : _waColor(s);

class _WaStatusChip extends StatelessWidget {
  const _WaStatusChip(this.status);
  final WaStatus status;

  @override
  Widget build(BuildContext context) {
    final tone = _waTone(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _waColor(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_waIcon(status), size: 14, color: tone),
          const SizedBox(width: 6),
          Text(status.label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: tone, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _LogTable extends StatelessWidget {
  const _LogTable({required this.logs});
  final List<WaLog> logs;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: c.maxWidth),
            child: DataTable(
              dataRowMinHeight: 56,
              dataRowMaxHeight: 72,
              columns: const [
                DataColumn(label: Text('Waktu')),
                DataColumn(label: Text('Siswa')),
                DataColumn(label: Text('Penerima')),
                DataColumn(label: Text('Pesan')),
                DataColumn(label: Text('Status')),
              ],
              rows: [
                for (final l in logs)
                  DataRow(cells: [
                    DataCell(Text(_time(l.sentAt))),
                    DataCell(Text(l.studentName,
                        style: const TextStyle(fontWeight: FontWeight.w600))),
                    DataCell(Text(l.recipient)),
                    DataCell(ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Text(l.message,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                    )),
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _WaStatusChip(l.status),
                        if (l.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(l.errorMessage!,
                                style: TextStyle(fontSize: 12, color: cs.error)),
                          ),
                      ],
                    )),
                  ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogCards extends StatelessWidget {
  const _LogCards({required this.logs});
  final List<WaLog> logs;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      children: [
        for (final l in logs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(l.studentName,
                            style: tt.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      _WaStatusChip(l.status),
                    ]),
                    const SizedBox(height: 2),
                    Text('${l.recipient} · ${_time(l.sentAt)}',
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Text(l.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium),
                    if (l.errorMessage != null) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.error_outline, size: 16, color: cs.error),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(l.errorMessage!,
                              style: tt.bodySmall?.copyWith(color: cs.error)),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}