import 'package:cloud_firestore/cloud_firestore.dart';

class HubResource {
  final String id;
  final String title;
  final String url;
  final String type; // 'article', 'video', 'document', 'link'
  final String addedBy;
  final DateTime createdAt;

  HubResource({
    required this.id,
    required this.title,
    required this.url,
    required this.type,
    required this.addedBy,
    required this.createdAt,
  });

  factory HubResource.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedCreatedAt;
    final createdVal = map['createdAt'];
    if (createdVal is Timestamp) {
      parsedCreatedAt = createdVal.toDate();
    } else if (createdVal is String) {
      parsedCreatedAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return HubResource(
      id: id,
      title: map['title'] ?? '',
      url: map['url'] ?? '',
      type: map['type'] ?? 'link',
      addedBy: map['addedBy'] ?? 'System',
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'url': url,
      'type': type,
      'addedBy': addedBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
