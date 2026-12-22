import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/entities.dart';
import '../presentation/providers.dart';
import '../presentation/screens/activity_screen.dart';
import '../presentation/screens/campaign_screens.dart';
import '../presentation/screens/home_screen.dart';
import '../presentation/screens/mission_detail_screen.dart';
import '../presentation/screens/notifications_screen.dart';
import '../presentation/screens/profile_screen.dart';
import '../presentation/screens/referrals_screen.dart';
import '../presentation/screens/review_screen.dart';
import '../presentation/screens/shell_screen.dart';
import '../presentation/screens/signup_screen.dart';
import '../presentation/screens/submit_proof_screen.dart';
import '../presentation/screens/wallet_screen.dart';
import '../presentation/screens/welcome_screen.dart';

/// Root router. Signed-out users are sent to /welcome, signed-in users to
/// the shell at /. Redirects re-run when [authRevisionNotifier] changes.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = GoRouter(
    initialLocation: '/',
    refreshListenable: authRevisionNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final bool signedIn = ref.read(appControllerProvider).isSignedIn;
      final String location = state.uri.path;
      final bool onAuthRoute = location == '/welcome' || location.startsWith('/signup');
      if (!signedIn && !onAuthRoute) {
        return '/welcome';
      }
      if (signedIn && onAuthRoute) {
        return '/';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/welcome',
        builder: (BuildContext context, GoRouterState state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (BuildContext context, GoRouterState state) {
          final String roleName = state.uri.queryParameters['role'] ?? 'publisher';
          return SignupScreen(role: parseRole(roleName));
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (BuildContext context, GoRouterState state, StatefulNavigationShell navigationShell) {
          return ShellScreen(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/', builder: (BuildContext context, GoRouterState state) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/activity', builder: (BuildContext context, GoRouterState state) => const ActivityScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/wallet', builder: (BuildContext context, GoRouterState state) => const WalletScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/profile', builder: (BuildContext context, GoRouterState state) => const ProfileScreen()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/mission/:id',
        builder: (BuildContext context, GoRouterState state) =>
            MissionDetailScreen(missionId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/mission/:id/proof',
        builder: (BuildContext context, GoRouterState state) =>
            SubmitProofScreen(missionId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/campaign/create',
        builder: (BuildContext context, GoRouterState state) => const CreateCampaignScreen(),
      ),
      GoRoute(
        path: '/campaign/:id',
        builder: (BuildContext context, GoRouterState state) =>
            CampaignDetailScreen(campaignId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/withdraw', builder: (BuildContext context, GoRouterState state) => const WithdrawScreen()),
      GoRoute(path: '/referrals', builder: (BuildContext context, GoRouterState state) => const ReferralsScreen()),
      GoRoute(path: '/review', builder: (BuildContext context, GoRouterState state) => const ReviewScreen()),
      GoRoute(
        path: '/notifications',
        builder: (BuildContext context, GoRouterState state) => const NotificationsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Parses a role query value (`publisher` / `advertiser`).
UserRole parseRole(String value) => value == 'advertiser' ? UserRole.advertiser : UserRole.publisher;
