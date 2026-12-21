import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/classes/presentation/providers/class_providers.dart';
import 'package:sia_akademik/features/history/presentation/providers/history_providers.dart';
import 'package:sia_akademik/shared/widgets/page_header.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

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
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= Breakpoints.expanded;
          final pad = c.maxWidth < Breakpoints.medium ? 16.0 : 24.0;

          final identity = _IdentityCard(user: user);
          final account = _AccountCard(
            user: user,
            onLogout: () => _logout(context, ref),
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
            child: MaxWidthBox(
              maxWidth: wide ? 1100 : 640,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PageHeader(
                    title: 'Profil',
                    subtitle: 'Informasi akun dan ringkasan mengajar Anda.',
                  ),
                  const SizedBox(height: 20),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: identity),
                        const SizedBox(width: 20),
                        Expanded(flex: 6, child: account),
                      ],
                    )
                  else ...[
                    identity,
                    const SizedBox(height: 16),
                    account,
                  ],
                  const SizedBox(height: 20),
                  Center(
                    child: Text('SIA · versi 1.0.0 (mode mock)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Avatar, nama, NIP, badge, dan tiga angka ringkas.
class _IdentityCard extends ConsumerWidget {
  const _IdentityCard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final classes = ref.watch(teachingClassesProvider).value;
    final history = ref.watch(historyProvider).value;
    final now = DateTime.now();

    final meetings = classes?.fold<int>(0, (s, k) => s + k.meetings.length);
    final thisMonth = history
        ?.where((e) =>
    e.attendance.date.year == now.year &&
        e.attendance.date.month == now.month)
        .length;

    Widget stat(String label, int? n) => Expanded(
      child: Column(children: [
        Text(n == null ? '-' : '$n',
            style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label,
            textAlign: TextAlign.center,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
      ]),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: cs.primaryContainer,
            child: Text(initialsOf(user.name),
                style: tt.headlineSmall?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 14),
          Text(displayNameOf(user.name),
              textAlign: TextAlign.center,
              style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          if (user.nip != null) ...[
            const SizedBox(height: 2),
            Text('NIP ${user.nip}',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          ],
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
              children: [
                _Pill(Icons.school_outlined, user.role.label, cs.primary),
                const _Pill(Icons.verified_outlined, 'Akun aktif',
                    Color(0xFF2E7D32)),
              ]),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(children: [
            stat('Kelas', classes?.length),
            stat('Jadwal / minggu', meetings),
            stat('Absensi bulan ini', thisMonth),
          ]),
        ]),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.icon, this.text, this.color);
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 6),
      Text(text,
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: color, fontWeight: FontWeight.w600)),
    ]),
  );
}

/// Data akun sebagai daftar sederhana, diakhiri baris Keluar.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user, required this.onLogout});
  final AppUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Informasi akun',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
        _Row('Nama lengkap', user.name),
        if (user.nip != null) _Row('NIP', user.nip!, copyable: true),
        _Row('Email', user.email, copyable: true),
        _Row('WhatsApp', user.phone.isEmpty ? '-' : user.phone,
            copyable: user.phone.isNotEmpty),
        _Row('Bantuan', 'Hubungi tata usaha sekolah'),
        const Divider(height: 1),
        InkWell(
          onTap: onLogout,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(children: [
              Icon(Icons.logout, size: 20, color: cs.error),
              const SizedBox(width: 12),
              Text('Keluar dari akun',
                  style: tt.bodyLarge?.copyWith(
                      color: cs.error, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.copyable = false});
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(children: [
      Divider(height: 1, color: cs.outlineVariant),
      InkWell(
        onTap: copyable
            ? () async {
          final m = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: value));
          m
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('$label disalin.')));
        }
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(children: [
            SizedBox(
              width: 120,
              child: Text(label,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            ),
            Expanded(
              child: Text(value,
                  style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (copyable)
              Icon(Icons.copy_rounded, size: 16, color: cs.outline),
          ]),
        ),
      ),
    ]);
  }
}