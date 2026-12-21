import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/domain/master_models.dart';
import 'package:sia_akademik/features/admin/presentation/providers/master_providers.dart';
import 'package:sia_akademik/features/auth/presentation/widgets/auth_scaffold.dart'
    show AuthErrorBanner;
import 'package:sia_akademik/shared/widgets/state_views.dart';
import 'package:sia_akademik/shared/widgets/adaptive_grid.dart';
import 'package:sia_akademik/shared/widgets/interactive.dart';

const _tabs = ['Siswa', 'Kelas', 'Mata Pelajaran'];

Future<bool> _confirmDelete(BuildContext context, String what) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus data?'),
      content: Text('$what akan dihapus.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Menjalankan aksi hapus dan menampilkan pesan dari [MasterException].
Future<void> _runDelete(
    BuildContext context,
    WidgetRef ref,
    String what,
    Future<void> Function() action,
    ) async {
  if (!await _confirmDelete(context, what) || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    refreshMaster(ref);
    messenger.showSnackBar(const SnackBar(content: Text('Data dihapus.')));
  } on MasterException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menghapus. Coba lagi.')));
  }
}

/// Bottom sheet di HP, dialog di layar lebar.
Future<bool?> _showForm(BuildContext context, Widget form) {
  if (context.isCompact) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => form,
    );
  }
  return showDialog<bool>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: form,
      ),
    ),
  );
}

class MasterDataPage extends ConsumerStatefulWidget {
  const MasterDataPage({super.key});

  @override
  ConsumerState<MasterDataPage> createState() => _MasterDataPageState();
}

class _MasterDataPageState extends ConsumerState<MasterDataPage> {
  String _query = '';

  Future<void> _add() async {
    final tab = ref.read(masterTabProvider);
    final saved = switch (tab) {
      0 => await _openStudentForm(),
      1 => await _openNameForm(isClass: true),
      _ => await _openNameForm(isClass: false),
    };
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Data tersimpan.')));
    }
  }

  Future<bool?> _openStudentForm({MasterStudent? initial}) async {
    final classes = await ref.read(masterClassesProvider.future);
    if (!mounted) return null;
    final saved = await _showForm(
      context,
      _StudentForm(
        classes: classes,
        initial: initial,
        defaultClassId: ref.read(masterClassFilterProvider),
      ),
    );
    if (saved == true) refreshMaster(ref);
    return saved;
  }

  Future<bool?> _openNameForm({
    required bool isClass,
    String? id,
    String? name,
  }) async {
    final saved = await _showForm(
      context,
      _NameForm(isClass: isClass, id: id, initialName: name),
    );
    if (saved == true) refreshMaster(ref);
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final tab = ref.watch(masterTabProvider);

    return LayoutBuilder(builder: (context, c) {
      final compact = c.maxWidth < Breakpoints.medium;
      final pad = compact ? 16.0 : 24.0;

      final addButton = FilledButton.icon(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text('Tambah ${_tabs[tab].toLowerCase()}'),
      );
      final intro = Text(
        'Kelola siswa, kelas, dan mata pelajaran. Perubahan langsung dipakai '
            'di Jadwal Mengajar dan Absensi.',
        style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
      );

      return SingleChildScrollView(
        padding: EdgeInsets.all(pad),
        child: MaxWidthBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              compact
                  ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [intro, const SizedBox(height: 12), addButton],
              )
                  : Row(children: [
                Expanded(child: intro),
                const SizedBox(width: 16),
                addButton,
              ]),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < _tabs.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(_tabs[i]),
                      selected: tab == i,
                      onSelected: (_) =>
                          ref.read(masterTabProvider.notifier).set(i),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 16),
              switch (tab) {
                0 => _StudentsTab(
                  query: _query,
                  onQuery: (v) => setState(() => _query = v),
                  onEdit: (s) => _openStudentForm(initial: s),
                ),
                1 => _ClassesTab(
                  onEdit: (cl) => _openNameForm(
                      isClass: true, id: cl.id, name: cl.name),
                ),
                _ => _SubjectsTab(
                  onEdit: (s) => _openNameForm(
                      isClass: false, id: s.id, name: s.name),
                ),
              },
            ],
          ),
        ),
      );
    });
  }
}

// ---------------- Tab Siswa ----------------

class _StudentsTab extends ConsumerWidget {
  const _StudentsTab({
    required this.query,
    required this.onQuery,
    required this.onEdit,
  });
  final String query;
  final ValueChanged<String> onQuery;
  final void Function(MasterStudent) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final classFilter = ref.watch(masterClassFilterProvider);
    final classes = ref.watch(masterClassesProvider).value ?? const [];
    final students = ref.watch(masterStudentsProvider);
    final className = {for (final c in classes) c.id: c.name};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 220,
              child: DropdownButtonFormField<String?>(
                key: ValueKey('mcls-$classFilter'),
                initialValue: classFilter,
                isExpanded: true,
                decoration:
                const InputDecoration(labelText: 'Kelas', isDense: true),
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('Semua kelas')),
                  for (final c in classes)
                    DropdownMenuItem<String?>(
                        value: c.id, child: Text(c.name)),
                ],
                onChanged: (v) =>
                    ref.read(masterClassFilterProvider.notifier).set(v),
              ),
            ),
            SizedBox(
              width: 280,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau NIS',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: onQuery,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        students.when(
          loading: () => const Column(children: [
            SkeletonBox(height: 92),
            SizedBox(height: 8),
            SkeletonBox(height: 92),
          ]),
          error: (e, _) => ErrorState(
            message: 'Data siswa gagal dimuat.',
            onRetry: () => ref.invalidate(masterStudentsProvider),
          ),
          data: (all) {
            final q = query.trim().toLowerCase();
            final list = all
                .where((s) =>
            (classFilter == null || s.classId == classFilter) &&
                (q.isEmpty ||
                    s.name.toLowerCase().contains(q) ||
                    s.nis.contains(q)))
                .toList()
              ..sort((a, b) => a.name.compareTo(b.name));

            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.person_search_outlined,
                title: 'Siswa tidak ditemukan',
                message: 'Ubah filter atau tambahkan siswa baru.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${list.length} siswa',
                    style:
                    tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                AdaptiveGrid(
                  spacing: 8,
                  minColumnWidth: 440,
                  children: [
                    for (final s in list)
                      _StudentCard(
                        student: s,
                        className: className[s.classId] ?? '-',
                        onEdit: () => onEdit(s),
                        onDelete: () => _runDelete(
                          context,
                          ref,
                          s.name,
                              () => ref
                              .read(masterRepositoryProvider)
                              .deleteStudent(s.id),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({
    required this.student,
    required this.className,
    required this.onEdit,
    required this.onDelete,
  });
  final MasterStudent student;
  final String className;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final s = student;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: cs.primaryContainer,
            child: Text(initialsOf(s.name),
                style: TextStyle(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name,
                    style: tt.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text('NIS ${s.nis} · $className',
                    style:
                    tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.chat_outlined,
                      size: 14, color: cs.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('${s.parentName} · ${s.parentPhone}',
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant)),
                  ),
                ]),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ubah',
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Hapus',
            icon: Icon(Icons.delete_outline, color: cs.error),
            onPressed: onDelete,
          ),
        ]),
      ),
    );
  }
}

// ---------------- Tab Kelas & Mata Pelajaran ----------------

class _ClassesTab extends ConsumerWidget {
  const _ClassesTab({required this.onEdit});
  final void Function(MasterClass) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final classes = ref.watch(masterClassesProvider);
    final students = ref.watch(masterStudentsProvider).value ?? const [];

    return classes.when(
      loading: () => const SkeletonBox(height: 160),
      error: (e, _) => ErrorState(
        message: 'Data kelas gagal dimuat.',
        onRetry: () => ref.invalidate(masterClassesProvider),
      ),
      data: (list) => list.isEmpty
          ? const EmptyState(icon: Icons.class_outlined, title: 'Belum ada kelas')
          : Column(children: [
        for (final c in list)
          _NameRow(
            icon: Icons.groups_outlined,
            title: c.name,
            subtitle:
            '${students.where((s) => s.classId == c.id).length} siswa',
            onEdit: () => onEdit(c),
            onDelete: () => _runDelete(
              context,
              ref,
              'Kelas ${c.name}',
                  () => ref.read(masterRepositoryProvider).deleteClass(c.id),
            ),
          ),
      ]),
    );
  }
}

class _SubjectsTab extends ConsumerWidget {
  const _SubjectsTab({required this.onEdit});
  final void Function(MasterSubject) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(masterSubjectsProvider);

    return subjects.when(
      loading: () => const SkeletonBox(height: 160),
      error: (e, _) => ErrorState(
        message: 'Data mata pelajaran gagal dimuat.',
        onRetry: () => ref.invalidate(masterSubjectsProvider),
      ),
      data: (list) => list.isEmpty
          ? const EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Belum ada mata pelajaran')
          : Column(children: [
        for (final s in list)
          _NameRow(
            icon: Icons.menu_book_outlined,
            title: s.name,
            onEdit: () => onEdit(s),
            onDelete: () => _runDelete(
              context,
              ref,
              s.name,
                  () =>
                  ref.read(masterRepositoryProvider).deleteSubject(s.id),
            ),
          ),
      ]),
    );
  }
}

class _NameRow extends StatelessWidget {
  const _NameRow({
    required this.icon,
    required this.title,
    required this.onEdit,
    required this.onDelete,
    this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: cs.onPrimaryContainer),
          ),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: subtitle == null ? null : Text(subtitle!),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'Ubah',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: Icon(Icons.delete_outline, color: cs.error),
              onPressed: onDelete,
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------- Form ----------------

class _NameForm extends ConsumerStatefulWidget {
  const _NameForm({required this.isClass, this.id, this.initialName});
  final bool isClass;
  final String? id;
  final String? initialName;

  @override
  ConsumerState<_NameForm> createState() => _NameFormState();
}

class _NameFormState extends ConsumerState<_NameForm> {
  late final TextEditingController _name =
  TextEditingController(text: widget.initialName ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Nama minimal 2 karakter.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(masterRepositoryProvider);
      final id = widget.id ?? '';
      if (widget.isClass) {
        await repo.saveClass(MasterClass(id: id, name: name));
      } else {
        await repo.saveSubject(MasterSubject(id: id, name: name));
      }
      if (mounted) Navigator.of(context).pop(true);
    } on MasterException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _error = 'Gagal menyimpan. Coba lagi.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.isClass ? 'kelas' : 'mata pelajaran';
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              widget.id == null ? 'Tambah $label' : 'Ubah $label',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (_error != null) ...[
            AuthErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _name,
            autofocus: true,
            enabled: !_saving,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Nama $label',
              hintText: widget.isClass ? 'Contoh: XI IPA 1' : 'Contoh: Kimia',
            ),
          ),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: const Text('Batal'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _StudentForm extends ConsumerStatefulWidget {
  const _StudentForm({
    required this.classes,
    this.initial,
    this.defaultClassId,
  });
  final List<MasterClass> classes;
  final MasterStudent? initial;
  final String? defaultClassId;

  @override
  ConsumerState<_StudentForm> createState() => _StudentFormState();
}

class _StudentFormState extends ConsumerState<_StudentForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _nis = TextEditingController(text: widget.initial?.nis ?? '');
  late final _parent =
  TextEditingController(text: widget.initial?.parentName ?? '');
  late final _phone =
  TextEditingController(text: widget.initial?.parentPhone ?? '');
  late String? _classId = widget.initial?.classId ??
      widget.defaultClassId ??
      (widget.classes.isEmpty ? null : widget.classes.first.id);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _nis.dispose();
    _parent.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(masterRepositoryProvider).saveStudent(MasterStudent(
        id: widget.initial?.id ?? '',
        nis: _nis.text.trim(),
        name: _name.text.trim(),
        classId: _classId!,
        parentName: _parent.text.trim(),
        parentPhone: _phone.text.replaceAll(RegExp(r'[\s-]'), ''),
      ));
      if (mounted) Navigator.of(context).pop(true);
    } on MasterException catch (e) {
      if (mounted) setState(() {
        _error = e.message;
        _saving = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _error = 'Gagal menyimpan. Coba lagi.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.initial == null ? 'Tambah siswa' : 'Ubah siswa',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              if (_error != null) ...[
                AuthErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _name,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Nama siswa'),
                validator: (v) => (v ?? '').trim().length < 3
                    ? 'Nama minimal 3 karakter'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nis,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'NIS'),
                validator: (v) =>
                (v ?? '').trim().isEmpty ? 'NIS wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _classId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kelas'),
                items: [
                  for (final c in widget.classes)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged:
                _saving ? null : (v) => setState(() => _classId = v),
                validator: (v) => v == null ? 'Pilih kelas' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _parent,
                enabled: !_saving,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration:
                const InputDecoration(labelText: 'Nama orang tua/wali'),
                validator: (v) => (v ?? '').trim().length < 3
                    ? 'Nama orang tua minimal 3 karakter'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                enabled: !_saving,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'WhatsApp orang tua/wali',
                  hintText: '08xxxxxxxxxx',
                  helperText: 'Dipakai untuk notifikasi absensi',
                ),
                validator: (v) {
                  final t = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
                  if (t.isEmpty) return 'Nomor WhatsApp wajib diisi';
                  if (!RegExp(r'^(\+?62|0)8\d{8,12}$').hasMatch(t)) {
                    return 'Gunakan format 08xx atau 628xx';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(
                  onPressed:
                  _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Simpan'),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}