import '../models/user_model.dart';
import 'firestore_service.dart';

class MatchmakerResult {
  final UserModel peer;
  final int score;
  final List<String> sharedInterests;

  MatchmakerResult({
    required this.peer,
    required this.score,
    required this.sharedInterests,
  });
}

class EventMatchmakingService {
  final FirestoreService _firestoreService;

  EventMatchmakingService(this._firestoreService);

  Future<List<MatchmakerResult>> getMatches({
    required String eventId,
    required UserModel currentUser,
  }) async {
    // 1. Fetch participants
    final participants = await _firestoreService.getEventParticipantsProfiles(eventId);

    // 2. Filter out current user
    final peers = participants.where((p) => p.uid != currentUser.uid).toList();

    final userInterests = currentUser.interests.map((e) => e.toLowerCase().trim()).toSet();

    // 3. Calculate overlap weights
    final List<MatchmakerResult> results = [];
    for (final peer in peers) {
      final peerInterests = peer.interests.map((e) => e.toLowerCase().trim()).toSet();
      final common = userInterests.intersection(peerInterests);
      
      results.add(MatchmakerResult(
        peer: peer,
        score: common.length,
        sharedInterests: currentUser.interests.where((interest) => 
          peer.interests.any((pInterest) => pInterest.toLowerCase().trim() == interest.toLowerCase().trim())
        ).toList(),
      ));
    }

    // Sort by highest compatibility score descending
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }
}
