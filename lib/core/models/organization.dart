import 'package:cloud_firestore/cloud_firestore.dart';

class Organization {
  final String id;
  final String ownerUid;
  final String orgName;
  final String logoUrl;
  final List<String> representatives;
  final DateTime createdAt;

  // Level 1, 2, 3, 4 Hierarchical Structures
  final Map<String, String> regionalCoordinators; // regionId -> userUid
  final Map<String, String> districtCoordinators; // districtId -> userUid
  final Map<String, String> teamMembers;          // userUid -> role ('mentor', 'judge', 'organizer', 'volunteer')
  final Map<String, String> teamRegions;          // userUid -> regionId

  Organization({
    required this.id,
    required this.ownerUid,
    required this.orgName,
    this.logoUrl = '',
    required this.representatives,
    required this.createdAt,
    this.regionalCoordinators = const {},
    this.districtCoordinators = const {},
    this.teamMembers = const {},
    this.teamRegions = const {},
  });

  // Backward compatible getters
  String get ownerId => ownerUid;
  String get name => orgName;

  bool isNationalOwner(String userId) => ownerUid == userId;
  bool isRegionalCoordinator(String userId, String regionId) => regionalCoordinators[regionId] == userId;
  bool isDistrictCoordinator(String userId, String districtId) => districtCoordinators[districtId] == userId;
  String? getTeamMemberRole(String userId) => teamMembers[userId];

  factory Organization.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedCreatedAt;
    final createdVal = map['createdAt'];
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is String) {
      parsedCreatedAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final regionalRaw = map['regional_coordinators'] ?? map['regionalCoordinators'] ?? {};
    final Map<String, String> regionalMap = {};
    if (regionalRaw is Map) {
      regionalRaw.forEach((k, v) => regionalMap[k.toString()] = v.toString());
    }

    final districtRaw = map['district_coordinators'] ?? map['districtCoordinators'] ?? {};
    final Map<String, String> districtMap = {};
    if (districtRaw is Map) {
      districtRaw.forEach((k, v) => districtMap[k.toString()] = v.toString());
    }

    final teamRaw = map['team_members'] ?? map['teamMembers'] ?? {};
    final Map<String, String> teamMap = {};
    if (teamRaw is Map) {
      teamRaw.forEach((k, v) => teamMap[k.toString()] = v.toString());
    }

    final regionsRaw = map['team_regions'] ?? map['teamRegions'] ?? {};
    final Map<String, String> regionsMap = {};
    if (regionsRaw is Map) {
      regionsRaw.forEach((k, v) => regionsMap[k.toString()] = v.toString());
    }

    return Organization(
      id: id,
      ownerUid: map['owner_uid'] ?? map['ownerId'] ?? '',
      orgName: map['org_name'] ?? map['name'] ?? '',
      logoUrl: map['logo_url'] ?? map['logoUrl'] ?? '',
      representatives: List<String>.from(map['representatives'] ?? []),
      createdAt: parsedCreatedAt,
      regionalCoordinators: regionalMap,
      districtCoordinators: districtMap,
      teamMembers: teamMap,
      teamRegions: regionsMap,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'owner_uid': ownerUid,
      'ownerId': ownerUid,
      'org_name': orgName,
      'name': orgName,
      'logo_url': logoUrl,
      'logoUrl': logoUrl,
      'representatives': representatives,
      'createdAt': createdAt,
      'regional_coordinators': regionalCoordinators,
      'district_coordinators': districtCoordinators,
      'team_members': teamMembers,
      'team_regions': teamRegions,
    };
  }
}
