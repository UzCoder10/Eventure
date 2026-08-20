import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/firestore_service.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class EventParticipantsScreen extends StatelessWidget {
  final String eventId;
  const EventParticipantsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(l.get('participantsAndAnswers'), style: TextStyle(fontWeight: FontWeight.w800, color: colorScheme.primary)),
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: BackButton(color: colorScheme.primary),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: context.read<FirestoreService>().getParticipantAnswers(eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text(AppLocalizations.of(context).get('errorLoadingAnswers')));

          final participants = snapshot.data ?? [];
          if (participants.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.users, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(l.get('noRegistrationYet'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: participants.length,
            itemBuilder: (context, index) {
              final p = participants[index];
              final userId = p['userId'] as String;
              final userName = p['userName'] as String;
              final userAvatar = p['userAvatar'] as String;
              final answers = p['answers'] as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 1,
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: GestureDetector(
                    onTap: () => context.push('/profile/$userId'),
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: colorScheme.surface,
                      backgroundImage: userAvatar.isNotEmpty ? CachedNetworkImageProvider(parseStorageUrl(userAvatar)) : null,
                      child: userAvatar.isEmpty ? Text(userName.isNotEmpty ? userName.substring(0, 1).toUpperCase() : 'U') : null,
                    ),
                  ),
                  title: Text(userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(answers.isEmpty ? 'No custom answers' : '${answers.length} Custom form answers', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                  childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                  children: [
                    if (answers.isNotEmpty) ...[
                      const Divider(),
                      const SizedBox(height: 8),
                      ...answers.entries.map((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.key, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(e.value.toString(), style: TextStyle(fontSize: 15, color: theme.textTheme.bodyMedium?.color)),
                          ],
                        ),
                      )),
                    ]
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
