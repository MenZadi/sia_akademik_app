import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sia_akademik/app/config/app_config.dart';
import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:sia_akademik/shared/models/enums.dart';

class PendingApprovalPage extends ConsumerStatefulWidget {
  const PendingApprovalPage({super.key});

  @override
  ConsumerState<PendingApprovalPage> createState() =>
      _PendingApprovalPageState();
}

class _PendingApprovalPageState extends ConsumerState<PendingApprovalPage> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final status = await ref.read(authControllerProvider.notifier).refresh();
      if (status == AccountStatus.pending) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Akun Anda belum disetujui. Silakan cek kembali nanti.'),
        ));
      }
      // approved -> router otomatis memindahkan ke Beranda.
    } catch (_) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Gagal memeriksa status. Periksa koneksi Anda.'),
      ));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    if (user == null) return const SizedBox.shrink(); // saat redirect

    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.tertiaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.hourglass_top_rounded,
                  size: 36, color: cs.onTertiaryContainer),
            ),
          ),
          const SizedBox(height: 20),
          Text('Menunggu persetujuan admin',
              textAlign: TextAlign.center,
              style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            'Pendaftaran akun ${user.email} sudah kami terima. '
                'Anda bisa masuk ke aplikasi setelah admin menyetujuinya.',
            textAlign: TextAlign.center,
            style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              children: [
                _StepRow('Pendaftaran terkirim', _StepState.done),
                _StepRow('Verifikasi oleh admin', _StepState.current),
                _StepRow('Akun aktif', _StepState.todo),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style:
            FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: _checking ? null : _check,
            icon: _checking
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh),
            label: const Text('Periksa status'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _checking
                ? null
                : () => ref.read(authControllerProvider.notifier).logout(),
            child: const Text('Keluar'),
          ),
          if (AppConfig.useMock) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _checking
                  ? null
                  : () {
                MockAuthRepository.approve(user.id);
                _check();
              },
              icon: const Icon(Icons.science_outlined),
              label: const Text('Simulasikan disetujui (mock)'),
            ),
          ],
        ],
      ),
    );
  }
}

enum _StepState { done, current, todo }

class _StepRow extends StatelessWidget {
  const _StepRow(this.label, this.state);
  final String label;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (icon, color) = switch (state) {
      _StepState.done => (Icons.check_circle, cs.primary),
      _StepState.current => (Icons.timelapse, cs.primary),
      _StepState.todo => (Icons.radio_button_unchecked, cs.outline),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight:
              state == _StepState.current ? FontWeight.w700 : null,
              color: state == _StepState.todo ? cs.onSurfaceVariant : null,
            ),
          ),
        ],
      ),
    );
  }
}