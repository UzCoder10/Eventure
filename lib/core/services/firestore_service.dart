import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event.dart';
import '../models/user_model.dart';
import '../models/organization.dart';
import '../models/post.dart';
import '../models/hub_post.dart';
import '../models/hub_resource.dart';
import '../models/hub.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class FirestoreService extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── User Operations ──
  Future<void> createUserProfile(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUserProfile(String uid) async {
    if (uid.isEmpty) return null;
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, uid);
    }
    return null;
  }

  Future<void> updateUserInterests(String uid, List<String> interests) async {
    await _db.collection('users').doc(uid).update({'interests': interests});
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> data) async {
    await _db.collection('users').doc(uid).update(data);
  }

  /// Streams the count of unread notifications for the bell badge.
  Stream<int> getUnreadNotificationCount(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  /// Updates the user's sticker badge token (premium profile suite).
  Future<void> updateUserStickerBadge(String uid, String token) async {
    await _db.collection('users').doc(uid).update({'stickerBadgeToken': token});
  }

  /// Toggles certificate public visibility for a user's profile.
  Future<void> updateCertificatePrivacy(String uid, bool hidden) async {
    await _db
        .collection('users')
        .doc(uid)
        .update({'hideCertificatesFromPublic': hidden});
  }

  // ── Organization Operations ──
  Future<void> createOrganization(Organization org) async {
    await _db.collection('organizations').doc(org.id).set(org.toMap());
  }

  Future<Organization?> getOrganizationByOwner(String ownerId) async {
    var snapshot = await _db.collection('organizations').where('owner_uid', isEqualTo: ownerId).limit(1).get();
    if (snapshot.docs.isEmpty) {
      snapshot = await _db.collection('organizations').where('ownerId', isEqualTo: ownerId).limit(1).get();
    }
    if (snapshot.docs.isNotEmpty) {
      return Organization.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
    }
    return null;
  }

  Future<List<Organization>> getOrganizationsForRepresentative(String userUid) async {
    final snapshot = await _db
        .collection('organizations')
        .where('representatives', arrayContains: userUid)
        .get();
        
    final orgs = snapshot.docs.map((doc) => Organization.fromMap(doc.data(), doc.id)).toList();
    
    final ownerSnapshot = await _db
        .collection('organizations')
        .where('owner_uid', isEqualTo: userUid)
        .get();
        
    for (final doc in ownerSnapshot.docs) {
      if (!orgs.any((o) => o.id == doc.id)) {
        orgs.add(Organization.fromMap(doc.data(), doc.id));
      }
    }
    
    final ownerLegacySnapshot = await _db
        .collection('organizations')
        .where('ownerId', isEqualTo: userUid)
        .get();
        
    for (final doc in ownerLegacySnapshot.docs) {
      if (!orgs.any((o) => o.id == doc.id)) {
        orgs.add(Organization.fromMap(doc.data(), doc.id));
      }
    }
    
    return orgs;
  }

  // ── Event Operations ──
  Stream<List<Event>> getEventsStream() {
    return _db.collection('events').snapshots().map((snapshot) {
      debugPrint('DEBUG: Found Doc IDs: ${snapshot.docs.map((d) => d.id).toList()}');
      final now = DateTime.now();
      final events = <Event>[];
      for (final doc in snapshot.docs) {
        try {
          final event = Event.fromMap(doc.data(), doc.id);
          final baseDate = event.registrationDeadline ?? event.date;
          final expiryDate = baseDate.add(Duration(days: event.dataRetentionDays));
          if (!now.isAfter(expiryDate)) {
            events.add(event);
          }
        } catch (e) {
          debugPrint('⚠️ Skipped bad event doc ${doc.id}: $e');
        }
      }
      debugPrint('📦 Active Events found in DB: ${events.length}');
      return events;
    });
  }

  Stream<List<Event>> getEventsByCategoryStream(String category) {
    return _db.collection('events')
        .where('category', isEqualTo: category)
        .orderBy('date')
        .snapshots()
        .map((snapshot) {
      final now = DateTime.now();
      final events = <Event>[];
      for (final doc in snapshot.docs) {
        try {
          final event = Event.fromMap(doc.data(), doc.id);
          final baseDate = event.registrationDeadline ?? event.date;
          final expiryDate = baseDate.add(Duration(days: event.dataRetentionDays));
          if (!now.isAfter(expiryDate)) {
            events.add(event);
          }
        } catch (e) {
          debugPrint('⚠️ Skipped bad event doc ${doc.id}: $e');
        }
      }
      return events;
    });
  }

  Future<Event?> getEventById(String eventId) async {
    final doc = await _db.collection('events').doc(eventId).get();
    if (doc.exists && doc.data() != null) {
      return Event.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  /// Real-time stream for a single event document
  Stream<Event?> getEventStream(String eventId) {
    return _db.collection('events').doc(eventId).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return Event.fromMap(doc.data()!, doc.id);
      }
      return null;
    });
  }

  Stream<List<Event>> getChildEventsStream(String parentId) {
    return _db.collection('events')
        .where('parentEventId', isEqualTo: parentId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => Event.fromMap(doc.data(), doc.id)).toList());
  }
  /// Counts how many events the user has created in the current calendar month
  Future<int> getEventsCreatedThisMonthCount(String uid) async {
    final now = DateTime.now();
    final snap1 = await _db.collection('events').where('created_by', isEqualTo: uid).get();
    final snap2 = await _db.collection('events').where('organizerId', isEqualTo: uid).get();
    
    final Map<String, DocumentSnapshot<Map<String, dynamic>>> allDocs = {};
    for (final doc in snap1.docs) { allDocs[doc.id] = doc; }
    for (final doc in snap2.docs) { allDocs[doc.id] = doc; }
        
    int count = 0;
    for (final doc in allDocs.values) {
      final data = doc.data() ?? {};
      final dateVal = data['date'];
      DateTime? eventDate;
      if (dateVal is Timestamp) {
        eventDate = dateVal.toDate();
      } else if (dateVal is String) {
        eventDate = DateTime.tryParse(dateVal);
      }
      
      final createdAtVal = data['createdAt'];
      DateTime? createdDate;
      if (createdAtVal is Timestamp) {
        createdDate = createdAtVal.toDate();
      } else if (createdAtVal is String) {
        createdDate = DateTime.tryParse(createdAtVal);
      }
      
      final targetDate = createdDate ?? eventDate;
      if (targetDate != null) {
        if (targetDate.year == now.year && targetDate.month == now.month) {
          count++;
        }
      }
    }
    return count;
  }

  Future<int> getEventsCreatedTodayCount(String uid) async {
    final now = DateTime.now().toUtc();
    final startOfDay = DateTime.utc(now.year, now.month, now.day);
    
    final snapshot = await _db.collection('events')
        .where('created_by', isEqualTo: uid)
        .get();
        
    int count = 0;
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final createdAtVal = data['createdAt'];
      DateTime? createdDate;
      if (createdAtVal is Timestamp) {
        createdDate = createdAtVal.toDate().toUtc();
      } else if (createdAtVal is String) {
        createdDate = DateTime.tryParse(createdAtVal)?.toUtc();
      }
      
      if (createdDate != null) {
        if (createdDate.isAfter(startOfDay)) {
          count++;
        }
      }
    }
    return count;
  }

  Future<Map<String, dynamic>> verifyUserFeatureAccess(String userId, String featureType) async {
    if (userId.isEmpty) {
      return {'allowed': false, 'code': 'INVALID_ID', 'message': 'Invalid user ID.'};
    }
    final userRef = _db.collection('users').doc(userId);
    final userDoc = await userRef.get();
    if (!userDoc.exists || userDoc.data() == null) {
      return {'allowed': false, 'code': 'USER_NOT_FOUND', 'message': 'User profile not found.'};
    }
    
    final userData = userDoc.data()!;
    final isPro = userData['isPro'] == true;
    final isAdmin = userData['role'] == 'admin' || 
                    userData['username'] == 'superadmin' || 
                    userData['username'] == '@superadmin' || 
                    userData['isAdmin'] == true;
                    
    if (isAdmin) {
      return {'allowed': true, 'isPro': true, 'isAdmin': true};
    }
    
    if (featureType == 'AI_PROMPT_SUBMIT') {
      if (!isPro) {
        return {
          'allowed': false,
          'code': 'UPGRADE_PRO',
          'message': 'AI Chat is strictly for Eventure Pro members.'
        };
      }

      const limit = 10;
      
      final now = DateTime.now().toUtc();
      final startOfDay = DateTime.utc(now.year, now.month, now.day);
      
      final logsSnapshot = await _db.collection('users')
          .doc(userId)
          .collection('ai_usage_logs')
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .get();
      final count = logsSnapshot.docs.length;
      
      if (count >= limit) {
        return {
          'allowed': false,
          'code': 'LIMIT_EXCEEDED',
          'message': 'Daily limit of $limit queries reached.'
        };
      }
      
      return {'allowed': true, 'isPro': true};
    }
    
    if (featureType == 'EVENT_CREATE') {
      final count = await getEventsCreatedThisMonthCount(userId);
      final limit = isPro ? 7 : 1;
      if (count >= limit) {
        return {
          'allowed': false,
          'code': isPro ? 'LIMIT_EXCEEDED' : 'UPGRADE_PRO',
          'message': isPro
              ? 'Eventure Pro monthly limit reached: max 7 events per month.'
              : 'Free tier limit reached: max 1 event per month.'
        };
      }
      return {'allowed': true};
    }
    
    return {'allowed': true};
  }

  Future<void> createEvent(Event event) async {
    final access = await verifyUserFeatureAccess(event.createdBy, 'EVENT_CREATE');
    if (access['allowed'] != true) {
      throw Exception("LIMIT_EXCEEDED: ${access['message']}");
    }
    
    final newEventRef = event.id.isNotEmpty
        ? _db.collection('events').doc(event.id)
        : _db.collection('events').doc();
    final eventId = newEventRef.id;
    final batch = _db.batch();

    batch.set(newEventRef, {
      ...event.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (event.organizationId.isNotEmpty) {
      final hubRef = _db.collection('organization_hubs').doc(event.organizationId);
      batch.set(hubRef, {
        'id': event.organizationId,
        'name': event.organizationName,
        'hub_logo_url': event.organizationLogoUrl,
        'titleBranding': '${event.organizationName} Hub',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final feedRef = hubRef.collection('feed').doc(eventId);
      batch.set(feedRef, {
        'eventId': eventId,
        'title': event.title,
        'imageUrl': event.imageUrl,
        'date': Timestamp.fromDate(event.date),
        'linkedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> updateEvent(Event event) async {
    final batch = _db.batch();
    batch.update(_db.collection('events').doc(event.id), event.toMap());

    if (event.organizationId.isNotEmpty) {
      final hubRef = _db.collection('organization_hubs').doc(event.organizationId);
      batch.set(hubRef, {
        'id': event.organizationId,
        'name': event.organizationName,
        'hub_logo_url': event.organizationLogoUrl,
        'titleBranding': '${event.organizationName} Hub',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final feedRef = hubRef.collection('feed').doc(event.id);
      batch.set(feedRef, {
        'eventId': event.id,
        'title': event.title,
        'imageUrl': event.imageUrl,
        'date': Timestamp.fromDate(event.date),
        'linkedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<int> getParticipantCount(String eventId) async {
    final snapshot = await _db.collection('events').doc(eventId).collection('participants').get();
    return snapshot.docs.length;
  }

  Future<void> deleteEvent(String eventId) async {
    try {
      final eventDoc = await _db.collection('events').doc(eventId).get();
      if (eventDoc.exists && eventDoc.data() != null) {
        final data = eventDoc.data()!;
        final imageUrl = data['imageUrl'] as String?;
        final albumUrls = data['imageAlbumUrls'] != null ? List<String>.from(data['imageAlbumUrls']) : <String>[];
        
        // Cascade delete cover image
        if (imageUrl != null && imageUrl.isNotEmpty && imageUrl.contains('firebasestorage.googleapis.com')) {
          try {
            String cleanUrl = imageUrl;
            if (cleanUrl.contains('?t=')) cleanUrl = cleanUrl.split('?t=')[0];
            if (cleanUrl.contains('&t=')) cleanUrl = cleanUrl.split('&t=')[0];
            await FirebaseStorage.instance.refFromURL(cleanUrl).delete();
            debugPrint('Cascade deleted cover image: $imageUrl');
          } catch (e) {
            debugPrint('Failed to cascade delete cover image: $e');
          }
          try {
            await DefaultCacheManager().removeFile(imageUrl);
            debugPrint('Evicted cover image from cache: $imageUrl');
          } catch (e) {
            debugPrint('Failed to evict cover image from cache: $e');
          }
        }
        
        // Cascade delete album images
        for (final albumUrl in albumUrls) {
          if (albumUrl.isNotEmpty && albumUrl.contains('firebasestorage.googleapis.com')) {
            try {
              String cleanUrl = albumUrl;
              if (cleanUrl.contains('?t=')) cleanUrl = cleanUrl.split('?t=')[0];
              if (cleanUrl.contains('&t=')) cleanUrl = cleanUrl.split('&t=')[0];
              await FirebaseStorage.instance.refFromURL(cleanUrl).delete();
              debugPrint('Cascade deleted album image: $albumUrl');
            } catch (e) {
              debugPrint('Failed to cascade delete album image: $e');
            }
            try {
              await DefaultCacheManager().removeFile(albumUrl);
              debugPrint('Evicted album image from cache: $albumUrl');
            } catch (e) {
              debugPrint('Failed to evict album image from cache: $e');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading event details for cascade delete: $e');
    }
    
    await _db.collection('events').doc(eventId).delete();

    // Cascade update reviews for deleted event
    try {
      final userPostsSnap = await _db.collection('user_posts').where('eventId', isEqualTo: eventId).get();
      final eventReviewsSnap = await _db.collection('event_reviews').where('eventId', isEqualTo: eventId).get();
      final recentReviewsSnap = await _db.collection('recent_reviews').where('eventId', isEqualTo: eventId).get();

      final batch = _db.batch();
      for (final doc in userPostsSnap.docs) {
        batch.update(doc.reference, {'eventDeletedAt': FieldValue.serverTimestamp()});
      }
      for (final doc in eventReviewsSnap.docs) {
        batch.update(doc.reference, {'eventDeletedAt': FieldValue.serverTimestamp()});
      }
      for (final doc in recentReviewsSnap.docs) {
        batch.update(doc.reference, {'eventDeletedAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Error marking event reviews as deleted: $e');
    }

    // Clean up any orphaned reviews older than 3 days
    await cleanupOrphanedReviews();
    notifyListeners();
  }

  Future<void> cleanupOrphanedReviews() async {
    try {
      final now = DateTime.now();
      final threeDaysAgo = now.subtract(const Duration(days: 3));

      final userPostsSnap = await _db
          .collection('user_posts')
          .get();

      final batch = _db.batch();
      int deletedCount = 0;

      for (final doc in userPostsSnap.docs) {
        final data = doc.data();
        DateTime? deletedAt;
        if (data['eventDeletedAt'] != null) {
          if (data['eventDeletedAt'] is Timestamp) {
            deletedAt = (data['eventDeletedAt'] as Timestamp).toDate();
          } else if (data['eventDeletedAt'] is String) {
            deletedAt = DateTime.tryParse(data['eventDeletedAt']);
          }
        }
        
        final eventId = data['eventId'] as String? ?? '';
        bool eventExists = true;
        if (eventId.isNotEmpty) {
          final evDoc = await _db.collection('events').doc(eventId).get();
          eventExists = evDoc.exists;
        }

        if (!eventExists) {
          if (deletedAt != null && deletedAt.isBefore(threeDaysAgo)) {
            batch.delete(_db.collection('user_posts').doc(doc.id));
            batch.delete(_db.collection('event_reviews').doc(doc.id));
            batch.delete(_db.collection('recent_reviews').doc(doc.id));
            deletedCount++;
          }
        }
      }

      if (deletedCount > 0) {
        await batch.commit();
        debugPrint('Cleaned up $deletedCount orphaned reviews older than 3 days.');
      }
    } catch (e) {
      debugPrint('Error in cleanupOrphanedReviews: $e');
    }
  }

  Future<void> deleteReviewPost(String postId) async {
    final batch = _db.batch();
    batch.delete(_db.collection('user_posts').doc(postId));
    batch.delete(_db.collection('event_reviews').doc(postId));
    batch.delete(_db.collection('recent_reviews').doc(postId));
    await batch.commit();
    notifyListeners();
  }

  Future<void> toggleUserOrganizerRole(String userId, bool makeOrganizer) async {
    await _db.collection('users').doc(userId).update({
      'role': makeOrganizer ? 'organizer' : 'participant',
      'status': makeOrganizer ? 'organizer' : 'participant',
      'isOrganizerApproved': makeOrganizer,
    });
    notifyListeners();
  }

  Future<void> updateGameStatus(String eventId, String status) async {
    await _db.collection('events').doc(eventId).update({
      'gameStatus': status,
    });
  }

  /// "Run Now" — immediately activates the quiz, overriding any schedule
  Future<void> runQuizNow(String eventId) async {
    await _db.collection('events').doc(eventId).update({
      'gameStatus': 'active',
      'quizStartTime': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Auto-activate when countdown reaches zero
  Future<void> autoActivateQuiz(String eventId) async {
    final doc = await _db.collection('events').doc(eventId).get();
    if (doc.exists && doc.data()?['gameStatus'] == 'scheduled') {
      await _db.collection('events').doc(eventId).update({
        'gameStatus': 'active',
      });
    }
  }

  Future<void> updateQuizSchedule(String eventId, {DateTime? startTime, int? secondsPerQuestion}) async {
    final Map<String, dynamic> data = {};
    if (startTime != null) {
      data['quizStartTime'] = Timestamp.fromDate(startTime);
      data['gameStatus'] = 'scheduled';
    }
    if (secondsPerQuestion != null) data['secondsPerQuestion'] = secondsPerQuestion;
    if (data.isNotEmpty) await _db.collection('events').doc(eventId).update(data);
  }

  // ── Check-in & XP System ──

  /// Verifies and processes attendee check-in via Firestore transaction
  Future<Map<String, dynamic>> checkInAttendee({
    required String eventId,
    required String userId,
  }) async {
    try {
      final eventDoc = await _db.collection('events').doc(eventId).get();
      if (!eventDoc.exists) {
        return {'success': false, 'message': 'Event not found'};
      }

      final eventData = eventDoc.data()!;
      final expReward = eventData['expPoints'] ?? 50;
      final badge = eventData['badgeToEarn'] ?? '';
      final eventTitle = eventData['title'] ?? '';

      // Check if already checked in
      final attendeeDoc = await _db
          .collection('events')
          .doc(eventId)
          .collection('attendees')
          .doc(userId)
          .get();

      if (attendeeDoc.exists) {
        return {'success': false, 'message': 'Attendee already checked in'};
      }

      // Run transaction: mark attended + award XP + unlock badge + save certificate
      await _db.runTransaction((transaction) async {
        final userRef = _db.collection('users').doc(userId);
        final userSnapshot = await transaction.get(userRef);
        final userData = userSnapshot.data() ?? {};
        final userName = userData['fullName'] ?? 'Attendee';

        // 1. Mark attendance
        transaction.set(
          _db.collection('events').doc(eventId).collection('attendees').doc(userId),
          {
            'checkedInAt': FieldValue.serverTimestamp(),
            'attended': true,
          },
        );

        // 2. Award XP and increment stats
        transaction.update(userRef, {
          'totalExpPoints': FieldValue.increment(expReward),
          'eventsAttended': FieldValue.increment(1),
        });

        // 3. Unlock badge
        if (badge.isNotEmpty) {
          transaction.set(
            _db.collection('users').doc(userId).collection('badges').doc(eventId),
            {
              'badge': badge,
              'eventTitle': eventTitle,
              'earnedAt': FieldValue.serverTimestamp(),
            },
          );
        }

        // 4. Save certificate to users/{userId}/certificates/{eventId}
        final cleanEventId = eventId.length > 4 ? eventId.substring(0, 4) : eventId;
        final cleanUserId = userId.length > 4 ? userId.substring(0, 4) : userId;
        final timeStampStr = DateTime.now().millisecondsSinceEpoch.toString();
        final cleanTime = timeStampStr.length > 4 ? timeStampStr.substring(timeStampStr.length - 4) : timeStampStr;
        final signatureHash = 'CERT-$cleanEventId-$cleanUserId-$cleanTime'.toUpperCase();

        transaction.set(
          _db.collection('users').doc(userId).collection('certificates').doc(eventId),
          {
            'eventId': eventId,
            'eventTitle': eventTitle,
            'userName': userName,
            'hash': signatureHash,
            'date': eventData['date'] ?? FieldValue.serverTimestamp(),
            'earnedAt': FieldValue.serverTimestamp(),
          },
        );
      });

      return {
        'success': true,
        'message': 'Check-in verified. +$expReward XP awarded',
        'userName': '', // populated by caller
        'xp': expReward,
        'badge': badge,
      };
    } catch (e) {
      return {'success': false, 'message': 'Check-in failed: $e'};
    }
  }

  /// Get certificates for a specific user
  Stream<List<Map<String, dynamic>>> getUserCertificatesStream(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('certificates')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) => doc.data()).toList();
          list.sort((a, b) {
            final aTime = a['earnedAt'] is Timestamp ? (a['earnedAt'] as Timestamp).toDate() : DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b['earnedAt'] is Timestamp ? (b['earnedAt'] as Timestamp).toDate() : DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return list;
        });
  }

  /// Get badges for a specific user
  Stream<List<Map<String, dynamic>>> getUserBadges(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('badges')
        .orderBy('earnedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'badge': data['badge'] ?? '',
          'eventTitle': data['eventTitle'] ?? '',
          'earnedAt': data['earnedAt'],
        };
      }).toList();
    });
  }

  // ── Leaderboard ──
  Stream<List<UserModel>> getLeaderboardStream() {
    return _db
        .collection('users')
        .orderBy('totalExpPoints', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // ── Registration Logic ──
  Future<void> registerForEvent(String eventId, String userId, [Map<String, String>? answers]) async {
    final batch = _db.batch();
    
    // 1. Maintain nested participants for event owner
    batch.set(_db.collection('events').doc(eventId).collection('participants').doc(userId), {
      'userId': userId,
      'status': 'registered',
      'registeredAt': FieldValue.serverTimestamp(),
      if (answers != null && answers.isNotEmpty) 'answers': answers,
    });
    
    // 2. Global applications directory for index-free streaming
    batch.set(_db.collection('user_applications').doc('${userId}_$eventId'), {
      'userId': userId,
      'eventId': eventId,
      'registeredAt': FieldValue.serverTimestamp(),
      if (answers != null && answers.isNotEmpty) 'answers': answers,
    });
    
    // 3. Explicit event_registrations mapping per user request
    batch.set(_db.collection('event_registrations').doc('${eventId}_$userId'), {
      'eventId': eventId,
      'userId': userId,
      'status': 'registered',
      'registeredAt': FieldValue.serverTimestamp(),
      if (answers != null && answers.isNotEmpty) 'answers': answers,
    });
    
    await batch.commit();
  }

  Future<void> unregisterFromEvent(String eventId, String userId) async {
    final batch = _db.batch();
    batch.delete(_db.collection('events').doc(eventId).collection('participants').doc(userId));
    batch.delete(_db.collection('user_applications').doc('${userId}_$eventId'));
    await batch.commit();
  }

  Stream<int> getParticipantCountStream(String eventId) {
    if (eventId.isEmpty) return Stream.value(0);
    return _db.collection('events').doc(eventId).collection('participants').snapshots().map((snapshot) => snapshot.docs.length);
  }

  Stream<List<UserModel>> getEventParticipantsProfilesStream(String eventId, String? currentUserId) {
    if (eventId.isEmpty) return Stream.value([]);
    return _db
        .collection('events')
        .doc(eventId)
        .collection('participants')
        .snapshots()
        .asyncMap((snapshot) async {
      if (snapshot.docs.isEmpty) return <UserModel>[];

      Set<String> currentUserFollowing = {};
      if (currentUserId != null && currentUserId.isNotEmpty) {
        try {
          final currentUserDoc = await _db.collection('users').doc(currentUserId).get();
          if (currentUserDoc.exists && currentUserDoc.data() != null) {
            final data = currentUserDoc.data()!;
            final following = data['following'] ?? data['followingUids'] ?? data['followingList'];
            if (following is List) {
              currentUserFollowing.addAll(following.map((e) => e.toString()));
            }
          }
        } catch (_) {}
      }

      List<UserModel> users = [];
      for (var doc in snapshot.docs) {
        final uid = doc.data()['userId'] ?? doc.id;
        if (uid != null && uid.toString().isNotEmpty) {
          try {
            final userDoc = await _db.collection('users').doc(uid.toString()).get();
            if (userDoc.exists && userDoc.data() != null) {
              users.add(UserModel.fromMap(userDoc.data()!, uid.toString()));
            }
          } catch (_) {}
        }
      }

      users.sort((a, b) {
        final aFollowed = currentUserFollowing.contains(a.uid);
        final bFollowed = currentUserFollowing.contains(b.uid);
        if (aFollowed && !bFollowed) return -1;
        if (!aFollowed && bFollowed) return 1;
        return 0;
      });

      return users;
    });
  }

  Future<bool> isUserRegistered(String eventId, String userId) async {
    final doc = await _db.collection('events').doc(eventId).collection('participants').doc(userId).get();
    return doc.exists;
  }

  Stream<List<Event>> getRegisteredEventsStream(String userId) {
    return _db.collection('user_applications')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .asyncMap((snapshot) async {
          List<Event> events = [];
          for (var doc in snapshot.docs) {
            final eventId = doc.data()['eventId'];
            if (eventId != null) {
              final eventDoc = await _db.collection('events').doc(eventId).get();
              if (eventDoc.exists && eventDoc.data() != null) {
                events.add(Event.fromMap(eventDoc.data()!, eventDoc.id));
              }
            }
          }
          return events;
        });
  }

  Stream<List<Event>> getHostedEventsStream(String organizerId) {
    return _db.collection('events')
        .snapshots()
        .map((snapshot) {
          final events = <Event>[];
          for (final doc in snapshot.docs) {
            try {
              final event = Event.fromMap(doc.data(), doc.id);
              if (event.organizerId == organizerId || event.authorizedCoordinators.contains(organizerId)) {
                events.add(event);
              }
            } catch (e) {
              debugPrint('⚠️ Error parsing event: $e');
            }
          }
          return events;
        });
  }

  Stream<List<UserModel>> searchUsersStream(String query) {
    final lowerQuery = query.toLowerCase();
    // Fetch users and filter client-side for simplicity and broad matching
    return _db.collection('users').snapshots().map((snapshot) {
      final users = snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList();
      if (lowerQuery.isEmpty) return users;
      return users.where((u) => 
        u.username.toLowerCase().contains(lowerQuery) || 
        u.fullName.toLowerCase().contains(lowerQuery)
      ).toList();
    });
  }

  Future<List<String>> getFollowingUserIds(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).collection('following').get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }

  Future<List<UserModel>> getEventParticipantsProfiles(String eventId) async {
    final snapshot = await _db.collection('events').doc(eventId).collection('participants').get();
    final participantIds = snapshot.docs.map((doc) => doc.id).toList();
    if (participantIds.isEmpty) return [];

    // Fetch user profiles in batches of 10 constraints in whereIn
    List<UserModel> users = [];
    for (var i = 0; i < participantIds.length; i += 10) {
      final batchIds = participantIds.skip(i).take(10).toList();
      final usersSnapshot = await _db.collection('users').where(FieldPath.documentId, whereIn: batchIds).get();
      users.addAll(usersSnapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)));
    }
    return users;
  }

  // ── Review & Post System ──
  Future<void> submitReviewPost(Post post) async {
    // 1. Append the review to the event_reviews collection
    await _db.collection('event_reviews').doc(post.id).set({
      ...post.toMap(),
      'review_id': post.id,
    });
    // 2. Simultaneously create a structured record in the user_posts (Feed) schema
    await _db.collection('user_posts').doc(post.id).set(post.toMap());
    
    // Maintain recent_reviews for backward compatibility
    await _db.collection('recent_reviews').doc(post.id).set(post.toMap());
    
    notifyListeners();
  }

  Stream<List<Post>> getUserPostsStream(String uid) {
    return _db.collection('user_posts')
        .where('userId', isEqualTo: uid)
        .snapshots().map((snapshot) {
          final list = snapshot.docs.map((doc) => Post.fromMap(doc.data(), doc.id)).toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<Post>> getGlobalPostsStream() {
    return _db.collection('user_posts')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => Post.fromMap(doc.data(), doc.id)).toList());
  }

  // ── Connections (Follow System) ──
  Future<void> followUser(String currentUid, String targetUid) async {
    final batch = _db.batch();
    
    // Add to following
    batch.set(_db.collection('users').doc(currentUid).collection('following').doc(targetUid), {
      'timestamp': FieldValue.serverTimestamp(),
    });
    
    // Add to followers
    batch.set(_db.collection('users').doc(targetUid).collection('followers').doc(currentUid), {
      'timestamp': FieldValue.serverTimestamp(),
    });

    // Update counts
    batch.update(_db.collection('users').doc(currentUid), {'followingCount': FieldValue.increment(1)});
    batch.update(_db.collection('users').doc(targetUid), {'followersCount': FieldValue.increment(1)});
    
    await batch.commit();
  }

  Future<void> unfollowUser(String currentUid, String targetUid) async {
    final batch = _db.batch();
    
    // Remove from following
    batch.delete(_db.collection('users').doc(currentUid).collection('following').doc(targetUid));
    
    // Remove from followers
    batch.delete(_db.collection('users').doc(targetUid).collection('followers').doc(currentUid));

    // Update counts
    batch.update(_db.collection('users').doc(currentUid), {'followingCount': FieldValue.increment(-1)});
    batch.update(_db.collection('users').doc(targetUid), {'followersCount': FieldValue.increment(-1)});
    
    await batch.commit();
  }

  Stream<bool> isFollowingStream(String currentUid, String targetUid) {
    return _db.collection('users').doc(currentUid).collection('following').doc(targetUid).snapshots().map((doc) => doc.exists);
  }

  // ── Quiz Engine (Kahoot-style) ──

  Future<void> addQuizQuestion(String eventId, Map<String, dynamic> questionData) async {
    await _db.collection('events').doc(eventId).collection('quiz_questions').add(questionData);
  }

  Future<void> deleteQuizQuestion(String eventId, String questionId) async {
    await _db.collection('events').doc(eventId).collection('quiz_questions').doc(questionId).delete();
  }

  Stream<List<Map<String, dynamic>>> getQuizQuestionsStream(String eventId) {
    return _db.collection('events').doc(eventId).collection('quiz_questions')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList());
  }

  Future<void> submitQuizScore({
    required String eventId,
    required String odtuserId,
    required String userName,
    required int score,
    required int totalQuestions,
    required int timeTakenMs,
  }) async {
    await _db.collection('events').doc(eventId).collection('quiz_results').doc(odtuserId).set({
      'userId': odtuserId,
      'username': userName, // Note: required by user request as 'username'
      'userName': userName, // Keep for backward compat
      'score': score,
      'totalQuestions': totalQuestions,
      'timeTakenMs': timeTakenMs,
      'finishedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateUserXP(String uid, int additionalXp) async {
    await _db.collection('users').doc(uid).update({
      'totalExpPoints': FieldValue.increment(additionalXp),
    });
  }

  Future<bool> incrementAiRequestCounter(String uid) async {
    final userRef = _db.collection('users').doc(uid);
    final userDoc = await userRef.get();
    if (!userDoc.exists || userDoc.data() == null) {
      throw Exception("User not found");
    }
    
    final userData = userDoc.data()!;
    final isPro = userData['isPro'] == true;
    final isAdmin = userData['role'] == 'admin' || 
                    userData['username'] == 'superadmin' || 
                    userData['username'] == '@superadmin' || 
                    userData['isAdmin'] == true;
                    
    if (isAdmin) {
      await _db.collection('users').doc(uid).collection('ai_usage_logs').add({
        'timestamp': FieldValue.serverTimestamp(),
      });
      return true;
    }
    
    if (!isPro) {
      return false;
    }
    
    const limit = 10;
    
    final now = DateTime.now().toUtc();
    final startOfDay = DateTime.utc(now.year, now.month, now.day);
    
    final logsSnapshot = await _db.collection('users')
        .doc(uid)
        .collection('ai_usage_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .get();
    final count = logsSnapshot.docs.length;
    
    if (count >= limit) {
      return false;
    }
    
    final batch = _db.batch();
    batch.set(_db.collection('users').doc(uid).collection('ai_usage_logs').doc(), {
      'timestamp': FieldValue.serverTimestamp(),
    });
    batch.update(userRef, {
      'dailyAiRequestsCount': count + 1,
      'lastAiRequestDate': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return true;
  }

  Future<void> scrubUser(String uid) async {
    // Delete their user doc, which effectively bans them and kills their profile globally.
    await _db.collection('users').doc(uid).delete();
  }

  Stream<List<Map<String, dynamic>>> getQuizResultsStream(String eventId) {
    return _db.collection('events').doc(eventId).collection('quiz_results')
        .orderBy('score', descending: true)
        .limit(10)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList());
  }

  Stream<String> getGameStatusStream(String eventId) {
    return _db.collection('events').doc(eventId).snapshots().map((doc) {
      return doc.data()?['gameStatus'] ?? 'pending';
    });
  }

  Future<int> getQuizQuestionCount(String eventId) async {
    final snapshot = await _db.collection('events').doc(eventId).collection('quiz_questions').get();
    return snapshot.docs.length;
  }

  // ── Organizer Verification System ──

  Future<void> submitOrganizerRequest({
    required String userId,
    required String userName,
    required String purpose,
    required String experience,
    String verificationDocUrl = '',
  }) async {
    final batch = _db.batch();

    // Create request document
    final requestRef = _db.collection('organizer_requests').doc();
    batch.set(requestRef, {
      'userId': userId,
      'userName': userName,
      'purpose': purpose,
      'experience': experience,
      'verificationDoc': verificationDocUrl,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Update user status to pending
    batch.update(_db.collection('users').doc(userId), {
      'status': 'pending_organizer',
    });

    await batch.commit();
  }

  Stream<String> getOrganizerRequestStatus(String userId) {
    return _db.collection('organizer_requests')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return 'none';
      return snapshot.docs.first.data()['status'] ?? 'none';
    });
  }

  Future<void> approveOrganizerRequest(String requestId, String userId) async {
    final batch = _db.batch();
    batch.update(_db.collection('organizer_requests').doc(requestId), {
      'status': 'approved',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('users').doc(userId), {
      'status': 'organizer',
      'role': 'organizer',
      'isOrganizerApproved': true,
    });
    await batch.commit();
  }

  Future<void> rejectOrganizerRequest(String requestId) async {
    await _db.collection('organizer_requests').doc(requestId).update({
      'status': 'rejected',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> getPendingOrganizerRequests() {
    return _db.collection('organizer_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .asyncMap((snapshot) async {
      final List<Map<String, dynamic>> list = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final userId = data['userId'] as String?;
        UserModel? userProfile;
        if (userId != null) {
          userProfile = await getUserProfile(userId);
        }
        list.add({
          'id': doc.id,
          ...data,
          if (userProfile != null) 'userProfile': userProfile.toMap(),
        });
      }
      return list;
    });
  }

  Future<Organization?> getOrganization(String orgId) async {
    final doc = await _db.collection('organizations').doc(orgId).get();
    if (doc.exists && doc.data() != null) {
      return Organization.fromMap(doc.data()!, doc.id);
    }
    return null;
  }

  // ── Hubs ──
  Stream<List<Hub>> getHubsStream() {
    return _db.collection('hubs').orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Hub.fromMap(doc.data(), doc.id))
          .where((hub) => !hub.isPrivate)
          .toList();
    });
  }

  Stream<Hub?> getHubStream(String hubId) {
    return _db.collection('hubs').doc(hubId).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return Hub.fromMap(doc.data()!, doc.id);
      }
      return null;
    });
  }

  Future<Hub?> getHub(String hubId) async {
    final doc = await _db.collection('hubs').doc(hubId).get();
    if (doc.exists && doc.data() != null) {
      return Hub.fromMap(doc.data()!, doc.id);
    }
    // Fallback check for premium organization hubs
    final orgDoc = await _db.collection('organization_hubs').doc(hubId).get();
    if (orgDoc.exists && orgDoc.data() != null) {
      final data = orgDoc.data()!;
      return Hub(
        id: orgDoc.id,
        name: data['name'] ?? data['titleBranding'] ?? 'Org Hub',
        description: data['titleBranding'] ?? 'Premium Organization Hub',
        iconName: 'briefcase', // default icon for orgs
        category: 'Business & Startups',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getCheckedInAttendeesProfiles(String eventId) async {
    final attendeesSnapshot = await _db.collection('events').doc(eventId).collection('attendees').get();
    final List<Map<String, dynamic>> results = [];
    for (var doc in attendeesSnapshot.docs) {
      final data = doc.data();
      final userId = doc.id;
      final checkInTime = data['checkedInAt'] as Timestamp?;
      final formattedTime = checkInTime != null 
          ? checkInTime.toDate().toLocal().toString().split('.')[0]
          : 'Unknown';
      
      final userProfile = await getUserProfile(userId);
      final event = await getEventById(eventId);
      final xp = event?.expPoints ?? 50;

      results.add({
        'name': userProfile?.fullName ?? 'Unknown User',
        'email': userProfile?.email ?? 'N/A',
        'checkInTime': formattedTime,
        'xp': xp,
      });
    }
    return results;
  }

  Future<void> sendPushAnnouncement({
    required String eventId,
    required String title,
    required String body,
    required String regionId,
    required String senderId,
  }) async {
    final senderProfile = await getUserProfile(senderId);
    if (senderProfile != null) {
      final role = senderProfile.role.toLowerCase();
      if (role != 'organizer' && role != 'mentor' && role != 'admin') {
        throw Exception('Unauthorized: Only Mentors and Organizers can broadcast announcements.');
      }
    }

    final announcementRef = _db.collection('events').doc(eventId).collection('announcements').doc();
    final announcementId = announcementRef.id;

    final announcementData = {
      'id': announcementId,
      'title': title,
      'body': body,
      'eventId': eventId,
      'regionId': regionId,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': senderId,
    };

    await announcementRef.set(announcementData);

    // Collect all recipient user IDs (event participants + organization team members)
    final Set<String> recipientUids = {};

    // 1. Add all registered event participants
    final participantsSnapshot = await _db.collection('events').doc(eventId).collection('participants').get();
    for (var doc in participantsSnapshot.docs) {
      final uid = doc.data()['userId'] ?? doc.id;
      if (uid != null && uid.toString().isNotEmpty) {
        recipientUids.add(uid.toString());
      }
    }

    // 2. Add organization / workspace team members
    final eventDoc = await _db.collection('events').doc(eventId).get();
    if (eventDoc.exists && eventDoc.data() != null) {
      final orgId = eventDoc.data()?['organizationId'] ?? eventDoc.data()?['organizerId'];
      if (orgId != null && orgId.toString().isNotEmpty) {
        final orgDoc = await _db.collection('organizations').doc(orgId.toString()).get();
        if (orgDoc.exists && orgDoc.data() != null) {
          final teamMembers = Map<String, dynamic>.from(orgDoc.data()?['team_members'] ?? orgDoc.data()?['teamMembers'] ?? {});
          final reps = List<String>.from(orgDoc.data()?['representatives'] ?? []);
          recipientUids.addAll(teamMembers.keys);
          recipientUids.addAll(reps);
        }
      }
    }

    // Write notifications for all recipient users
    final batch = _db.batch();
    for (var userId in recipientUids) {
      final notifRef = _db.collection('users').doc(userId).collection('notifications').doc();
      final notifData = {
        'id': notifRef.id,
        'title': title,
        'body': body,
        'eventId': eventId,
        'regionId': regionId,
        'createdAt': FieldValue.serverTimestamp(),
        'type': 'announcement',
        'read': false,
      };
      batch.set(notifRef, notifData);

      // Also append to global notifications collection for observer triggers
      final globalNotifRef = _db.collection('notifications').doc(notifRef.id);
      batch.set(globalNotifRef, {
        ...notifData,
        'targetUserId': userId,
      });
    }

    await batch.commit();
  }

  Future<void> createHub(Hub hub) async {
    await _db.collection('hubs').doc(hub.id).set(hub.toMap());
  }

  Future<void> seedHubs() async {
    final hubs = [
      Hub(id: 'aerospace', name: 'Aerospace', description: 'Explore aerospace engineering, rockets, and aviation.', iconName: 'rocket', category: 'Education & Science', createdAt: DateTime.now()),
      Hub(id: 'cp', name: 'Competitive Programming', description: 'Algorithms, data structures, and coding competitions.', iconName: 'code', category: 'IT & Technology', createdAt: DateTime.now()),
      Hub(id: 'physics', name: 'Physics', description: 'Quantum mechanics, astrophysics, and theoretical laws.', iconName: 'atom', category: 'Education & Science', createdAt: DateTime.now()),
      Hub(id: 'mechanical', name: 'Mechanical', description: 'Robotics, machinery, and mechanical engineering.', iconName: 'wrench', category: 'IT & Technology', createdAt: DateTime.now()),
      Hub(id: 'business', name: 'Business', description: 'Entrepreneurs, startups, and product management.', iconName: 'briefcase', category: 'Business & Startups', createdAt: DateTime.now()),
      Hub(id: 'arts', name: 'Arts', description: 'Design, painting, digital art, and creativity.', iconName: 'palette', category: 'Art & Culture', createdAt: DateTime.now()),
      Hub(id: 'language', name: 'Language', description: 'Linguistics, translation, and language exchange.', iconName: 'languages', category: 'Education & Science', createdAt: DateTime.now()),
      Hub(id: 'sports', name: 'Sports', description: 'Athletics, fitness, and sports science.', iconName: 'activity', category: 'Sport & Health', createdAt: DateTime.now()),
      Hub(id: 'tech', name: 'Tech', description: 'Software engineering, AI, and IT.', iconName: 'cpu', category: 'IT & Technology', createdAt: DateTime.now()),
    ];
    final batch = _db.batch();
    for (var hub in hubs) {
      batch.set(_db.collection('hubs').doc(hub.id), hub.toMap());
    }
    await batch.commit();
  }

  Future<List<Map<String, dynamic>>> getParticipantAnswers(String eventId) async {
    final participantsSnapshot = await _db.collection('events').doc(eventId).collection('participants').where('status', isEqualTo: 'registered').get();
    List<Map<String, dynamic>> results = [];
    for (var doc in participantsSnapshot.docs) {
      final data = doc.data();
      final userId = data['userId'] as String;
      final answers = data['answers'] as Map<String, dynamic>? ?? {};
      
      final userProfile = await getUserProfile(userId);
      results.add({
        'userId': userId,
        'userName': userProfile?.fullName ?? 'Unknown',
        'userAvatar': userProfile?.profileImageUrl ?? '',
        'answers': answers,
      });
    }
    return results;
  }

  Stream<List<HubPost>> getHubFeedStream(String hubId) {
    return _db.collection('hubs').doc(hubId).collection('feed')
        .orderBy('createdAt', descending: false)
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => HubPost.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> submitHubPost(String hubId, HubPost post) async {
    await _db.collection('hubs').doc(hubId).collection('feed').doc(post.id).set(post.toMap());
  }

  Future<void> updateHubPost(String hubId, String postId, String newText) async {
    await _db.collection('hubs').doc(hubId).collection('feed').doc(postId).update({
      'text': newText,
      'isEdited': true,
      'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteHubPost(String hubId, String postId) async {
    await _db.collection('hubs').doc(hubId).collection('feed').doc(postId).delete();
  }

  Future<void> toggleHubPostReaction(String hubId, String postId, String emoji, String userId, {bool isPremium = false}) async {
    final docRef = _db.collection('hubs').doc(hubId).collection('feed').doc(postId);
    
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;
      
      final data = snapshot.data() as Map<String, dynamic>;
      final rawReactions = data['reactions'] ?? {};
      final parsedReactions = <String, List<String>>{};
      
      if (rawReactions is Map) {
        rawReactions.forEach((key, value) {
          if (value is List) {
            parsedReactions[key.toString()] = value.map((e) => e.toString()).toList();
          }
        });
      }
      
      final maxReactions = isPremium ? 3 : 1;
      
      // Count current user reactions
      int currentUserReactionCount = 0;
      final currentEmojis = <String>[];
      parsedReactions.forEach((key, users) {
        if (users.contains(userId)) {
          currentUserReactionCount++;
          currentEmojis.add(key);
        }
      });
      
      final isCurrentlyReactedWithEmoji = currentEmojis.contains(emoji);
      
      if (isCurrentlyReactedWithEmoji) {
        // Remove it
        parsedReactions[emoji]!.remove(userId);
        if (parsedReactions[emoji]!.isEmpty) {
          parsedReactions.remove(emoji);
        }
      } else {
        // Adding a new reaction
        if (currentUserReactionCount >= maxReactions) {
          // Remove the oldest/first reaction to make space
          final emojiToRemove = currentEmojis.first;
          parsedReactions[emojiToRemove]!.remove(userId);
          if (parsedReactions[emojiToRemove]!.isEmpty) {
            parsedReactions.remove(emojiToRemove);
          }
        }
        // Add new reaction
        final userList = parsedReactions[emoji] ?? [];
        userList.add(userId);
        parsedReactions[emoji] = userList;
      }
      
      transaction.update(docRef, {'reactions': parsedReactions});
    });
  }

  Stream<List<HubResource>> getHubResourcesStream(String hubId) {
    return _db.collection('hubs').doc(hubId).collection('resources')
        .orderBy('createdAt', descending: true)
        .snapshots().map((snapshot) => snapshot.docs.map((doc) => HubResource.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> addHubResource(String hubId, HubResource resource) async {
    await _db.collection('hubs').doc(hubId).collection('resources').doc(resource.id).set(resource.toMap());
  }

  Future<void> findHub(String userId, String hubId) async {
    final userRef = _db.collection('users').doc(userId);
    final doc = await userRef.get();
    if (!doc.exists || doc.data() == null) return;
    final data = doc.data()!;
    final List<dynamic> foundHubs = data['foundHubs'] ?? [];
    if (foundHubs.contains(hubId)) return;

    final logDoc = await _db.collection('users').doc(userId).collection('xp_history').doc('first_hub_find').get();
    final alreadyEarnedFirst = logDoc.exists || data['hasEarnedFirstHubFindXp'] == true;

    int xpToAward = 0;
    final batch = _db.batch();
    
    if (!alreadyEarnedFirst) {
      xpToAward = 20;
      batch.set(_db.collection('users').doc(userId).collection('xp_history').doc('first_hub_find'), {
        'earnedAt': FieldValue.serverTimestamp(),
        'xp': xpToAward,
        'hubId': hubId,
      });
    }

    batch.update(userRef, {
      'foundHubs': FieldValue.arrayUnion([hubId]),
      if (xpToAward > 0) 'totalExpPoints': FieldValue.increment(xpToAward),
      if (xpToAward > 0) 'hasEarnedFirstHubFindXp': true,
    });

    await batch.commit();
  }

  Future<void> joinHub(String userId, String hubId) async {
    final userRef = _db.collection('users').doc(userId);
    final doc = await userRef.get();
    if (!doc.exists || doc.data() == null) return;
    final data = doc.data()!;
    final List<dynamic> joinedHubs = data['joinedHubs'] ?? [];
    if (joinedHubs.contains(hubId)) return;

    final logDoc = await _db.collection('users').doc(userId).collection('xp_history').doc('join_hub').get();
    final alreadyEarnedJoin = logDoc.exists || data['hasEarnedJoinHubXp'] == true;

    int xpToAward = 0;
    final batch = _db.batch();

    if (!alreadyEarnedJoin) {
      xpToAward = 10;
      batch.set(_db.collection('users').doc(userId).collection('xp_history').doc('join_hub'), {
        'earnedAt': FieldValue.serverTimestamp(),
        'xp': xpToAward,
        'hubId': hubId,
      });
    }

    batch.update(userRef, {
      'joinedHubs': FieldValue.arrayUnion([hubId]),
      if (xpToAward > 0) 'totalExpPoints': FieldValue.increment(xpToAward),
      if (xpToAward > 0) 'hasEarnedJoinHubXp': true,
    });

    await batch.commit();
  }

  Future<int> awardProfileCompleteXp(String userId) async {
    final userRef = _db.collection('users').doc(userId);
    final doc = await userRef.get();
    if (!doc.exists || doc.data() == null) return 0;
    final data = doc.data()!;
    
    final logDoc = await _db.collection('users').doc(userId).collection('xp_history').doc('complete_profile').get();
    final alreadyEarned = logDoc.exists || 
                          data['profileCompletedXP'] == true || 
                          data['hasEarnedProfileXp'] == true;
                          
    if (alreadyEarned) {
      return 0;
    }
    
    final batch = _db.batch();
    batch.set(_db.collection('users').doc(userId).collection('xp_history').doc('complete_profile'), {
      'earnedAt': FieldValue.serverTimestamp(),
      'xp': 50,
    });
    
    batch.update(userRef, {
      'profileCompletedXP': true,
      'hasEarnedProfileXp': true,
      'totalExpPoints': FieldValue.increment(50),
    });
    
    await batch.commit();
    return 50;
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final query = email.trim().toLowerCase();
    final snapshot = await _db.collection('users').where('email', isEqualTo: query).limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      return UserModel.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
    }
    return null;
  }

  Future<UserModel?> getUserByUsername(String username) async {
    var query = username.trim();
    if (query.startsWith('@')) {
      query = query.substring(1);
    }
    final snapshot = await _db.collection('users').where('username', isEqualTo: query).limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      return UserModel.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
    }
    return null;
  }

  Future<void> addTeamMember(String orgId, String userUid, String role, String regionId) async {
    final orgRef = _db.collection('organizations').doc(orgId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(orgRef);
      if (!doc.exists) return;
      final data = doc.data()!;
      final teamMembers = Map<String, dynamic>.from(data['team_members'] ?? data['teamMembers'] ?? {});
      final teamRegions = Map<String, dynamic>.from(data['team_regions'] ?? data['teamRegions'] ?? {});
      final representatives = List<String>.from(data['representatives'] ?? []);

      teamMembers[userUid] = role.toLowerCase();
      teamRegions[userUid] = regionId;
      if (!representatives.contains(userUid)) {
        representatives.add(userUid);
      }

      transaction.update(orgRef, {
        'team_members': teamMembers,
        'team_regions': teamRegions,
        'representatives': representatives,
      });
    });
  }

  Future<void> removeTeamMember(String orgId, String userUid) async {
    final orgRef = _db.collection('organizations').doc(orgId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(orgRef);
      if (!doc.exists) return;
      final data = doc.data()!;
      final teamMembers = Map<String, dynamic>.from(data['team_members'] ?? data['teamMembers'] ?? {});
      final teamRegions = Map<String, dynamic>.from(data['team_regions'] ?? data['teamRegions'] ?? {});
      final representatives = List<String>.from(data['representatives'] ?? []);

      teamMembers.remove(userUid);
      teamRegions.remove(userUid);
      representatives.remove(userUid);

      transaction.update(orgRef, {
        'team_members': teamMembers,
        'team_regions': teamRegions,
        'representatives': representatives,
      });
    });
  }

  Future<void> voteHubPoll({required String hubId, required String postId, required int optionIndex, required String userId}) async {
    final postRef = _db.collection('hubs').doc(hubId).collection('feed').doc(postId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(postRef);
      if (!doc.exists) return;
      final data = doc.data()!;
      final pollVotes = Map<String, dynamic>.from(data['pollVotes'] ?? {});
      
      final newPollVotes = <String, List<dynamic>>{};
      pollVotes.forEach((key, value) {
        if (value is List) {
           newPollVotes[key] = List<dynamic>.from(value);
        }
      });

      bool hasVotedAtAll = false;
      for (var users in newPollVotes.values) {
        if (users.contains(userId)) {
          hasVotedAtAll = true;
          break;
        }
      }

      // If user has already voted, do not allow changing or retracting
      if (hasVotedAtAll) return;

      final optionKey = optionIndex.toString();
      if (!newPollVotes.containsKey(optionKey)) {
        newPollVotes[optionKey] = [];
      }
      newPollVotes[optionKey]!.add(userId);

      transaction.update(postRef, {'pollVotes': newPollVotes});
    });
  }

  Stream<List<UserModel>> getHubLeaderboardStream(String hubId, {int limit = 50}) {
    final cleanId = hubId.trim().toLowerCase();
    return _db
        .collection('users')
        .snapshots()
        .map((snapshot) {
          final allUsers = snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data(), doc.id))
              .toList();

          // 1. Filter users who have joined or discovered this hub
          final joinedUsers = allUsers.where((user) {
            final joined = user.joinedHubs.map((e) => e.trim().toLowerCase()).toList();
            final found = user.foundHubs.map((e) => e.trim().toLowerCase()).toList();
            return joined.contains(cleanId) || found.contains(cleanId);
          }).toList();

          if (joinedUsers.isNotEmpty) {
            joinedUsers.sort((a, b) => b.totalExpPoints.compareTo(a.totalExpPoints));
            return joinedUsers.take(limit).toList();
          }

          // 2. Fallback: If no users joined this hub specifically, return all app users sorted by totalExpPoints
          allUsers.sort((a, b) => b.totalExpPoints.compareTo(a.totalExpPoints));
          return allUsers.take(limit).toList();
        });
  }

  Future<void> updateHubAdmin(String hubId, String userId, List<String> permissions) async {
    final docRef = _db.collection('hubs').doc(hubId);
    if (permissions.isEmpty) {
      // Remove admin
      await docRef.update({
        'localAdmins.$userId': FieldValue.delete(),
      });
    } else {
      // Add/Update admin
      await docRef.update({
        'localAdmins.$userId': permissions,
      });
    }
  }

  Future<void> updateHub(String hubId, Map<String, dynamic> data) async {
    await _db.collection('hubs').doc(hubId).update(data);
    notifyListeners();
  }

  Future<void> deleteHub(String hubId) async {
    await _db.collection('hubs').doc(hubId).delete();
    notifyListeners();
  }


  Stream<List<UserModel>> getTopUsersByXP({int limit = 20}) {
    return _db
        .collection('users')
        .orderBy('totalExpPoints', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }
}
