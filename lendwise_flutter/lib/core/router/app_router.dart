import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/enums/user_role.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/dashboard/screens/admin_dashboard.dart';
import '../../features/dashboard/screens/officer_dashboard.dart';
import '../../features/dashboard/screens/leader_dashboard.dart';
import '../../features/dashboard/screens/member_dashboard.dart';
import '../../features/groups/screens/groups_list_screen.dart';
import '../../features/groups/screens/group_detail_screen.dart';
import '../../features/groups/screens/create_group_screen.dart';
import '../../features/members/screens/members_list_screen.dart';
import '../../features/members/screens/member_detail_screen.dart';
import '../../features/members/screens/register_member_screen.dart';
import '../../features/meetings/screens/meetings_list_screen.dart';
import '../../features/meetings/screens/meeting_detail_screen.dart';
import '../../features/meetings/screens/open_meeting_screen.dart';
import '../../features/loans/screens/admin_loans_screen.dart';
import '../../features/loans/screens/loans_list_screen.dart';
import '../../features/loans/screens/loan_detail_screen.dart';
import '../../features/loans/screens/apply_loan_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/change_password_screen.dart';
import '../../features/arrears/screens/arrears_list_screen.dart';
import '../../features/arrears/screens/arrear_detail_screen.dart';
import '../../shared/layouts/main_scaffold.dart';


class AuthRouterNotifier extends ChangeNotifier {
  AuthRouterNotifier(Ref ref) {
    ref.listen<AuthState>(
      authProvider,
          (previous, next) {
        debugPrint(
          'ROUTER AUTH CHANGE: '
              'loggedIn=${next.isLoggedIn}, '
              'initialized=${next.isInitialized}',
        );

        notifyListeners();
      },
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final authRouterNotifier = AuthRouterNotifier(ref);

  ref.onDispose(authRouterNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authRouterNotifier,

    redirect: (context, state) {
      // Get the CURRENT auth state, not the state captured
      // when the router was first created.
      final authState = ref.read(authProvider);

      final isInitialized = authState.isInitialized;
      final isLoggedIn = authState.isLoggedIn;

      final onSplash = state.matchedLocation == '/splash';
      final onLogin = state.matchedLocation == '/login';

      // Still checking whether we know the authentication status
      if (!isInitialized) {
        return onSplash ? null : '/splash';
      }

      // User has logged out
      if (!isLoggedIn) {
        return onLogin ? null : '/login';
      }

      // User is logged in
      if (isLoggedIn && (onLogin || onSplash)) {
        return '/dashboard';
      }

      return null;
    },


    routes: [

      // ── Public ─────────────────────────────────────────────────
      GoRoute(
        path:    '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path:    '/login',
        builder: (_, __) => const LoginScreen(),
      ),

      // ── Authenticated Shell ─────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [

          // ── Dashboard ─────────────────────────────────────────
          GoRoute(
            path: '/dashboard',
            builder: (context, state) {
              final user = ref.read(currentUserProvider);
              return switch (user?.role) {
                UserRole.admin       => const AdminDashboard(),
                UserRole.loanOfficer => const OfficerDashboard(),
                UserRole.chairperson => const LeaderDashboard(),
                UserRole.treasurer   => const LeaderDashboard(),
                UserRole.secretary   => const LeaderDashboard(),
                _                    => const MemberDashboard(),
              };
            },
          ),

          // ── Groups ────────────────────────────────────────────
          GoRoute(
            path:    '/groups',
            builder: (_, __) => const GroupsListScreen(),
          ),
          GoRoute(
            path:    '/groups/create',
            builder: (_, __) => const CreateGroupScreen(),
          ),
          GoRoute(
            path: '/groups/:groupId',
            builder: (_, state) => GroupDetailScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),

          // ── Members ───────────────────────────────────────────
          GoRoute(
            path: '/groups/:groupId/members',
            builder: (_, state) => MembersListScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/members/register',
            builder: (_, state) => RegisterMemberScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/members/:memberId',
            builder: (_, state) => MemberDetailScreen(
              groupId:  int.parse(state.pathParameters['groupId']!),
              memberId: int.parse(state.pathParameters['memberId']!),
            ),
          ),

          // ── Meetings ──────────────────────────────────────────
          GoRoute(
            path: '/groups/:groupId/meetings',
            builder: (_, state) => MeetingsListScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/meetings/open',
            builder: (_, state) => OpenMeetingScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/meetings/:meetingId',
            builder: (_, state) => MeetingDetailScreen(
              groupId:   int.parse(state.pathParameters['groupId']!),
              meetingId: int.parse(state.pathParameters['meetingId']!),
            ),
          ),

          // ── Loans ─────────────────────────────────────────────

          GoRoute(
            path: '/loans',
            builder: (_, state) => const AdminLoansScreen(),
          ),
          GoRoute(
            path: '/groups/:groupId/loans',
            builder: (_, state) => LoansListScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/loans/apply',
            builder: (_, state) => ApplyLoanScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
              preselectedMemberId:
              state.uri.queryParameters['memberId'] != null
                  ? int.parse(state.uri.queryParameters['memberId']!)
                  : null,
            ),
          ),
          GoRoute(
            path: '/groups/:groupId/loans/:loanId',
            builder: (_, state) => LoanDetailScreen(
              groupId: int.parse(state.pathParameters['groupId']!),
              loanId:  int.parse(state.pathParameters['loanId']!),
            ),
          ),

          // ── Notifications ─────────────────────────────────────
          GoRoute(
            path:    '/notifications',
            builder: (_, __) => const NotificationsScreen(),
          ),

          // ── Profile ───────────────────────────────────────────
          GoRoute(
            path:    '/profile',
            builder: (_, __) => const ProfileScreen(),
          ),
          GoRoute(
            path:    '/profile/change-password',
            builder: (_, __) => const ChangePasswordScreen(),
          ),
          GoRoute(
           path: '/groups/:groupId/arrears',
           builder: (_, state) => ArrearsListScreen(
           groupId: int.parse(state.pathParameters['groupId']!),
          ),
          ),
          GoRoute(
           path: '/groups/:groupId/arrears/:arrearId',
           builder: (_, state) => ArrearDetailScreen(
           groupId:  int.parse(state.pathParameters['groupId']!),
           arrearId: int.parse(state.pathParameters['arrearId']!),
          ),
          ),
        ],
      ),
    ],
  );
});