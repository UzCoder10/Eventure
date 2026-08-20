import 'package:cloud_firestore/cloud_firestore.dart';

class HubPost {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String text;
  final String type; // 'text' or 'poll'
  final List<String> pollOptions;
  final Map<String, List<String>> pollVotes; // optionIndex (as string) -> list of userIds
  final int likes;
  final DateTime createdAt;
  
  // Telegram-like features (Phase 1 & 2)
  final String? replyToPostId;
  final String? replyToUserName;
  final String? replyToText;
  final bool isEdited;
  final Map<String, List<String>> reactions;

  HubPost({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.text,
    this.type = 'text',
    this.pollOptions = const [],
    this.pollVotes = const {},
    this.likes = 0,
    required this.createdAt,
    this.replyToPostId,
    this.replyToUserName,
    this.replyToText,
    this.isEdited = false,
    this.reactions = const {},
  });

  factory HubPost.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedCreatedAt;
    final createdVal = map['createdAt'];
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is String) {
      parsedCreatedAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    final rawPollVotes = map['pollVotes'] ?? {};
    final parsedPollVotes = <String, List<String>>{};
    if (rawPollVotes is Map) {
      rawPollVotes.forEach((key, value) {
        if (value is List) {
          parsedPollVotes[key.toString()] = value.map((e) => e.toString()).toList();
        }
      });
    }

    final rawReactions = map['reactions'] ?? {};
    final parsedReactions = <String, List<String>>{};
    if (rawReactions is Map) {
      rawReactions.forEach((key, value) {
        if (value is List) {
          parsedReactions[key.toString()] = value.map((e) => e.toString()).toList();
        }
      });
    }

    return HubPost(
      id: id,
      userId: map['userId'] ?? map['senderId'] ?? '',
      userName: map['userName'] ?? map['username'] ?? map['senderName'] ?? map['sender_name'] ?? 'User',
      userAvatar: map['userAvatar'] ?? map['senderAvatar'] ?? '',
      text: map['text'] ?? map['message'] ?? '',
      type: map['type'] ?? 'text',
      pollOptions: (map['pollOptions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      pollVotes: parsedPollVotes,
      likes: map['likes'] ?? 0,
      createdAt: parsedCreatedAt,
      replyToPostId: map['replyToPostId'],
      replyToUserName: map['replyToUserName'],
      replyToText: map['replyToText'],
      isEdited: map['isEdited'] ?? false,
      reactions: parsedReactions,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'text': text,
      'type': type,
      'pollOptions': pollOptions,
      'pollVotes': pollVotes,
      'likes': likes,
      'createdAt': Timestamp.fromDate(createdAt),
      if (replyToPostId != null) 'replyToPostId': replyToPostId,
      if (replyToUserName != null) 'replyToUserName': replyToUserName,
      if (replyToText != null) 'replyToText': replyToText,
      'isEdited': isEdited,
      'reactions': reactions,
    };
  }
}
