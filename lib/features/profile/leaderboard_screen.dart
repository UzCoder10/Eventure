import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/premium_widgets.dart';
import 'package:lottie/lottie.dart';


class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final ScrollController _scrollController = ScrollController();
  int? _myIndex;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToUser(int index) {
    if (!_scrollController.hasClients) return;
    double targetOffset = 0.0;
    if (index >= 3) {
      const double podiumSectionHeight = 253.0;
      const double itemHeight = 96.0;
      targetOffset = podiumSectionHeight + ((index - 3) * itemHeight);
    }
    targetOffset = targetOffset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
    );
  }

  Widget _buildPodium(List<UserModel> top3, String currentUserId) {
    if (top3.isEmpty) return const SizedBox.shrink();
    final has1 = top3.isNotEmpty;
    final has2 = top3.length > 1;
    final has3 = top3.length > 2;

    final user1 = has1 ? top3[0] : null;
    final user2 = has2 ? top3[1] : null;
    final user3 = has3 ? top3[2] : null;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24, top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // 2nd Place
            Expanded(
              flex: 10,
              child: user2 != null
                  ? ShimmerGlassPodiumCard(
                      user: user2,
                      rank: 2,
                      height: 175,
                      isMe: user2.uid == currentUserId,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 12),
            // 1st Place
            Expanded(
              flex: 11,
              child: user1 != null
                  ? ShimmerGlassPodiumCard(
                      user: user1,
                      rank: 1,
                      height: 205,
                      isMe: user1.uid == currentUserId,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 12),
            // 3rd Place
            Expanded(
              flex: 9,
              child: user3 != null
                  ? ShimmerGlassPodiumCard(
                      user: user3,
                      rank: 3,
                      height: 160,
                      isMe: user3.uid == currentUserId,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firestoreService = Provider.of<FirestoreService>(context);
    final authService = Provider.of<FirebaseAuthService>(context);
    final currentUserId = authService.currentUser?.uid ?? '';
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.get('globalRanking'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: PremiumBackground(
        child: StreamBuilder<List<UserModel>>(
          stream: firestoreService.getLeaderboardStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return Center(
                child: Lottie.network(
                  'https://assets5.lottiefiles.com/packages/lf20_fpal2mpe.json',
                  width: 180,
                  height: 180,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const CircularProgressIndicator(color: Colors.amber);
                  },
                ),
              );
            }
            final users = snapshot.data ?? [];
            if (users.isEmpty) return Center(child: Text(l.get('noRankingData')));

            // Sync current user index
            if (currentUserId.isNotEmpty) {
              final index = users.indexWhere((u) => u.uid == currentUserId);
              if (index != -1 && _myIndex != index) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      _myIndex = index;
                    });
                  }
                });
              }
            }

            final top3 = users.take(3).toList();
            final rest = users.skip(3).toList();

            return CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: _buildPodium(top3, currentUserId),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final user = rest[index];
                        final rank = index + 4;
                        final isMe = user.uid == currentUserId;

                        return ShimmerGlassListCard(
                          user: user,
                          rank: rank,
                          isMe: isMe,
                        );
                      },
                      childCount: rest.length,
                      addAutomaticKeepAlives: true,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: _myIndex != null && _myIndex != -1
          ? ElasticScaleFeedback(
              onTap: () {
                _scrollToUser(_myIndex!);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.navigation, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      l.get('scrollToMe'),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
