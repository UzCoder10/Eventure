import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../features/auth/auth_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/main/main_screen.dart';
import '../features/explore/explore_screen.dart';
import '../features/search/search_screen.dart';
import '../features/my_events/my_events_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/premium/premium_paywall_screen.dart';
import '../features/events/event_detail_screen.dart';
import '../features/events/event_creation_screen.dart';
import '../features/events/ai_event_creator_screen.dart';
import '../core/services/ai_event_creator_service.dart';
import '../features/events/qr_scanner_screen.dart';
import '../features/profile/leaderboard_screen.dart';
import '../features/profile/interests_onboarding_screen.dart';
import '../features/profile/workspace_directory_screen.dart';
import '../features/search/event_map_screen.dart';
import '../features/profile/public_profile_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/request_organizer_screen.dart';
import '../features/admin/admin_requests_screen.dart';
import '../features/hubs/hubs_list_screen.dart';
import '../features/hubs/hub_detail_screen.dart';
import '../features/events/participant_answers_screen.dart';
import '../features/events/registration_form_screen.dart';
import '../features/profile/xp_guide_screen.dart';
import '../features/ai_chat/ai_chat_screen.dart';
import '../features/splash/animated_intro_screen.dart';
import '../core/models/hub.dart';
import '../features/events/participants_list_screen.dart';
import '../features/quiz/quiz_builder_screen.dart';
import '../features/quiz/live_quiz_screen.dart';
import '../features/quiz/quiz_result_screen.dart';
import '../core/models/event.dart';
import '../core/models/user_model.dart';
import '../core/services/firebase_auth_service.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final rootNavigatorKey = _rootNavigatorKey;

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _subscription;
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

CustomTransitionPage buildSlideTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation),
        child: child,
      );
    },
  );
}

CustomTransitionPage buildFadeTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

GoRouter createRouter(FirebaseAuthService authService) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    // Listen to the authService directly since it notifies on auth and profile changes
    refreshListenable: authService,
    initialLocation: '/splash',
    redirect: (context, state) {
      final user = authService.currentUser;
      final profile = authService.cachedUserProfile;
      
      final isGoingToAuth = state.matchedLocation == '/auth' || state.matchedLocation == '/onboarding';
      final isGoingToInterests = state.matchedLocation == '/interests-onboarding';
      // Always let the splash through — it handles its own forward navigation
      final isGoingToSplash = state.matchedLocation == '/splash';

      if (isGoingToSplash) return null;

      if (user == null && !isGoingToAuth) {
        return '/auth';
      }

      if (user != null) {
        // Zero-Lag synchronous gatekeeper
        if (profile != null) {
            if (!profile.hasCompletedOnboarding && !isGoingToInterests) {
              return '/interests-onboarding';
            }
            if (profile.hasCompletedOnboarding && isGoingToInterests) {
              return '/explore'; // Already finished setup
            }
            if (profile.hasCompletedOnboarding && state.matchedLocation == '/auth') {
              return '/explore';
            }
        }
      }
      return null;
    },
    routes: [
    GoRoute(
      path: '/splash',
      pageBuilder: (context, state) => buildFadeTransition(
        context: context,
        state: state,
        child: const AnimatedIntroScreen(),
      ),
    ),
    GoRoute(
      path: '/auth',
      pageBuilder: (context, state) => buildFadeTransition(context: context, state: state, child: const AuthScreen()),
    ),
    GoRoute(
      path: '/interests-onboarding',
      pageBuilder: (context, state) => buildFadeTransition(context: context, state: state, child: const InterestsOnboardingScreen()),
    ),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (context, state) => buildFadeTransition(context: context, state: state, child: const OnboardingScreen()),
    ),
    GoRoute(
      path: '/event-detail/:id',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: EventDetailScreen(eventId: state.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/leaderboard',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const LeaderboardScreen()),
    ),
    GoRoute(
      path: '/public-profile/:uid',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: PublicProfileScreen(userId: state.pathParameters['uid']!)),
    ),
    GoRoute(
      path: '/ai-event-creator',
      parentNavigatorKey: _rootNavigatorKey,
      redirect: (context, state) {
        final profile = Provider.of<FirebaseAuthService>(context, listen: false).cachedUserProfile;
        if (profile != null && !profile.canAccessAI) {
          return '/premium-paywall?isLimitBreach=true';
        }
        return null;
      },
      pageBuilder: (context, state) => buildSlideTransition(
        context: context,
        state: state,
        child: const AIEventCreatorScreen(),
      ),
    ),
    GoRoute(
      path: '/create-event',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        if (state.extra is EventDraftData) {
          final draft = state.extra as EventDraftData;
          final user = context.read<FirebaseAuthService>().cachedUserProfile;
          final prefilledEvent = draft.toEvent(
            id: '',
            organizerId: user?.uid ?? '',
            organizerName: user?.fullName ?? 'Organizer',
          );
          return buildSlideTransition(
            context: context,
            state: state,
            child: EventCreationScreen(editEvent: prefilledEvent),
          );
        }
        if (state.extra is Map<String, dynamic>) {
          final map = state.extra as Map<String, dynamic>;
          return buildSlideTransition(
            context: context,
            state: state,
            child: EventCreationScreen(
              editEvent: map['editEvent'] as Event?,
              parentEventId: map['parentEventId'] as String?,
              prefilledRegion: map['prefilledRegion'] as String?,
            ),
          );
        }
        return buildSlideTransition(
          context: context, state: state, 
          child: EventCreationScreen(editEvent: state.extra as Event?)
        );
      },
    ),
    GoRoute(
      path: '/workspace-directory',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const WorkspaceDirectoryScreen()),
    ),
    GoRoute(
      path: '/quiz-builder/:eventId',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: QuizBuilderScreen(eventId: state.pathParameters['eventId']!)),
    ),
    GoRoute(
      path: '/live-quiz/:eventId',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildFadeTransition(context: context, state: state, child: LiveQuizScreen(eventId: state.pathParameters['eventId']!)),
    ),
    GoRoute(
      path: '/quiz-results/:eventId',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildFadeTransition(context: context, state: state, child: QuizResultScreen(eventId: state.pathParameters['eventId']!)),
    ),
    GoRoute(
      path: '/event-participants/:eventId',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: ParticipantsListScreen(eventId: state.pathParameters['eventId']!)),
    ),
    GoRoute(
      path: '/edit-profile',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final user = state.extra as UserModel?;
        if (user == null) {
          final fallbackUser = context.read<FirebaseAuthService>().cachedUserProfile;
          if (fallbackUser != null) {
            return buildSlideTransition(context: context, state: state, child: EditProfileScreen(user: fallbackUser));
          }
          return buildSlideTransition(
            context: context,
            state: state,
            child: const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return buildSlideTransition(context: context, state: state, child: EditProfileScreen(user: user));
      },
    ),
    GoRoute(
      path: '/scan-event/:id',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final title = state.extra as String? ?? 'Event';
        return buildSlideTransition(
          context: context, state: state, 
          child: QRScannerScreen(eventId: state.pathParameters['id']!, eventTitle: title)
        );
      },
    ),
    GoRoute(
      path: '/event-map',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const EventMapScreen()),
    ),
    GoRoute(
      path: '/request-organizer',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const RequestOrganizerScreen()),
    ),
    GoRoute(
      path: '/hub-detail/:id',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final hub = state.extra as Hub?;
        final hubId = state.pathParameters['id']!;
        return buildSlideTransition(
          context: context,
          state: state,
          child: HubDetailScreen(hubId: hubId, initialHub: hub),
        );
      },
    ),
    GoRoute(
      path: '/admin-requests',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const AdminRequestsScreen()),
    ),
    GoRoute(
      path: '/xp-guide',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const XpGuideScreen()),
    ),
    GoRoute(
      path: '/ai-chat',
      parentNavigatorKey: _rootNavigatorKey,
      redirect: (context, state) {
        final profile = Provider.of<FirebaseAuthService>(context, listen: false).cachedUserProfile;
        if (profile != null && !profile.canAccessAI) {
          return '/premium-paywall?isLimitBreach=true';
        }
        return null;
      },
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const AIChatScreen()),
    ),
    GoRoute(
      path: '/participant-answers/:id',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final id = state.pathParameters['id']!;
        return buildSlideTransition(context: context, state: state, child: EventParticipantsScreen(eventId: id));
      },
    ),
    GoRoute(
      path: '/profile/:userId',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final userId = state.pathParameters['userId']!;
        return buildSlideTransition(context: context, state: state, child: PublicProfileScreen(userId: userId));
      },
    ),
    GoRoute(
      path: '/profile',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildSlideTransition(context: context, state: state, child: const ProfileScreen()),
    ),
    GoRoute(
      path: '/premium-paywall',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final isLimitBreach = state.uri.queryParameters['isLimitBreach'] == 'true';
        return buildSlideTransition(
          context: context,
          state: state,
          child: PremiumPaywallScreen(isLimitBreach: isLimitBreach),
        );
      },
    ),
    GoRoute(
      path: '/registration-form',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) {
        final event = state.extra as Event?;
        if (event == null) {
          return buildSlideTransition(
            context: context,
            state: state,
            child: const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return buildSlideTransition(context: context, state: state, child: RegistrationFormScreen(event: event));
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainScreen(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/explore',
              builder: (context, state) => const ExploreScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/hubs',
              builder: (context, state) => const HubsListScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-events',
              builder: (context, state) => const MyEventsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (context, state) => const SearchScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
}