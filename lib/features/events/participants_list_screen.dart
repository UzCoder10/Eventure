import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter/services.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class ParticipantsListScreen extends StatefulWidget {
  final String eventId;

  const ParticipantsListScreen({super.key, required this.eventId});

  @override
  State<ParticipantsListScreen> createState() => _ParticipantsListScreenState();
}

class _ParticipantsListScreenState extends State<ParticipantsListScreen> {
  late Future<List<UserModel>> _participantsFuture;

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  void _loadParticipants() {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<FirebaseAuthService>();
    final currentUid = authService.currentUser?.uid ?? '';
    
    _participantsFuture = Future.wait([
      firestoreService.getEventParticipantsProfiles(widget.eventId),
      if (currentUid.isNotEmpty) firestoreService.getFollowingUserIds(currentUid) else Future.value(<String>[])
    ]).then((results) {
      final participants = results[0] as List<UserModel>;
      final followingIds = results[1] as List<String>;
      
      // Sort participants: Following first, then alphabetically
      participants.sort((a, b) {
        final aIsFollowing = followingIds.contains(a.uid);
        final bIsFollowing = followingIds.contains(b.uid);
        
        if (aIsFollowing && !bIsFollowing) return -1;
        if (!aIsFollowing && bIsFollowing) return 1;
        return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
      });
      
      return participants;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final authService = context.read<FirebaseAuthService>();
    final currentUid = authService.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.get('participants'), style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(l.get('goingToThisEvent'), style: TextStyle(fontSize: 12, color: theme.colorScheme.primary.withAlpha(200))),
          ],
        ),
        elevation: 0,
      ),
      body: FutureBuilder<List<Object>>(
        future: Future.wait([
          _participantsFuture,
          context.read<FirestoreService>().getFollowingUserIds(currentUid).catchError((_) => <String>[])
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('${AppLocalizations.of(context).get('errorLoadingParticipants')} ${snapshot.error}'));
          }

          final results = snapshot.data;
          final participants = (results?[0] as List<UserModel>?) ?? [];
          final followingIds = (results?[1] as List<String>?) ?? [];

          if (participants.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.users, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(l.get('beFirstToJoin'), style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: participants.length,
            itemBuilder: (context, index) {
              final user = participants[index];
              final initials = user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U';
              final isFollowing = followingIds.contains(user.uid);
              
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                child: Material(color: Colors.transparent, child: ListTile(
                  leading: user.profileImageUrl.isNotEmpty 
                    ? CircleAvatar(backgroundImage: CachedNetworkImageProvider(parseStorageUrl(user.profileImageUrl)))
                    : CircleAvatar(backgroundColor: theme.colorScheme.primary.withAlpha(50), child: Text(initials, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold))),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.fullName, 
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isFollowing) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withAlpha(30),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.star, size: 10, color: theme.colorScheme.primary),
                              const SizedBox(width: 2),
                              Text(AppLocalizations.of(context).get('following'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
                            ],
                          ),
                        ),
                      ]
                    ],
                  ),
                  subtitle: Text('@${user.username} • ${user.role == "organizer" ? l.get("organizer") : l.get("participant")}', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                  trailing: const Icon(LucideIcons.chevronRight, size: 20, color: Colors.grey),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: isFollowing ? theme.colorScheme.primary.withAlpha(100) : Colors.transparent, width: 1.5)
                  ),
                  tileColor: isFollowing ? theme.colorScheme.primary.withAlpha(10) : theme.colorScheme.surface,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.push('/public-profile/${user.uid}');
                  },
                )),
              );
            },
          );
        },
      ),
    );
  }
}
