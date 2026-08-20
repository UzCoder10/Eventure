import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/user_model.dart';
import '../../core/models/post.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/glass_avatar.dart';
import '../../core/widgets/certificate_preview_dialog.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../core/widgets/eventure_image.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/achievements_matrix.dart';

class PublicProfileScreen extends StatefulWidget {
  final String userId;

  const PublicProfileScreen({super.key, required this.userId});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  UserModel? _user;
  bool _isLoading = true;
  bool _isFollowing = false;
  int _selectedTab = 0; // 0 = Badges, 1 = Certificates, 2 = Posts
  final _currentUid = FirebaseAuth.instance.currentUser?.uid;
  List<Map<String, dynamic>>? _cachedBadges;
  List<Map<String, dynamic>>? _cachedCertificates;
  List<Post>? _cachedPosts;
  int? _rank;

  static const _stickerOptions = [
    {
      'token': 'verified',
      'icon': Icons.verified,
      'label': 'Verified',
      'color': 0xFF1D9BF0,
    },
    {
      'token': 'star',
      'icon': Icons.star_rounded,
      'label': 'Star',
      'color': 0xFFFFD700,
    },
    {
      'token': 'crown',
      'icon': Icons.workspace_premium,
      'label': 'Crown',
      'color': 0xFFFFA500,
    },
    {
      'token': 'fire',
      'icon': Icons.local_fire_department_rounded,
      'label': 'Fire',
      'color': 0xFFFF4500,
    },
    {
      'token': 'diamond',
      'icon': Icons.diamond_rounded,
      'label': 'Diamond',
      'color': 0xFF00C8FF,
    },
  ];

  Widget _buildStickerBadgeIcon(String token) {
    if (token.isEmpty) return const SizedBox.shrink();
    final opt = _stickerOptions.firstWhere(
      (o) => o['token'] == token,
      orElse: () => _stickerOptions.first,
    );
    final isGold = _user?.isAdminBypass == true;
    return Icon(
      opt['icon'] as IconData,
      color: isGold ? const Color(0xFFFFD700) : Color(opt['color'] as int),
      size: 20,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final firestoreService = context.read<FirestoreService>();
    final profile = await firestoreService.getUserProfile(widget.userId);
    if (profile != null) {
      final countSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('totalExpPoints', isGreaterThan: profile.totalExpPoints)
          .count()
          .get();
      final rank = (countSnap.count ?? 0) + 1;
      if (mounted) {
        setState(() {
          _user = profile;
          _rank = rank;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showFollowersSheet(
    BuildContext context,
    UserModel user,
    bool showFollowers,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = showFollowers
        ? AppLocalizations.of(context).get('followers')
        : AppLocalizations.of(context).get('following');
    final collectionName = showFollowers ? 'followers' : 'following';
    final scrollController = ScrollController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SizedBox(
          height: 400,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(user.uid)
                        .collection(collectionName)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24.0),
                          child: Center(
                            child: Text(
                              showFollowers
                                  ? 'No followers yet'
                                  : 'Not following anyone yet',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        controller: scrollController,
                        physics: const ClampingScrollPhysics(),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final docId = docs[index].id;
                          return FutureBuilder<UserModel?>(
                            future: context
                                .read<FirestoreService>()
                                .getUserProfile(docId),
                            builder: (context, userSnap) {
                              if (!userSnap.hasData || userSnap.data == null) {
                                return const SizedBox.shrink();
                              }
                              final u = userSnap.data!;
                              final initials = u.fullName
                                  .split(' ')
                                  .map((e) => e.isNotEmpty ? e[0] : '')
                                  .take(2)
                                  .join()
                                  .toUpperCase();
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: u.profileImageUrl.isNotEmpty
                                    ? CircleAvatar(
                                        backgroundImage: NetworkImage(
                                          parseStorageUrl(u.profileImageUrl),
                                        ),
                                      )
                                    : CircleAvatar(
                                        backgroundColor: colorScheme.primary
                                            .withValues(alpha: 0.1),
                                        child: Text(
                                          initials,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                title: Text(
                                  u.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text('@${u.username}'),
                                onTap: () {
                                  Navigator.pop(context);
                                  context.push('/public-profile/${u.uid}');
                                },
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleFollow() async {
    final user = _user;
    if (_currentUid == null || user == null) return;
    HapticFeedback.mediumImpact();
    final service = context.read<FirestoreService>();
    if (_isFollowing) {
      await service.unfollowUser(_currentUid, user.uid);
    } else {
      await service.followUser(_currentUid, user.uid);
    }
    _loadProfile();
  }

  Future<void> _launchLinkedIn(String linkedIn) async {
    if (linkedIn.isEmpty) return;
    var url = linkedIn.trim();
    if (url.contains('linkedin.com')) {
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }
    } else {
      url = 'https://www.linkedin.com/in/$url';
    }
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('Error launching LinkedIn URL: $e');
      }
    }
  }

  Future<void> _launchURL(String urlString) async {
    if (urlString.isEmpty) return;
    var uriString = urlString.trim();
    if (!uriString.startsWith('http://') && !uriString.startsWith('https://')) {
      uriString = 'https://$uriString';
    }
    final uri = Uri.tryParse(uriString);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('Error launching URL: $e');
      }
    }
  }

  Future<void> _launchTelegram(String telegram) async {
    if (telegram.isEmpty) return;
    var url = telegram.trim();
    if (url.startsWith('@')) {
      url = url.substring(1);
    }
    if (!url.startsWith('http')) {
      url = 'https://t.me/$url';
    }
    _launchURL(url);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final user = _user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(AppLocalizations.of(context).get('userNotFound'), style: theme.textTheme.titleMedium),
        ),
      );
    }

    final initials = user.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();
    final isMe = _currentUid == user.uid;

    final locale = Localizations.localeOf(context).languageCode;
    final bioLabel = locale == 'uz'
        ? 'Bio'
        : (locale == 'ru' ? 'О себе' : 'Bio');

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                user.fullName,
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (user.isUserPremiumOrUnlocked &&
                user.stickerBadgeToken.isNotEmpty) ...[
              const SizedBox(width: 6),
              _buildStickerBadgeIcon(user.stickerBadgeToken),
            ],
          ],
        ),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Premium Glassmorphic Header Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [
                        const Color(0xFF1E293B).withValues(alpha: 0.8),
                        const Color(0xFF0F172A).withValues(alpha: 0.8),
                      ]
                    : [
                        colorScheme.primary.withValues(alpha: 0.85),
                        colorScheme.primary.withValues(alpha: 0.7),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isDark
                    ? theme.cardColor.withValues(alpha: 0.3)
                    : colorScheme.primary.withValues(alpha: 0.15),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                GlassAvatar(
                  imageUrl: user.profileImageUrl,
                  initials: initials,
                  radius: 44,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        user.fullName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user.isUserPremiumOrUnlocked &&
                        user.stickerBadgeToken.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      _buildStickerBadgeIcon(user.stickerBadgeToken),
                    ],
                  ],
                ),
                if (user.username.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '@${user.username}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
                if (_rank != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Global Rank: #$_rank',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Identity Details
                if (user.userCategory.isNotEmpty ||
                    user.fieldOfStudy.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (user.userCategory.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user.userCategory,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (user.userCategory.isNotEmpty &&
                          user.fieldOfStudy.isNotEmpty)
                        const SizedBox(width: 8),
                      if (user.fieldOfStudy.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user.fieldOfStudy,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                Row(
                  children: [
                    Expanded(
                      child: ElasticScaleFeedback(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _showFollowersSheet(context, user, true);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${user.followersCount}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.get('followers'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElasticScaleFeedback(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _showFollowersSheet(context, user, false);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${user.followingCount}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.get('following'),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Interactive Social Quick Links Row
                _buildSocialLinks(user),
                if (user.activeStatus.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withAlpha(40)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.activity,
                          color: Colors.greenAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            user.activeStatus,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Follow / Unfollow Button
                if (!isMe && _currentUid != null) ...[
                  const SizedBox(height: 16),
                  StreamBuilder<bool>(
                    stream: context.read<FirestoreService>().isFollowingStream(
                      _currentUid,
                      user.uid,
                    ),
                    builder: (context, snapshot) {
                      _isFollowing = snapshot.data ?? false;
                      return ElevatedButton.icon(
                        onPressed: _toggleFollow,
                        icon: Icon(
                          _isFollowing
                              ? LucideIcons.userMinus
                              : LucideIcons.userPlus,
                          color: _isFollowing
                              ? colorScheme.primary
                              : Colors.white,
                          size: 18,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowing
                              ? Colors.white
                              : colorScheme.secondary,
                          foregroundColor: _isFollowing
                              ? colorScheme.primary
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 10,
                          ),
                          elevation: 0,
                        ),
                        label: Text(
                          _isFollowing ? l.get('unfollow') : l.get('follow'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Bio Layout (Expandable)
          if (user.bio.isNotEmpty)
            ExpandableBio(bio: user.bio, label: bioLabel),

          AchievementsMatrixWidget(user: user, isMe: isMe),

          // Interests Matrix
          if (user.interests.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildInterestsMatrix(user.interests, colorScheme, theme),
          ],
          const SizedBox(height: 24),

          // Tabs
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedTab = 0);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _selectedTab == 0
                              ? colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        l.get('verifiedBadges'),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _selectedTab == 0
                              ? colorScheme.primary
                              : Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedTab = 1);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _selectedTab == 1
                              ? colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        l.get('myCertificates'),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _selectedTab == 1
                              ? colorScheme.primary
                              : Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedTab = 2);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: _selectedTab == 2
                              ? colorScheme.primary
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        l.get('posts'),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _selectedTab == 2
                              ? colorScheme.primary
                              : Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_selectedTab == 0)
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: context.read<FirestoreService>().getUserBadges(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  _cachedBadges = snapshot.data;
                }
                final badges = _cachedBadges ?? snapshot.data ?? [];
                if (badges.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.withAlpha(40)),
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.shield,
                            size: 32,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l.get('noBadgesYet'),
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: badges
                      .map(
                        (badge) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withAlpha(10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colorScheme.primary.withAlpha(30),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary.withAlpha(25),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  LucideIcons.award,
                                  color: colorScheme.secondary,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      badge['badge'] as String,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      badge['eventTitle'] as String,
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                LucideIcons.checkCircle,
                                color: Colors.green.shade500,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            )
          else if (_selectedTab == 1)
            !user.isUserPremiumOrUnlocked
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              LucideIcons.shield,
                              size: 64,
                              color: Colors.grey.shade600,
                            ),
                            Positioned(
                              top: 22,
                              child: Icon(
                                LucideIcons.lock,
                                size: 24,
                                color: Colors.grey.shade300,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '🔒 Premium Certified Option',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                : Builder(
                    builder: (context) {
                      final viewerProfile = context
                          .read<FirebaseAuthService>()
                          .cachedUserProfile;
                      final viewerIsPro =
                          viewerProfile?.isUserPremiumOrUnlocked == true;
                      final isMe = _currentUid == user.uid;

                      if (user.hideCertificatesFromPublic &&
                          !isMe &&
                          !viewerIsPro) {
                        // Private Certificates Placeholder Card
                        return Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.grey.withAlpha(40),
                            ),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  LucideIcons.lock,
                                  size: 32,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Certificates are Private',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Upgrade to Eventure Pro to view this user\'s certificates',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return StreamBuilder<List<Map<String, dynamic>>>(
                        stream: context
                            .read<FirestoreService>()
                            .getUserCertificatesStream(user.uid),
                        builder: (context, snapshot) {
                          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                            _cachedCertificates = snapshot.data;
                          }
                          final certs =
                              _cachedCertificates ?? snapshot.data ?? [];
                          if (certs.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.grey.withAlpha(40),
                                ),
                              ),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      LucideIcons.fileSpreadsheet,
                                      size: 32,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No certificates earned yet',
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: certs.map((cert) {
                              final certTitle =
                                  cert['eventTitle'] as String? ??
                                  'Event Certificate';
                              final certHash = cert['hash'] as String? ?? 'N/A';
                              final certName =
                                  cert['userName'] as String? ?? 'Attendee';
                              final dateVal = cert['date'];
                              String dateStr = '';
                              if (dateVal is Timestamp) {
                                dateStr = DateFormat(
                                  'yyyy-MM-dd',
                                ).format(dateVal.toDate());
                              } else if (dateVal is String) {
                                dateStr = dateVal;
                              } else {
                                dateStr = DateFormat(
                                  'yyyy-MM-dd',
                                ).format(DateTime.now());
                              }

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withAlpha(10),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: colorScheme.primary.withAlpha(30),
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withAlpha(25),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      LucideIcons.award,
                                      color: Colors.amber,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    certTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'ID: $certHash',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: Icon(
                                    LucideIcons.eye,
                                    color: colorScheme.primary,
                                    size: 20,
                                  ),
                                  onTap: () {
                                    HapticFeedback.mediumImpact();
                                    CertificatePreviewDialog.show(
                                      context,
                                      eventTitle: certTitle,
                                      attendeeName: certName,
                                      signatureHash: certHash,
                                      dateStr: dateStr,
                                    );
                                  },
                                ),
                              );
                            }).toList(),
                          );
                        },
                      );
                    },
                  )
          else
            StreamBuilder<List<Post>>(
              stream: context.read<FirestoreService>().getUserPostsStream(
                user.uid,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  _cachedPosts = snapshot.data;
                }
                final posts = _cachedPosts ?? snapshot.data ?? [];
                if (posts.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.withAlpha(40)),
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.messageSquare,
                            size: 32,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l.get('noPostsYet'),
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: posts
                      .map(
                        (post) => Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.grey.withAlpha(40),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  GlassAvatar(
                                    imageUrl: post.userAvatarUrl,
                                    initials: post.userName.isNotEmpty
                                        ? post.userName[0].toUpperCase()
                                        : 'U',
                                    radius: 16,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          post.userName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${l.get('rating')}: ${post.rating}/5  •  ${post.eventTitle}',
                                          style: TextStyle(
                                            color: Colors.orange.shade400,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                post.text,
                                style: const TextStyle(height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),

          // ── ADMIN: God Mode Scrub ──
          if (context.watch<FirebaseAuthService>().cachedUserProfile?.role ==
              'admin') ...[
            const SizedBox(height: 32),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(20),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.withAlpha(50)),
              ),
              child: Column(
                children: [
                  const Icon(
                    LucideIcons.shieldAlert,
                    color: Colors.red,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ADMIN GOD MODE',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ElevatedButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: theme.colorScheme.surface,
                            title: const Text(
                              'Scrub User?',
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            content: const Text(
                              'This will permanently delete their profile from Firestore. This action is irreversible.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(AppLocalizations.of(context).get('cancel')),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                ),
                                onPressed: () {
                                  context.read<FirestoreService>().scrubUser(
                                    user.uid,
                                  );
                                  Navigator.pop(ctx);
                                  Navigator.pop(context); // Go back after ban
                                },
                                child: const Text(
                                  'Scrub Profile',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(
                        LucideIcons.trash2,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Ban & Scrub User',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSocialLinks(UserModel user) {
    final List<Widget> links = [];

    if (user.linkedIn.isNotEmpty) {
      links.add(
        _buildSocialIcon(
          icon: LucideIcons.linkedin,
          color: const Color(0xFF0077B5),
          tooltip: 'LinkedIn',
          onTap: () => _launchLinkedIn(user.linkedIn),
        ),
      );
    }

    if (user.gitHub.isNotEmpty) {
      links.add(
        _buildSocialIcon(
          icon: LucideIcons.github,
          color: Colors.white,
          tooltip: 'GitHub',
          onTap: () => _launchURL(user.gitHub),
        ),
      );
    }

    if (user.telegram.isNotEmpty) {
      links.add(
        _buildSocialIcon(
          icon: LucideIcons.send,
          color: const Color(0xFF0088CC),
          tooltip: 'Telegram',
          onTap: () => _launchTelegram(user.telegram),
        ),
      );
    }

    if (user.instagram.isNotEmpty) {
      links.add(
        _buildSocialIcon(
          icon: LucideIcons.instagram,
          color: const Color(0xFFE1306C),
          tooltip: 'Instagram',
          onTap: () {
            var url = user.instagram.trim();
            if (!url.startsWith('http')) {
              url = 'https://instagram.com/$url';
            }
            _launchURL(url);
          },
        ),
      );
    }

    // Keep legacy socialLink for compatibility if it has non-duplicate content
    if (user.socialLink.isNotEmpty &&
        user.socialLink != user.linkedIn &&
        user.socialLink != user.gitHub &&
        user.socialLink != user.telegram &&
        user.socialLink != user.instagram) {
      final isTelegram =
          user.socialLink.contains('t.me') || user.socialLink.startsWith('@');
      if (isTelegram) {
        links.add(
          _buildSocialIcon(
            icon: LucideIcons.send,
            color: const Color(0xFF0088CC),
            tooltip: 'Telegram',
            onTap: () => _launchTelegram(user.socialLink),
          ),
        );
      } else {
        links.add(
          _buildSocialIcon(
            icon: LucideIcons.globe,
            color: Colors.tealAccent,
            tooltip: 'Website',
            onTap: () => _launchURL(user.socialLink),
          ),
        );
      }
    }

    if (links.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: links
            .map(
              (w) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: w,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildSocialIcon({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.15),
        border: Border.all(
          color: isDark
              ? theme.cardColor.withValues(alpha: 0.3)
              : Colors.grey.withAlpha(50),
        ),
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        tooltip: tooltip,
        onPressed: onTap,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildInterestsMatrix(
    List<String> interests,
    ColorScheme colorScheme,
    ThemeData theme,
  ) {
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? theme.cardColor.withValues(alpha: 0.3)
              : Colors.grey.withAlpha(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.compass, size: 16, color: colorScheme.primary),
              const SizedBox(width: 8),
              const Text(
                'Interests Matrix',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: interests.map((interest) {
              Color textColor;

              switch (interest.toLowerCase()) {
                case 'it & technology':
                case 'stem':
                case 'tech':
                  textColor = const Color(0xFF06B6D4); // Cyan
                  break;
                case 'business & startups':
                case 'business':
                case 'startup':
                  textColor = const Color(0xFFF59E0B); // Amber
                  break;
                case 'sport & health':
                case 'sport':
                case 'wellness':
                  textColor = const Color(0xFF10B981); // Emerald
                  break;
                case 'art & culture':
                case 'arts':
                case 'lifestyle':
                  textColor = const Color(0xFF6366F1); // Indigo
                  break;
                case 'education & science':
                case 'science':
                case 'debate':
                  textColor = const Color(0xFF14B8A6); // Teal
                  break;
                case 'volunteering & community':
                case 'volunteering':
                  textColor = const Color(0xFFEC4899); // Pink
                  break;
                case 'entertainment & media':
                  textColor = const Color(0xFFF43F5E); // Rose
                  break;
                default:
                  textColor = colorScheme.primary;
              }

              final bgBorderColor = textColor.withValues(alpha: 0.3);
              final bgFillColor = textColor.withValues(alpha: 0.1);

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bgFillColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: bgBorderColor, width: 1),
                ),
                child: Text(
                  l.getCategoryName(interest),
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class ExpandableBio extends StatefulWidget {
  final String bio;
  final String label;

  const ExpandableBio({super.key, required this.bio, required this.label});

  @override
  State<ExpandableBio> createState() => _ExpandableBioState();
}

class _ExpandableBioState extends State<ExpandableBio> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? theme.cardColor.withValues(alpha: 0.3)
              : Colors.grey.withAlpha(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.grey.shade600,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
              if (widget.bio.length > 100)
                GestureDetector(
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  child: Text(
                    _isExpanded ? 'Show Less' : 'Read More',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.bio,
            maxLines: _isExpanded ? null : 3,
            overflow: _isExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
