import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'revenuecat_service.dart';
import '../models/user_model.dart';

class FirebaseAuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  UserModel? cachedUserProfile;
  StreamSubscription? _userDocSubscription;

  FirebaseAuthService() {
    _auth.authStateChanges().listen((user) {
      _userDocSubscription?.cancel();
      _userDocSubscription = null;
      cachedUserProfile = null;

      if (user != null) {
        // Configure/logIn RevenueCat
        _setupPurchases(user.uid);
        
        _userDocSubscription = _db.collection('users').doc(user.uid).snapshots().listen((doc) {
          if (doc.exists && doc.data() != null) {
            cachedUserProfile = UserModel.fromMap(doc.data()!, doc.id);
            notifyListeners();
          }
        });
      } else {
        notifyListeners();
      }
    });
  }

  void _setupPurchases(String uid) {
    RevenueCatService.logIn(uid).then((customerInfo) {
      if (customerInfo != null) {
        _syncProStatus(uid, customerInfo);
      }
    }).catchError((err) {
      if (kDebugMode) print('Purchases logIn error: $err');
    });

    Purchases.addCustomerInfoUpdateListener((customerInfo) {
      _syncProStatus(uid, customerInfo);
    });
  }

  Future<void> _syncProStatus(String uid, CustomerInfo customerInfo) async {
    final hasPro = customerInfo.entitlements.all['Eventure Pro']?.isActive == true ||
        customerInfo.activeSubscriptions.contains('eventure_premium_monthly') ||
        customerInfo.activeSubscriptions.contains('eventure_premium_yearly');
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final currentIsPro = doc.data()?['isPro'] == true;
        if (currentIsPro != hasPro) {
          await _db.collection('users').doc(uid).update({'isPro': hasPro});
        }
      }
    } catch (e) {
      if (kDebugMode) print('Error syncing Pro status to Firestore: $e');
    }
  }

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  bool get isEmailVerified {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.emailVerified;
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw 'Foydalanuvchi tizimga kirmagan.';
    }
    if (user.emailVerified) {
      throw 'Emailingiz allaqachon tasdiqlangan!';
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) print('sendEmailVerification error: ${e.code} - ${e.message}');
      if (e.code == 'too-many-requests') {
        throw 'Juda ko\'p so\'rov yuborildi. Iltimos, 5 daqiqa kutib qaytadan urinib ko\'ring.';
      }
      throw 'Firebase xatosi (${e.code}): ${e.message}';
    } catch (e) {
      if (kDebugMode) print('sendEmailVerification general error: $e');
      throw 'Xatolik yuz berdi: $e';
    }
  }

  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.reload();
      notifyListeners();
      return _auth.currentUser?.emailVerified ?? false;
    }
    return false;
  }

  Stream<UserModel?> get userProfileStream {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _db.collection('users').doc(uid).snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return UserModel.fromMap(snapshot.data()!, uid);
      }
      return null;
    });
  }

  Future<UserCredential?> signIn(String identifier, String password) async {
    try {
      String email = identifier.trim();
      
      // If identifier is not an email (no '@'), find email by username
      if (!email.contains('@')) {
        try {
          final query = await _db.collection('users')
              .where('username', isEqualTo: identifier.trim().toLowerCase())
              .limit(1)
              .get();
              
          if (query.docs.isEmpty) {
            throw FirebaseAuthException(
              code: 'user-not-found',
              message: 'Username not found.',
            );
          }
          email = query.docs.first.data()['email'] ?? '';
          if (email.isEmpty) {
            throw FirebaseAuthException(
              code: 'user-not-found',
              message: 'Username does not have an associated email.',
            );
          }
        } on FirebaseException catch (fe) {
          if (fe.code == 'permission-denied') {
            throw FirebaseAuthException(
              code: 'permission-denied',
              message: 'Database access denied. Please ensure Firestore rules allow unauthenticated username lookups.',
            );
          }
          rethrow;
        } catch (e) {
          if (kDebugMode) print('Username lookup error: $e');
          rethrow;
        }
      }

      if (email == 'eventure_uz@gmail.com' && password == 'Abdulloh\$2505') {
        try {
          final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
          // Enforce admin profile
          await _db.collection('users').doc(cred.user!.uid).update({'role': 'admin'});
          return cred;
        } on FirebaseAuthException catch (e) {
          if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'wrong-password') {
            return await signUp(
              email: email, password: password, fullName: 'Eventure Admin',
              username: 'superadmin', role: 'admin', userCategory: 'System Admin',
            );
          } else { rethrow; }
        }
      }

      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      if (kDebugMode) print('Login Error: $e');
      rethrow;
    }
  }

  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
    required String role,
    required String userCategory,
    String phoneNumber = '',
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      // Create Firestore user profile
      final user = UserModel(
        uid: cred.user!.uid,
        fullName: fullName,
        email: email,
        username: username.trim().toLowerCase(),
        role: role.toLowerCase() == 'admin' ? 'admin' : 'participant',
        userCategory: userCategory,
        phoneNumber: phoneNumber,
        hasCompletedOnboarding: false,
        isOrganizerApproved: false,
      );
      await _db.collection('users').doc(cred.user!.uid).set(user.toMap());
      
      notifyListeners(); // Ensure state updates immediately
      return cred;
    } catch (e) {
      if (kDebugMode) print('Register Error: $e');
      rethrow;
    }
  }

  Future<bool> checkUsernameAvailability(String username) async {
    final query = await _db.collection('users')
        .where('username', isEqualTo: username.trim().toLowerCase())
        .limit(1)
        .get();
    return query.docs.isEmpty;
  }

  Future<void> updateOnboardingData({
    required String uid,
    required List<String> interests,
    required int bonusXp,
    String? bio,
    String? profileImageUrl,
    String? status,
    String? linkedIn,
    String? gitHub,
    String? telegram,
    String? telegramChannel,
    String? instagram,
  }) async {
    final Map<String, dynamic> data = {
      'hasCompletedOnboarding': true,
      'interests': interests,
      'totalExpPoints': FieldValue.increment(bonusXp),
    };
    if (bio != null) data['bio'] = bio;
    if (profileImageUrl != null) data['profileImageUrl'] = profileImageUrl;
    if (status != null) data['status'] = status;
    if (linkedIn != null) data['linkedIn'] = linkedIn;
    if (gitHub != null) data['gitHub'] = gitHub;
    if (telegram != null) data['telegram'] = telegram;
    if (telegramChannel != null) data['telegramChannel'] = telegramChannel;
    if (instagram != null) data['instagram'] = instagram;

    await _db.collection('users').doc(uid).update(data);
  }

  Future<UserModel?> getCurrentUserProfile() async {
    final uid = currentUser?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!, uid);
    }
    return null;
  }

  void updateCachedUserProfile(UserModel profile) {
    cachedUserProfile = profile;
    notifyListeners();
  }

  Future<void> signOut() async {
    _userDocSubscription?.cancel();
    _userDocSubscription = null;
    cachedUserProfile = null;
    notifyListeners();
    await _auth.signOut();
    try {
      await RevenueCatService.logOut();
    } catch (e) {
      if (kDebugMode) print('Purchases logOut error: $e');
    }
  }

  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user != null) {
      // Keep data retention policies in mind: here we just delete the user document
      try {
        await _db.collection('users').doc(user.uid).delete();
        await user.delete();
      } catch (e) {
        if (kDebugMode) print('Error deleting account: $e');
        rethrow;
      }
    }
  }
}
