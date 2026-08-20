import 'package:cloud_firestore/cloud_firestore.dart';

class Post {
  final String id;
  final String userId;
  final String userName;
  final String userAvatarUrl;
  final String eventId;
  final String eventTitle;
  final String text;
  final int rating;
  final DateTime createdAt;
  final DateTime? eventDeletedAt;

  Post({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatarUrl = '',
    required this.eventId,
    required this.eventTitle,
    required this.text,
    required this.rating,
    required this.createdAt,
    this.eventDeletedAt,
  });

  factory Post.fromMap(Map<String, dynamic> map, String id) {
    int parsedRating = 5;
    if (map['rating'] != null) {
      if (map['rating'] is num) {
        parsedRating = (map['rating'] as num).toInt();
      } else {
        parsedRating = int.tryParse(map['rating'].toString()) ?? 5;
      }
    }

    DateTime? deletedAt;
    if (map['eventDeletedAt'] != null) {
      if (map['eventDeletedAt'] is Timestamp) {
        deletedAt = (map['eventDeletedAt'] as Timestamp).toDate();
      } else if (map['eventDeletedAt'] is String) {
        deletedAt = DateTime.tryParse(map['eventDeletedAt'] as String);
      }
    }

    return Post(
      id: id,
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Anonymous',
      userAvatarUrl: map['userAvatarUrl'] ?? map['userAvatar'] ?? '',
      eventId: map['eventId'] ?? '',
      eventTitle: map['eventTitle'] ?? 'Event',
      text: map['text'] ?? '',
      rating: parsedRating,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] is String ? (DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()) : DateTime.now()),
      eventDeletedAt: deletedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatarUrl': userAvatarUrl,
      'eventId': eventId,
      'eventTitle': eventTitle,
      'text': text,
      'rating': rating,
      'createdAt': Timestamp.fromDate(createdAt),
      if (eventDeletedAt != null) 'eventDeletedAt': Timestamp.fromDate(eventDeletedAt!),
    };
  }
}
