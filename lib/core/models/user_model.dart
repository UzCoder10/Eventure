import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String role; // 'participant' or 'organizer' or 'admin'
  final List<String> interests;
  final int eventsAttended;
  final int eventsOrganized;
  final int totalExpPoints;
  final String bio;
  final int followersCount;
  final int followingCount;
  final String profileImageUrl;
  final String socialLink;
  final List<String> topSkills;
  final String username;
  final String phoneNumber;
  final String userCategory;
  final String fieldOfStudy;
  final bool hasCompletedOnboarding;
  final String linkedIn;
  final String gitHub;
  final String telegram;
  final String telegramChannel;
  final String instagram;
  final String status;
  final bool isOrganizerApproved;
  final List<String> foundHubs;
  final List<String> joinedHubs;
  final bool profileCompletedXP;
  final bool hasEarnedProfileXp;
  final bool hasEarnedFirstHubFindXp;
  final bool hasEarnedJoinHubXp;
  
  // Telegram-style Achievements & Status
  final List<String> achievementImages;
  final String achievementDescription;
  final String activeStatus;
  
  // Premium & Limit features
  final bool isPro;
  final bool isManualPro;
  final bool isAdmin;
  final int dailyAiRequestsCount;
  final DateTime? lastAiRequestDate;

  // Premium Profile Suite
  final bool hideCertificatesFromPublic;
  final String stickerBadgeToken; // e.g. 'verified', 'star', 'crown', 'fire', 'diamond'
  final List<String> aiRegions;

  UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.role = 'participant',
    this.interests = const [],
    this.eventsAttended = 0,
    this.eventsOrganized = 0,
    this.totalExpPoints = 0,
    this.bio = '',
    this.followersCount = 0,
    this.followingCount = 0,
    this.profileImageUrl = '',
    this.socialLink = '',
    this.topSkills = const [],
    required this.username,
    this.phoneNumber = '',
    this.userCategory = '',
    this.fieldOfStudy = '',
    this.hasCompletedOnboarding = false,
    this.linkedIn = '',
    this.gitHub = '',
    this.telegram = '',
    this.telegramChannel = '',
    this.instagram = '',
    this.status = 'user',
    this.isOrganizerApproved = false,
    this.foundHubs = const [],
    this.joinedHubs = const [],
    this.profileCompletedXP = false,
    this.hasEarnedProfileXp = false,
    this.hasEarnedFirstHubFindXp = false,
    this.hasEarnedJoinHubXp = false,
    this.isPro = false,
    this.isManualPro = false,
    this.isAdmin = false,
    this.dailyAiRequestsCount = 0,
    this.lastAiRequestDate,
    this.hideCertificatesFromPublic = false,
    this.stickerBadgeToken = 'verified',
    this.aiRegions = const [],
    this.achievementImages = const [],
    this.achievementDescription = '',
    this.activeStatus = '',
  });

  static const bool isBetaFreeStaging = false;
  
  bool get canAccessAI => isPro || isAdminBypass;
  bool get isUserPremiumOrUnlocked => isPremium || isAdminBypass || isManualPro;

  bool get isAdminBypass => 
      isAdmin || 
      role == 'admin' || 
      username.trim().toLowerCase() == 'superadmin' || 
      username.trim().toLowerCase() == '@superadmin';

  bool get isPremium => isPro;
  bool get isOrganizer => role == 'organizer';
  bool get isParticipant => role == 'participant';

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    DateTime? parsedLastAiRequest;
    final lastAiVal = map['lastAiRequestDate'];
    if (lastAiVal is Timestamp) {
      parsedLastAiRequest = lastAiVal.toDate();
    } else if (lastAiVal is String) {
      parsedLastAiRequest = DateTime.tryParse(lastAiVal);
    }

    List<String> parseStringList(dynamic val) {
      if (val is List) {
        return val.map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
      }
      return [];
    }

    int parseInt(dynamic val) {
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val) ?? 0;
      return 0;
    }

    return UserModel(
      uid: uid,
      fullName: map['fullName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: map['role']?.toString() ?? 'participant',
      interests: parseStringList(map['interests']),
      eventsAttended: parseInt(map['eventsAttended']),
      eventsOrganized: parseInt(map['eventsOrganized']),
      totalExpPoints: parseInt(map['totalExpPoints']),
      bio: map['bio']?.toString() ?? '',
      followersCount: parseInt(map['followersCount']),
      followingCount: parseInt(map['followingCount']),
      profileImageUrl: map['profileImageUrl']?.toString() ?? '',
      socialLink: map['socialLink']?.toString() ?? '',
      topSkills: parseStringList(map['topSkills']),
      username: map['username']?.toString() ?? '',
      phoneNumber: map['phoneNumber']?.toString() ?? '',
      userCategory: map['userCategory']?.toString() ?? '',
      fieldOfStudy: map['fieldOfStudy']?.toString() ?? '',
      hasCompletedOnboarding: map['hasCompletedOnboarding'] == true,
      linkedIn: map['linkedIn']?.toString() ?? '',
      gitHub: map['gitHub']?.toString() ?? '',
      telegram: map['telegram']?.toString() ?? '',
      telegramChannel: map['telegramChannel']?.toString() ?? map['telegram_channel']?.toString() ?? '',
      instagram: map['instagram']?.toString() ?? '',
      status: map['status']?.toString() ?? 'user',
      isOrganizerApproved: map['isOrganizerApproved'] == true,
      foundHubs: parseStringList(map['foundHubs']),
      joinedHubs: parseStringList(map['joinedHubs']),
      profileCompletedXP: map['profileCompletedXP'] == true,
      hasEarnedProfileXp: map['hasEarnedProfileXp'] == true,
      hasEarnedFirstHubFindXp: map['hasEarnedFirstHubFindXp'] == true,
      hasEarnedJoinHubXp: map['hasEarnedJoinHubXp'] == true,
      isPro: map['isPro'] == true,
      isManualPro: map['isManualPro'] == true,
      isAdmin: map['isAdmin'] == true || map['role'] == 'admin',
      dailyAiRequestsCount: parseInt(map['dailyAiRequestsCount']),
      lastAiRequestDate: parsedLastAiRequest,
      hideCertificatesFromPublic: map['hideCertificatesFromPublic'] == true,
      stickerBadgeToken: map['stickerBadgeToken']?.toString() ?? 'verified',
      aiRegions: parseStringList(map['aiRegions']),
      achievementImages: parseStringList(map['achievementImages'] ?? map['achievement_images']),
      achievementDescription: map['achievementDescription']?.toString() ?? map['achievement_description']?.toString() ?? '',
      activeStatus: map['activeStatus']?.toString() ?? map['active_status']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'role': role,
      'interests': interests,
      'eventsAttended': eventsAttended,
      'eventsOrganized': eventsOrganized,
      'totalExpPoints': totalExpPoints,
      'bio': bio,
      'followersCount': followersCount,
      'followingCount': followingCount,
      'profileImageUrl': profileImageUrl,
      'socialLink': socialLink,
      'topSkills': topSkills,
      'username': username,
      'phoneNumber': phoneNumber,
      'userCategory': userCategory,
      'fieldOfStudy': fieldOfStudy,
      'hasCompletedOnboarding': hasCompletedOnboarding,
      'linkedIn': linkedIn,
      'gitHub': gitHub,
      'telegram': telegram,
      'telegramChannel': telegramChannel,
      'instagram': instagram,
      'status': status,
      'isOrganizerApproved': isOrganizerApproved,
      'foundHubs': foundHubs,
      'joinedHubs': joinedHubs,
      'profileCompletedXP': profileCompletedXP,
      'hasEarnedProfileXp': hasEarnedProfileXp,
      'hasEarnedFirstHubFindXp': hasEarnedFirstHubFindXp,
      'hasEarnedJoinHubXp': hasEarnedJoinHubXp,
      'isPro': isPro,
      'isManualPro': isManualPro,
      'isAdmin': isAdmin,
      'dailyAiRequestsCount': dailyAiRequestsCount,
      'lastAiRequestDate': lastAiRequestDate != null ? Timestamp.fromDate(lastAiRequestDate!) : null,
      'hideCertificatesFromPublic': hideCertificatesFromPublic,
      'stickerBadgeToken': stickerBadgeToken,
      'aiRegions': aiRegions,
      'achievementImages': achievementImages,
      'achievementDescription': achievementDescription,
      'activeStatus': activeStatus,
    };
  }
}
