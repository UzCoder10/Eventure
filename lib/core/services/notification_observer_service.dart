import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geo;
import '../models/event.dart';
import '../models/hub.dart';
import '../models/hub_post.dart';
import '../models/user_model.dart';
import 'firebase_auth_service.dart';
import 'notification_service.dart';
import '../l10n/app_localizations.dart';

class NotificationObserverService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuthService _authService;
  
  StreamSubscription? _profileSubscription;
  StreamSubscription? _eventsSubscription;
  StreamSubscription? _notificationsSubscription;
  final Map<String, StreamSubscription> _hubSubscriptions = {};
  
  UserModel? _currentUser;
  List<String> _currentInterests = [];
  
  NotificationObserverService(this._authService);
  
  void start() {
    _profileSubscription = _authService.userProfileStream.listen((user) {
      if (user == null) {
        _cleanup();
      } else {
        _setupObservers(user);
      }
    });
  }
  
  void _cleanup() {
    _currentUser = null;
    _currentInterests = [];
    _eventsSubscription?.cancel();
    _eventsSubscription = null;
    _notificationsSubscription?.cancel();
    _notificationsSubscription = null;
    for (var sub in _hubSubscriptions.values) {
      sub.cancel();
    }
    _hubSubscriptions.clear();
  }
  
  void dispose() {
    _cleanup();
    _profileSubscription?.cancel();
  }
  
  void _setupObservers(UserModel user) async {
    final userInterests = user.interests;
    if (_currentUser?.uid == user.uid && 
        _listsAreEqual(_currentInterests, userInterests)) {
      return;
    }
    
    // Cleanup old subscriptions
    _cleanup();
    
    _currentUser = user;
    _currentInterests = List<String>.from(userInterests);
    _checkEventReminders(user.uid);

    // Listen for push notifications / announcements targeting the user
    bool isFirstNotif = true;
    _notificationsSubscription = _db
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .snapshots()
        .listen((snapshot) async {
      if (isFirstNotif) {
        isFirstNotif = false;
        return;
      }
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null && data['type'] == 'announcement') {
            final title = data['title'] as String? ?? 'Announcement';
            final body = data['body'] as String? ?? '';
            final targetRegionId = data['regionId'] as String?;

            if (targetRegionId != null && 
                targetRegionId.isNotEmpty && 
                targetRegionId != 'National' && 
                targetRegionId != 'National / Default') {
              final inRegion = await _isUserInRegion(targetRegionId);
              if (!inRegion) continue;
            }

            NotificationService().showNotification(
              id: change.doc.id.hashCode,
              title: title,
              body: body,
            );
          }
        }
      }
    });
    
    // 1. Listen for new events
    bool isFirstEvents = true;
    _eventsSubscription = _db.collection('events').snapshots().listen((snapshot) async {
      if (isFirstEvents) {
        isFirstEvents = false;
        return;
      }
      
      final localizations = await _getAppLocalizations();
      
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            try {
              final event = Event.fromMap(data, change.doc.id);
              if (_matchesInterests(event.category, _currentInterests)) {
                NotificationService().showNotification(
                  id: event.id.hashCode,
                  title: localizations.get('matchingEventTitle'),
                  body: '${event.title} - ${event.location}',
                );
              }
            } catch (e) {
              debugPrint('Error parsing event in notifications observer: $e');
            }
          }
        }
      }
    });
    
    // 2. Fetch all hubs to observe matching ones
    try {
      final hubsSnapshot = await _db.collection('hubs').get();
      final hubs = hubsSnapshot.docs.map((doc) => Hub.fromMap(doc.data(), doc.id)).toList();
      
      for (final hub in hubs) {
        if (_matchesInterests(hub.category, _currentInterests) || 
            _matchesInterests(hub.name, _currentInterests)) {
          
          bool isFirstHubMessages = true;
          final sub = _db.collection('hubs').doc(hub.id).collection('feed').snapshots().listen((snapshot) async {
            if (isFirstHubMessages) {
              isFirstHubMessages = false;
              return;
            }
            
            final localizations = await _getAppLocalizations();
            
            for (var change in snapshot.docChanges) {
              if (change.type == DocumentChangeType.added) {
                final data = change.doc.data();
                if (data != null) {
                  try {
                    final post = HubPost.fromMap(data, change.doc.id);
                    if (post.userId != _currentUser?.uid) {
                      NotificationService().showNotification(
                        id: post.id.hashCode,
                        title: '${hub.name} ${localizations.get('hubActivityTitle')}',
                        body: '${post.userName}: ${post.text}',
                      );
                    }
                  } catch (e) {
                    debugPrint('Error parsing hub post in notifications observer: $e');
                  }
                }
              }
            }
          });
          
          _hubSubscriptions[hub.id] = sub;
        }
      }
    } catch (e) {
      debugPrint('Error setting up hub notification observers: $e');
    }
  }
  
  bool _matchesInterests(String text, List<String> interests) {
    final cleanText = text.toLowerCase().trim();
    return interests.any((interest) => interest.toLowerCase().trim() == cleanText);
  }
  
  bool _listsAreEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
  
  Future<AppLocalizations> _getAppLocalizations() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('app_locale') ?? 'en';
    return AppLocalizations(Locale(code));
  }

  Future<void> _checkEventReminders(String userId) async {
    try {
      final snapshot = await _db
          .collection('user_applications')
          .where('userId', isEqualTo: userId)
          .get();

      final now = DateTime.now();

      for (var doc in snapshot.docs) {
        final eventId = doc.data()['eventId'];
        if (eventId != null) {
          final eventDoc = await _db.collection('events').doc(eventId).get();
          if (eventDoc.exists && eventDoc.data() != null) {
            final event = Event.fromMap(eventDoc.data()!, eventDoc.id);
            final eventDate = event.date;

            final diff1 = now.difference(eventDate).inDays;
            final diff2 = eventDate.difference(now).inDays;

            if (diff2 == 1 || diff1 == 1) {
              final prefs = await SharedPreferences.getInstance();
              final cacheKey = 'notified_event_1day_${event.id}';
              
              if (!(prefs.getBool(cacheKey) ?? false)) {
                await NotificationService().showNotification(
                  id: event.id.hashCode + 9999,
                  title: event.title,
                  body: 'Ertaga shu event boshlanadi, tayyormisan? / Are you ready for this event tomorrow?',
                  payload: 'event_reminder_${event.id}',
                );
                await prefs.setBool(cacheKey, true);
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking event reminders: $e');
    }
  }

  Future<bool> _isUserInRegion(String targetRegionId) async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return false;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 5),
      );
      final placemarks = await geo.placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isNotEmpty) {
        final pm = placemarks.first;
        final area = (pm.administrativeArea ?? '').toLowerCase();
        final subArea = (pm.subAdministrativeArea ?? '').toLowerCase();
        final locality = (pm.locality ?? '').toLowerCase();
        final target = targetRegionId.toLowerCase();
        
        bool matches = area.contains(target) || 
                       subArea.contains(target) || 
                       locality.contains(target) ||
                       target.contains(area) && area.isNotEmpty;
                       
        if (!matches) {
          final Map<String, List<String>> equivalents = {
            'toshkent': ['tashkent', 'tashkent city', 'тошкент', 'ташкент'],
            'samarqand': ['samarkand', 'самарканд'],
            'buxoro': ['bukhara', 'бухоро', 'бухара'],
            'farg\'ona': ['fergana', 'фаргона', 'фергана'],
            'xorazm': ['khorezm', 'хоrezm'],
            'namangan': ['наманган'],
            'andijon': ['andijan', 'андижан'],
            'jizzax': ['jizzakh', 'жизак', 'джизак'],
            'navoiy': ['navoi', 'навои'],
            'qashqadaryo': ['kashkadarya', 'кашкадарья'],
            'surxondaryo': ['surkhandarya', 'сурхандарья'],
            'sirdaryo': ['syrdarya', 'сырдарья'],
          };
          
          final equivList = equivalents[target];
          if (equivList != null) {
            for (final eq in equivList) {
              if (area.contains(eq) || subArea.contains(eq) || locality.contains(eq)) {
                matches = true;
                break;
              }
            }
          }
        }
        return matches;
      }
    } catch (e) {
      debugPrint('Error matching geofenced region: $e');
    }
    return false;
  }
}
