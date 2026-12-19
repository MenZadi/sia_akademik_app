import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/admin/presentation/providers/applicant_providers.dart';
import 'package:sia_akademik/features/admin/presentation/providers/change_request_providers.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/auth/presentation/widgets/auth_scaffold.dart'
    show BrandMark;

class _NavItem {
  const _NavItem(this.label, this.icon, this.selectedIcon, this.path);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String path;
}

const _items = [
  _NavItem('Dashboard', Icons.dashboard_outlined, Icons.dashboard,
      '/admin/dashboard'),
  _NavItem('Rekap Absensi', Icons.table_chart_outlined, Icons.table_chart,
      '/admin/recap'),
  _NavItem('Jadwal Mengajar', Icons.event_note_outlined, Icons.event_note,
      '/admin/schedule'),
  _NavItem('Persetujuan Akun', Icons.how_to_reg_outlined, Icons.how_to_reg,
      '/admin/applicants'),
  _NavItem('Permintaan Perubahan', Icons.edit_note_outlined, Icons.edit_note,
      '/admin/change-requests'),
  _NavItem('Log WhatsApp', Icons.chat_outlined, Icons.chat, '/admin/wa-logs'),
  _NavItem('Data Master', Icons.dataset_outlined, Icons.dataset,
      '/admin/master'),
];

const _applicantsIndex = 3;
const _changesIndex = 4;

/// Ikon menu; menu tertentu diberi badge jumlah yang menunggu.
Widget _navIcon(int i, bool selected, Map<int, int> badges) {
  final icon = Icon(selected ? _items[i].selectedIcon : _items[i].icon);
  final count = badges[i] ?? 0;
  if (count == 0) return icon;
  return Badge(label: Text('$count'), child: icon);
}

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  int get _index {
    final i = _items.indexWhere((e) => location.startsWith(e.path));
    return i < 0 ? 0 : i;
  }

  void _go(BuildContext context, int i) => context.go(_items[i].path);

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk kembali untuk memakai aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(authControllerProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    final badges = <int, int>{
      _applicantsIndex: ref.watch(pendingCountProvider),
      _changesIndex: ref.watch(pendingChangeCountProvider),
    };
    final title = _items[_index].label;

    return LayoutBuilder(builder: (context, c) {
      final size = Breakpoints.fromWidth(c.maxWidth);

      if (size == ScreenSize.compact) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          drawer: Drawer(
            child: SafeArea(
              child: _Sidebar(
                selected: _index,
                user: user,
                badges: badges,
                onSelect: (i) {
                  Navigator.of(context).pop(); // tutup drawer
                  _go(context, i);
                },
                onLogout: () => _logout(context, ref),
              ),
            ),
          ),
          body: child,
        );
      }

      if (size == ScreenSize.medium) {
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                labelType: NavigationRailLabelType.all,
                selectedIndex: _index,
                onDestinationSelected: (i) => _go(context, i),
                destinations: [
                  for (var i = 0; i < _items.length; i++)
                    NavigationRailDestination(
                      icon: _navIcon(i, false, badges),
                      selectedIcon: _navIcon(i, true, badges),
                      label: Text(_items[i].label),
                    ),
                ],
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: IconButton(
                        tooltip: 'Keluar',
                        icon: const Icon(Icons.logout),
                        onPressed: () => _logout(context, ref),
                      ),
                    ),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: Column(children: [
                  _TopBar(title: title),
                  const Divider(height: 1),
                  Expanded(child: child),
                ]),
              ),
            ],
          ),
        );
      }

      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 260,
              child: _Sidebar(
                selected: _index,
                user: user,
                badges: badges,
                onSelect: (i) => _go(context, i),
                onLogout: () => _logout(context, ref),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(children: [
                _TopBar(title: title),
                const Divider(height: 1),
                Expanded(child: child),
              ]),
            ),
          ],
        ),
      );
    });
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Text(title,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700)),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selected,
    required this.user,
    required this.badges,
    required this.onSelect,
    required this.onLogout,
  });
  final int selected;
  final AppUser? user;
  final Map<int, int> badges;
  final void Function(int) onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Align(alignment: Alignment.centerLeft, child: BrandMark()),
        ),
        for (var i = 0; i < _items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: ListTile(
              selected: i == selected,
              selectedTileColor: cs.secondaryContainer,
              selectedColor: cs.onSecondaryContainer,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              leading: _navIcon(i, i == selected, badges),
              title: Text(_items[i].label),
              onTap: () => onSelect(i),
            ),
          ),
        const Spacer(),
        const Divider(height: 1),
        ListTile(
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            child: Text(initialsOf(user?.name ?? ''),
                style: TextStyle(
                    color: cs.onPrimaryContainer, fontWeight: FontWeight.w700)),
          ),
          title: Text(displayNameOf(user?.name ?? ''),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: const Text('Admin'),
          trailing: IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ),
      ],
    );
  }
}