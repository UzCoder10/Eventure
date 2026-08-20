import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import '../../firebase_options.dart';
import 'notification_service.dart';
import 'firebase_auth_service.dart';
import '../router.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDebugMode) {
    print("FCM Background Message received: ${message.messageId}");
  }
}

class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _isInitialized = false;

  Future<void> initialize(FirebaseAuthService authService) async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Register top-level background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request permissions for Android 13+ and iOS
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (kDebugMode) {
      print('FCM Notification permission status: ${settings.authorizationStatus}');
    }

    // Set foreground presentation options
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Initialize local notifications plugin
    await NotificationService().initialize();

    // Listen to FCM token updates and sync to user profile
    authService.userProfileStream.listen((user) {
      if (user != null) {
        _saveFcmToken(user.uid);
      }
    });

    _fcm.onTokenRefresh.listen((token) {
      final user = authService.currentUser;
      if (user != null) {
        _saveFcmToken(user.uid);
      }
    });

    // Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('FCM Foreground Message: ${message.notification?.title} - ${message.notification?.body}');
      }
      final notification = message.notification;
      if (notification != null) {
        NotificationService().showNotification(
          id: message.messageId.hashCode,
          title: notification.title ?? 'Eventure',
          body: notification.body ?? '',
          payload: message.data['route'] ?? message.data['eventId'] ?? '',
        );
      }
    });

    // Handle Background Message Tap
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationTap(message.data);
    });

    // Handle Terminated App Launch Message
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage.data);
    }
  }

  Future<void> _saveFcmToken(String uid) async {
    try {
      final token = await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        await _db.collection('users').doc(uid).set({
          'fcmToken': token,
          'fcmTokens': FieldValue.arrayUnion([token]),
          'lastFcmTokenUpdate': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      if (kDebugMode) print('Error saving FCM token: $e');
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;

    final route = data['route'] as String?;
    final eventId = data['eventId'] as String?;
    final hubId = data['hubId'] as String?;

    if (route != null && route.isNotEmpty) {
      GoRouter.of(context).push(route);
    } else if (eventId != null && eventId.isNotEmpty) {
      GoRouter.of(context).push('/event-detail/$eventId');
    } else if (hubId != null && hubId.isNotEmpty) {
      GoRouter.of(context).push('/hub-detail/$hubId');
    }
  }
}
