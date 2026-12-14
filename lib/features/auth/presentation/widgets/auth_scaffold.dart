import 'package:flutter/material.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';

/// Compact: form penuh. Medium: kartu terpusat maks 440.
/// Expanded: panel branding kiri + form kanan.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child});
  final Widget child;

  Widget _scrollForm(
      Widget content, {
        required bool showBrand,
        required double pad,
      }) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showBrand) ...[
                  const BrandMark(),
                  const SizedBox(height: 32),
                ],
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(builder: (context, c) {
        switch (Breakpoints.fromWidth(c.maxWidth)) {
          case ScreenSize.expanded:
            return Row(
              children: [
                const Expanded(flex: 5, child: _BrandPanel()),
                Expanded(
                  flex: 4,
                  child: _scrollForm(child, showBrand: false, pad: 48),
                ),
              ],
            );
          case ScreenSize.medium:
            return _scrollForm(
              Card(
                child: Padding(padding: const EdgeInsets.all(32), child: child),
              ),
              showBrand: true,
              pad: 24,
            );
          case ScreenSize.compact:
            return _scrollForm(child, showBrand: true, pad: 20);
        }
      }),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.school_outlined, color: cs.onPrimary),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SIA',
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Text('Sistem Informasi Akademik',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    Widget point(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cs.onPrimary.withValues(alpha: 0.9), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: tt.bodyLarge
                    ?.copyWith(color: cs.onPrimary.withValues(alpha: 0.9))),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.28), cs.primary),
          ],
        ),
      ),
      padding: const EdgeInsets.all(56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.school_outlined, size: 48, color: cs.onPrimary),
              const SizedBox(height: 24),
              Text('Sistem Informasi\nAkademik',
                  style: tt.displaySmall?.copyWith(
                      color: cs.onPrimary, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('Kelola absensi dan rekap kehadiran siswa dengan lebih cepat.',
                  style: tt.titleMedium?.copyWith(
                      color: cs.onPrimary.withValues(alpha: 0.85))),
              const SizedBox(height: 40),
              point(Icons.touch_app_outlined,
                  'Absensi selesai dalam beberapa ketukan'),
              point(Icons.chat_outlined,
                  'Notifikasi WhatsApp otomatis ke orang tua'),
              point(Icons.table_chart_outlined,
                  'Rekap bulanan siap diekspor ke Excel dan PDF'),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  const AuthHeading({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(subtitle,
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}

class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: cs.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: cs.onErrorContainer)),
            ),
          ],
        ),
      ),
    );
  }
}