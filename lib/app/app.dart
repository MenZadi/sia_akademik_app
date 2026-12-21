import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/router/app_router.dart';
import 'package:sia_akademik/core/theme/app_theme.dart';
import 'package:sia_akademik/core/theme/theme_controller.dart';

/// Mouse dan trackpad juga bisa menggeser daftar (misalnya baris chip).
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
  };
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'SIA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      scrollBehavior: const _AppScrollBehavior(),
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        // Layar lebar (desktop/web): teks sedikit lebih kecil.
        final wide = MediaQuery.sizeOf(context).width >= 1024;
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(wide ? 0.9 : 1.0)),
          child: child!,
        );
      },
    );
  }
}