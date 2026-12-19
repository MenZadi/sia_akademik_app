import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sia_akademik/features/admin/presentation/pages/recap_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/wa_log_page.dart';
import 'package:sia_akademik/features/admin/presentation/shell/admin_shell.dart';
import 'package:sia_akademik/features/attendance/presentation/pages/attendance_page.dart';
import 'package:sia_akademik/features/auth/domain/auth_models.dart';
import 'package:sia_akademik/features/auth/presentation/pages/login_page.dart';
import 'package:sia_akademik/features/auth/presentation/pages/pending_approval_page.dart';
import 'package:sia_akademik/features/auth/presentation/pages/profile_page.dart';
import 'package:sia_akademik/features/auth/presentation/pages/register_page.dart';
import 'package:sia_akademik/features/auth/presentation/providers/auth_providers.dart';
import 'package:sia_akademik/features/home/presentation/pages/home_page.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import 'package:sia_akademik/shared/widgets/app_scaffold_shell.dart';
import 'package:sia_akademik/features/admin/presentation/pages/schedule_manage_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/applicants_page.dart';
import 'package:sia_akademik/features/classes/presentation/pages/classes_page.dart';
import 'package:sia_akademik/features/history/presentation/pages/history_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/admin_attendance_edit_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/change_requests_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/master_data_page.dart';
import 'package:sia_akademik/features/admin/presentation/pages/dashboard_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<AppUser?>(authControllerProvider, (prev, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = ref.read(authControllerProvider);
      final loc = state.matchedLocation;
      final onAuthPage = loc == '/login' || loc == '/register';

      if (user == null) return onAuthPage ? null : '/login';

      if (user.status != AccountStatus.approved) {
        return loc == '/pending-approval' ? null : '/pending-approval';
      }

      final home = user.isAdmin ? '/admin/dashboard' : '/home';
      if (onAuthPage || loc == '/pending-approval') return home;

      final inAdmin = loc.startsWith('/admin');
      if (user.isAdmin && !inAdmin) return home;
      if (!user.isAdmin && inAdmin) return home;
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (c, s) => const LoginPage()),
      GoRoute(path: '/register', builder: (c, s) => const RegisterPage()),
      GoRoute(
        path: '/pending-approval',
        builder: (c, s) => const PendingApprovalPage(),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            AppScaffoldShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (c, s) => const HomePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/classes', builder: (c, s) => const ClassesPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/history', builder: (c, s) => const HistoryPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (c, s) => const ProfilePage()),
          ]),
        ],
      ),
      GoRoute(
        path: '/attendance/:sessionId',
        builder: (context, state) =>
            AttendancePage(sessionId: state.pathParameters['sessionId']!),
      ),

      GoRoute(path: '/admin', redirect: (c, s) => '/admin/dashboard'),
      ShellRoute(
        builder: (context, state, child) =>
            AdminShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (c, s) => const DashboardPage(),
          ),
          GoRoute(path: '/admin/recap', builder: (c, s) => const RecapPage()),
          GoRoute(path: '/admin/wa-logs', builder: (c, s) => const WaLogPage()),
          GoRoute(path: '/admin/schedule', builder: (c, s) => const ScheduleManagePage()),
          GoRoute(
            path: '/admin/applicants',
            builder: (c, s) => const ApplicantsPage(),
          ),
          GoRoute(
            path: '/admin/change-requests',
            builder: (c, s) => const ChangeRequestsPage(),
          ),
          GoRoute(
            path: '/admin/master',
            builder: (c, s) => const MasterDataPage(),
          ),
        ],
      ),
      GoRoute(
        path: '/admin/change-requests/:requestId/edit',
        builder: (c, s) => AdminAttendanceEditPage(
            requestId: s.pathParameters['requestId']!),
      ),
    ],
  );
});