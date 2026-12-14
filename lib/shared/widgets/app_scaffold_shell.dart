import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';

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

class AppScaffoldShell extends StatelessWidget {
  const AppScaffoldShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  void _select(int i) => navigationShell.goBranch(
    i,
    initialLocation: i == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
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

      final extended = size == ScreenSize.expanded;
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: extended,
              labelType:
              extended ? null : NavigationRailLabelType.all,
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
          ],
        ),
      );
    });
  }
}