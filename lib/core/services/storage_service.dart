import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class StorageService {
  static Future<void> deleteFileFromUrl(String url) async {
    if (url.isEmpty) return;
    try {
      final ref = FirebaseStorage.instance.refFromURL(url);
      await ref.delete();
      debugPrint('Successfully deleted old storage asset: $url');
    } catch (e) {
      debugPrint('Error deleting file from Firebase Storage: $e');
    }
  }
}
