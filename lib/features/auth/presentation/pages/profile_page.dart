import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/core/responsive/breakpoints.dart';
import 'package:sia_akademik/core/responsive/responsive_builder.dart';
import 'package:sia_akademik/core/utils/text_utils.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';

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

          final header = _ProfileHeader(user: user);
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoCard(user: user),
              if (user.nip != null)
                _InfoRow(
                  icon: Icons.numbers,
                  label: 'NIP',
                  value: user.nip!,
                  copyable: true,
                ),
              const SizedBox(height: 16),
              const _AppCard(),
              const SizedBox(height: 16),
              _LogoutButton(onPressed: () => _logout(context, ref)),
            ],
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 16, pad, 24),
            child: MaxWidthBox(
              maxWidth: wide ? 1000 : 560,
              child: wide
                  ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: header),
                  const SizedBox(width: 24),
                  Expanded(flex: 5, child: details),
                ],
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  const SizedBox(height: 16),
                  details,
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final fg = cs.onPrimary;

    Widget badge(IconData icon, String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(text,
              style: tt.labelMedium
                  ?.copyWith(color: fg, fontWeight: FontWeight.w600)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.25), cs.primary),
          ],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: fg.withValues(alpha: 0.5), width: 2),
            ),
            child: CircleAvatar(
              radius: 40,
              backgroundColor: cs.primaryContainer,
              child: Text(
                initialsOf(user.name),
                style: tt.headlineSmall?.copyWith(
                  color: cs.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            displayNameOf(user.name),
            textAlign: TextAlign.center,
            style: tt.titleLarge?.copyWith(
                color: fg, fontWeight: FontWeight.w700),
          ),
          if (user.nip != null) ...[
            Text(
              'NIP ${user.nip}',
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(
                  color: fg.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
          ],
          const SizedBox(height: 4),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: fg.withValues(alpha: 0.85)),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              badge(Icons.school_outlined, user.role.label),
              badge(Icons.verified_outlined, 'Akun aktif'),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Informasi akun',
      children: [
        _InfoRow(
          icon: Icons.badge_outlined,
          label: 'Nama lengkap',
          value: user.name,
        ),
        _InfoRow(
          icon: Icons.mail_outline,
          label: 'Email',
          value: user.email,
          copyable: true,
        ),
        _InfoRow(
          icon: Icons.phone_outlined,
          label: 'Nomor WhatsApp',
          value: user.phone.isEmpty ? '-' : user.phone,
          copyable: user.phone.isNotEmpty,
        ),
      ],
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard();

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'Aplikasi',
      children: const [
        _InfoRow(
          icon: Icons.info_outline,
          label: 'Versi aplikasi',
          value: '1.0.0 (mode mock)',
        ),
        _InfoRow(
          icon: Icons.support_agent_outlined,
          label: 'Bantuan',
          value: 'Hubungi tata usaha sekolah',
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: tt.labelLarge?.copyWith(
                    color: cs.onSurfaceVariant, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: cs.outlineVariant),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: cs.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(value,
                    style: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              tooltip: 'Salin',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: value));
                messenger.showSnackBar(
                  SnackBar(content: Text('$label disalin.')),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: cs.error,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.logout, size: 20),
      label: const Text('Keluar dari akun'),
    );
  }
}