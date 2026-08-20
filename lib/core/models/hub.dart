import 'package:cloud_firestore/cloud_firestore.dart';

class Hub {
  final String id;
  final String name;
  final String description;
  final String iconName;
  final String category;
  final int membersCount;
  final DateTime createdAt;
  final bool isPrivate;
  final bool isVIP;
  final int requiredXP;
  final String workspaceId;
  final String avatarUrl;
  final String ownerId;
  final Map<String, List<String>> localAdmins;

  Hub({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.category,
    this.membersCount = 0,
    required this.createdAt,
    this.isPrivate = false,
    this.isVIP = false,
    this.requiredXP = 0,
    this.workspaceId = '',
    this.avatarUrl = '',
    this.ownerId = '',
    this.localAdmins = const {},
  });

  factory Hub.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedCreatedAt;
    final createdVal = map['createdAt'];
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is String) {
      parsedCreatedAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }
    
    final rawAdmins = map['localAdmins'] ?? {};
    final parsedAdmins = <String, List<String>>{};
    if (rawAdmins is Map) {
      rawAdmins.forEach((key, value) {
        if (value is List) {
          parsedAdmins[key.toString()] = value.map((e) => e.toString()).toList();
        }
      });
    }

    return Hub(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      iconName: map['iconName'] ?? 'layout',
      category: map['category'] ?? '',
      membersCount: map['membersCount'] ?? 0,
      createdAt: parsedCreatedAt,
      isPrivate: map['isPrivate'] ?? map['is_private'] ?? false,
      isVIP: map['isVIP'] ?? map['is_vip'] ?? false,
      requiredXP: map['requiredXP'] ?? map['required_xp'] ?? 0,
      workspaceId: map['workspaceId'] ?? map['workspace_id'] ?? '',
      avatarUrl: map['avatarUrl'] ?? map['avatar_url'] ?? '',
      ownerId: map['ownerId'] ?? map['owner_id'] ?? '',
      localAdmins: parsedAdmins,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'iconName': iconName,
      'category': category,
      'membersCount': membersCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'isPrivate': isPrivate,
      'isVIP': isVIP,
      'requiredXP': requiredXP,
      'workspaceId': workspaceId,
      'avatarUrl': avatarUrl,
      'ownerId': ownerId,
      'localAdmins': localAdmins,
    };
  }
}
