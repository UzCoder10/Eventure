import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';

class QuizResultScreen extends StatelessWidget {
  final String eventId;
  const QuizResultScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final currentUserId = Provider.of<FirebaseAuthService>(context, listen: false).currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('quizLeaderboard'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: firestoreService.getQuizResultsStream(eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: colorScheme.primary));
          }

          final results = snapshot.data ?? [];
          if (results.isEmpty) {
            return Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(
                  height: 48, width: 48,
                  child: CircularProgressIndicator(color: colorScheme.primary),
                ),
                const SizedBox(height: 16),
                Text(AppLocalizations.of(context).get('calculatingResults'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
              ]),
            );
          }

          // Top 3 for Podium
          final top3 = results.take(3).toList();
          final rest = results.skip(3).toList();

          return CustomScrollView(
            slivers: [
              // ── Podium Section ──
              if (top3.isNotEmpty)
                SliverToBoxAdapter(
                  child: FadeInDown(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [colorScheme.primary.withAlpha(20), colorScheme.surface],
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (top3.length > 1) _buildPodium(context, top3[1], 2, 120, Colors.grey.shade400, delay: 200),
                          _buildPodium(context, top3[0], 1, 160, Colors.amber.shade400, delay: 400),
                          if (top3.length > 2) _buildPodium(context, top3[2], 3, 90, Colors.orange.shade700, delay: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              // ── Other Participants List ──
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverToBoxAdapter(
                  child: Text(l.get('allParticipants'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final rank = index + 4;
                    final r = rest[index];
                    final isMe = r['userId'] == currentUserId;

                    return FadeInRight(
                      delay: Duration(milliseconds: 50 * index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isMe ? colorScheme.primary.withAlpha(20) : colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: isMe ? Border.all(color: colorScheme.primary.withAlpha(50)) : null,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withAlpha(5), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Material(color: Colors.transparent, child: ListTile(
                            leading: Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(color: Colors.grey.shade200, shape: BoxShape.circle),
                              child: Center(child: Text('#$rank', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700))),
                            ),
                            title: Text(r['userName'] ?? 'Player', style: TextStyle(fontWeight: isMe ? FontWeight.bold : FontWeight.w600)),
                            subtitle: Text('${(r['timeTakenMs'] as int) / 1000}s', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(color: colorScheme.primary.withAlpha(25), borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.zap, size: 14, color: colorScheme.primary),
                                  const SizedBox(width: 4),
                                  Text('${r['score']}', style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                                ],
                              ),
                            ),
                          )),
                        ),
                      ),
                    );
                  },
                  childCount: rest.length,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPodium(BuildContext context, Map<String, dynamic> data, int rank, double height, Color medalColor, {required int delay}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isFirst = rank == 1;

    return FadeInUp(
      delay: Duration(milliseconds: delay),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            if (isFirst) const Icon(LucideIcons.crown, color: Colors.amber, size: 32),
            const SizedBox(height: 8),
            CircleAvatar(
              radius: isFirst ? 32 : 24,
              backgroundColor: medalColor.withAlpha(50),
              child: Text(
                (data['userName'] ?? 'P')[0].toUpperCase(),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: isFirst ? 24 : 18, color: medalColor),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: 80, height: height,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                boxShadow: [BoxShadow(color: colorScheme.primary.withAlpha(20), blurRadius: 20)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$rank', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: medalColor)),
                  const SizedBox(height: 8),
                  Text(data['userName']?.split(' ')[0] ?? 'Player',
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: colorScheme.primary.withAlpha(25), borderRadius: BorderRadius.circular(12)),
                    child: Text('${data['score']} pts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: colorScheme.primary)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
