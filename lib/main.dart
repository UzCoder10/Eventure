
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/revenuecat_service.dart';
import 'firebase_options.dart';
import 'core/theme_controller.dart';
import 'core/locale_controller.dart';
import 'core/l10n/app_localizations.dart';
import 'core/services/connectivity_service.dart';

import 'core/router.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/firestore_service.dart';
import 'core/services/notification_observer_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/widgets/reward_overlay.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

final authService = FirebaseAuthService();
final appRouter = createRouter(authService);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await FirestoreService().seedHubs();

  await RevenueCatService.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider(create: (_) => FirestoreService()),
        ChangeNotifierProvider(create: (_) => ThemeController()),
        ChangeNotifierProvider(create: (_) => LocaleController()),
      ],
      child: const EventureApp(),
    ),
  );
}

class EventureApp extends StatefulWidget {
  const EventureApp({super.key});

  @override
  State<EventureApp> createState() => _EventureAppState();
}

class _EventureAppState extends State<EventureApp> {
  late NotificationObserverService _notificationObserverService;

  @override
  void initState() {
    super.initState();
    ConnectivityService().initialize();
    PushNotificationService().initialize(authService);
    _notificationObserverService = NotificationObserverService(authService);
    _notificationObserverService.start();
  }

  @override
  void dispose() {
    _notificationObserverService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeController = Provider.of<ThemeController>(context);
    final localeController = Provider.of<LocaleController>(context);
    return MaterialApp.router(
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      title: 'Eventure',
      theme: themeController.activeLight,
      darkTheme: themeController.activeDark,
      themeMode: themeController.themeMode,
      locale: localeController.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return RewardListenerWrapper(child: child!);
      },
    );
  }
}

class RewardListenerWrapper extends StatefulWidget {
  final Widget child;
  const RewardListenerWrapper({super.key, required this.child});

  @override
  State<RewardListenerWrapper> createState() => _RewardListenerWrapperState();
}

class _RewardListenerWrapperState extends State<RewardListenerWrapper> {
  StreamSubscription<DocumentSnapshot>? _userSubscription;
  StreamSubscription<QuerySnapshot>? _badgesSubscription;
  String? _currentUserId;

  int? _cachedXP;
  List<String>? _cachedBadgeIds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<FirebaseAuthService>(context, listen: false);
      authService.addListener(_onAuthChanged);
      _onAuthChanged();
    });
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    try {
      final authService = Provider.of<FirebaseAuthService>(context, listen: false);
      authService.removeListener(_onAuthChanged);
    } catch (_) {}
    super.dispose();
  }

  void _cancelSubscriptions() {
    _userSubscription?.cancel();
    _badgesSubscription?.cancel();
    _userSubscription = null;
    _badgesSubscription = null;
  }

  void _onAuthChanged() {
    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    final user = authService.currentUser;
    if (user == null) {
      _cancelSubscriptions();
      _currentUserId = null;
      _cachedXP = null;
      _cachedBadgeIds = null;
      return;
    }

    if (_currentUserId == user.uid) return;
    _currentUserId = user.uid;
    _cancelSubscriptions();

    _initAndStartListener(user.uid);
  }

  Future<void> _initAndStartListener(String uid) async {
    final prefs = await SharedPreferences.getInstance();

    _cachedXP = prefs.getInt('reward_cache_xp_$uid');
    _cachedBadgeIds = prefs.getStringList('reward_cache_badge_ids_$uid');

    final db = FirebaseFirestore.instance;

    _userSubscription = db.collection('users').doc(uid).snapshots().listen((doc) async {
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;
      final newXP = data['totalExpPoints'] as int? ?? 0;

      if (_cachedXP != null && newXP > _cachedXP!) {
        _triggerRewardOverlay();
      }

      _cachedXP = newXP;
      await prefs.setInt('reward_cache_xp_$uid', newXP);
    });

    _badgesSubscription = db.collection('users').doc(uid).collection('badges').snapshots().listen((snapshot) async {
      final newBadgeIds = snapshot.docs.map((doc) => doc.id).toList();

      if (_cachedBadgeIds != null) {
        final hasNewBadges = newBadgeIds.any((id) => !_cachedBadgeIds!.contains(id));
        if (hasNewBadges) {
          _triggerRewardOverlay();
        }
      }

      _cachedBadgeIds = newBadgeIds;
      await prefs.setStringList('reward_cache_badge_ids_$uid', newBadgeIds);
    });
  }

  void _triggerRewardOverlay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showPremiumCelebrationModal(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
