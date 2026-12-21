import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/auth/presentation/widgets/auth_scaffold.dart'
    show BrandMark;

class _Dest {
  const _Dest(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _dests = [
  _Dest('Beranda', Icons.home_outlined, Icons.home),
  _Dest('Kelas', Icons.class_outlined, Icons.class_),
  _Dest('Riwayat', Icons.history, Icons.history),
  _Dest('Profil', Icons.person_outline, Icons.person),
];

class AppScaffoldShell extends ConsumerWidget {
  const AppScaffoldShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  void _select(int i) => navigationShell.goBranch(
    i,
    initialLocation: i == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(builder: (context, c) {
      final size = Breakpoints.fromWidth(c.maxWidth);

      if (size == ScreenSize.compact) {
        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _select,
            destinations: [
              for (final d in _dests)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
            ],
          ),
        );
      }

      if (size == ScreenSize.medium) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(
              labelType: NavigationRailLabelType.all,
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _select,
              destinations: [
                for (final d in _dests)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ]),
        );
      }

      return Scaffold(
        body: Row(children: [
          SizedBox(
            width: 240,
            child: _Sidebar(
              selected: navigationShell.currentIndex,
              user: ref.watch(authControllerProvider),
              onSelect: _select,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ]),
      );
    });
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selected,
    required this.user,
    required this.onSelect,
  });
  final int selected;
  final AppUser? user;
  final void Function(int) onSelect;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Align(alignment: Alignment.centerLeft, child: BrandMark()),
        ),
        for (var i = 0; i < _dests.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: ListTile(
              selected: i == selected,
              selectedTileColor: cs.secondaryContainer,
              selectedColor: cs.onSecondaryContainer,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              leading: Icon(
                  i == selected ? _dests[i].selectedIcon : _dests[i].icon),
              title: Text(_dests[i].label),
              onTap: () => onSelect(i),
            ),
          ),
        const Spacer(),
        const Divider(height: 1),
        ListTile(
          onTap: () => onSelect(3),
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            child: Text(initialsOf(user?.name ?? ''),
                style: TextStyle(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700)),
          ),
          title: Text(displayNameOf(user?.name ?? ''),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: const Text('Guru'),
          trailing: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}