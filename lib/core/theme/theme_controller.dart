import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;
  void set(ThemeMode m) => state = m;
}

final themeModeProvider =
NotifierProvider<ThemeController, ThemeMode>(ThemeController.new);

/// Tombol ganti tema: Sistem -> Terang -> Gelap.
class ThemeToggleTile extends ConsumerWidget {
  const ThemeToggleTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final (icon, label, next) = switch (mode) {
      ThemeMode.system => (Icons.brightness_auto, 'Tema: Sistem', ThemeMode.light),
      ThemeMode.light => (Icons.light_mode_outlined, 'Tema: Terang', ThemeMode.dark),
      ThemeMode.dark => (Icons.dark_mode_outlined, 'Tema: Gelap', ThemeMode.system),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        leading: Icon(icon),
        title: Text(label),
        onTap: () => ref.read(themeModeProvider.notifier).set(next),
      ),
    );
  }
}