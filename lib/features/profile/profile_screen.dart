import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/services/firestore_service.dart';
import '../../core/models/user_model.dart';
import '../admin/superadmin_screen.dart';
import '../../core/models/post.dart';
import 'package:animate_do/animate_do.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/glass_avatar.dart';
import '../../core/widgets/certificate_preview_dialog.dart';
import '../../core/widgets/achievements_matrix.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  UserModel? _user;
  bool _isLoading = true;
  int _selectedTab = 0; // 0 = Badges, 1 = Posts
  List<String> _selectedInterests = [];
  List<Map<String, dynamic>>? _cachedBadges;
  List<Map<String, dynamic>>? _cachedCertificates;
  List<Post>? _cachedPosts;
  final _allInterests = [
    'IT & Technology',
    'Business & Startups',
    'Sport & Health',
    'Art & Culture',
    'Education & Science',
    'Volunteering & Community',
    'Entertainment & Media',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await context
        .read<FirebaseAuthService>()
        .getCurrentUserProfile();
    if (mounted) {
      setState(() {
        _user = profile;
        _selectedInterests = List<String>.from(profile?.interests ?? []);
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleInterest(String interest) async {
    HapticFeedback.lightImpact();
    setState(() {
      _selectedInterests.contains(interest)
          ? _selectedInterests.remove(interest)
          : _selectedInterests.add(interest);
    });
    final uid = context.read<FirebaseAuthService>().currentUser?.uid;
    if (uid != null) {
      await context.read<FirestoreService>().updateUserInterests(
        uid,
        _selectedInterests,
      );
    }
  }

  // ── Sticker Badge Helpers ─────────────────────────────────────────────────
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

  void _showStickerBadgeSelector(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final uid = context.read<FirebaseAuthService>().currentUser?.uid;
    if (uid == null) return;

    final isProOrAdmin = _user?.isUserPremiumOrUnlocked == true;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(80),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose Your Badge',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(
              'Select the badge shown next to your name',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _stickerOptions.map((opt) {
                final isSelected =
                    (_user?.stickerBadgeToken ?? 'verified') == opt['token'];
                return GestureDetector(
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    if (!isProOrAdmin) {
                      Navigator.pop(context);
                      context.push('/premium-paywall');
                      return;
                    }
                    Navigator.pop(context);
                    await context
                        .read<FirestoreService>()
                        .updateUserStickerBadge(uid, opt['token'] as String);
                    _loadProfile();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primary.withAlpha(20)
                          : Colors.grey.withAlpha(20),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.primary
                            : Colors.grey.withAlpha(40),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          opt['icon'] as IconData,
                          color: Color(opt['color'] as int),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          opt['label'] as String,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        if (!isProOrAdmin) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            LucideIcons.lock,
                            size: 14,
                            color: Colors.grey,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            if (!isProOrAdmin) ...[
              const SizedBox(height: 24),
              Builder(
                builder: (context) {
                  final locale = Localizations.localeOf(context).languageCode;
                  final warningText = locale == 'uz'
                      ? "Ushbu nishon premium obunachilar uchun!"
                      : (locale == 'ru'
                            ? "Этот стикер доступен только для Premium!"
                            : "This badge is for premium subscribers only!");
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary.withAlpha(25),
                          colorScheme.secondary.withAlpha(15),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.primary.withAlpha(40),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.sparkles,
                          color: colorScheme.secondary,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                warningText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                locale == 'uz'
                                    ? "Premiumga o'ting va barcha imkoniyatlarni oching."
                                    : (locale == 'ru'
                                          ? "Получите Premium и разблокируйте все функции."
                                          : "Get Premium to unlock all features."),
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            context.push('/premium-paywall');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.secondary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            locale == 'uz'
                                ? "O'tish"
                                : (locale == 'ru' ? "Открыть" : "Unlock"),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Certificate Privacy Tile ──────────────────────────────────────────────
  Widget _buildCertificatePrivacyTile(BuildContext ctx) {
    final uid = ctx.read<FirebaseAuthService>().currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();
    final isHidden = _user?.hideCertificatesFromPublic ?? false;
    final locale = Localizations.localeOf(ctx).languageCode;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(ctx).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withAlpha(40)),
      ),
      child: Material(color: Colors.transparent, child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(
          Icons.lock_rounded,
          color: Theme.of(ctx).colorScheme.primary,
          size: 22,
        ),
        title: Text(
          locale == 'uz'
              ? 'Sertifikatlarni yashirish'
              : (locale == 'ru'
                    ? 'Скрыть сертификаты'
                    : 'Hide Certificates from Public'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(
          locale == 'uz'
              ? 'Boshqalar sizning sertifikatlaringizni ko\'rmaydi'
              : (locale == 'ru'
                    ? 'Другие не увидят ваши сертификаты'
                    : 'Others cannot view your certificates'),
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        value: isHidden,
        onChanged: (val) async {
          HapticFeedback.lightImpact();
          await ctx.read<FirestoreService>().updateCertificatePrivacy(uid, val);
          _loadProfile();
        },
        activeThumbColor: Theme.of(ctx).colorScheme.primary,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final double bottomNavbarHeight = kBottomNavigationBarHeight;
    final double systemSafeAreaBottom = MediaQuery.of(context).padding.bottom;
    final double secureBottomPadding =
        bottomNavbarHeight + systemSafeAreaBottom + 32.0;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final initials = (_user?.fullName ?? 'U')
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();
    final isOrganizer = _user?.role == 'organizer';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.get('myPortfolio'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: ListView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: secureBottomPadding,
        ),
        children: [
          if (_user?.email == 'eventure_uz@gmail.com') ...[
            FadeInDown(
              child: InkWell(
                onTap: () => context.push('/admin-requests'),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 20,
                  ),
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.redAccent, Colors.red],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withAlpha(80),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        LucideIcons.shieldAlert,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'ADMIN PANEL: Review Requests',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          // Header Card
          FadeInDown(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary,
                    colorScheme.primary.withAlpha(180),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      GlassAvatar(
                        imageUrl: _user?.profileImageUrl ?? '',
                        initials: initials,
                        radius: 40,
                      ),
                      Positioned(
                        top: -8,
                        right: -8,
                        child: IconButton(
                          icon: const Icon(
                            LucideIcons.edit2,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () async {
                            if (_user != null) {
                              final updated = await context.push(
                                '/edit-profile',
                                extra: _user,
                              );
                              if (updated == true && mounted) _loadProfile();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // ── Full Name + Sticker Badge ──────────────────────────────
                  GestureDetector(
                    onTap: () {
                      _showStickerBadgeSelector(context);
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _user?.fullName ?? 'User',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (_user != null && _user!.isUserPremiumOrUnlocked)
                          _buildStickerBadgeIcon(
                            _user?.stickerBadgeToken ?? 'verified',
                          )
                        else
                          const SizedBox.shrink(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_user != null && _user!.username.isNotEmpty) ...[
                    Text(
                      '@${_user!.username}',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    _user?.email ?? '',
                    style: TextStyle(
                      color: Colors.white.withAlpha(180),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_user?.followersCount ?? 0} ',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        l.get('followers'),
                        style: TextStyle(color: Colors.white.withAlpha(180)),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        width: 1,
                        height: 12,
                        color: Colors.white.withAlpha(100),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '${_user?.followingCount ?? 0} ',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        l.get('following'),
                        style: TextStyle(color: Colors.white.withAlpha(180)),
                      ),
                    ],
                  ),
                  if (_user != null) _buildSocialLinks(_user!),
                  if (_user != null && _user!.activeStatus.isNotEmpty) ...[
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
                              _user!.activeStatus,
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
                  const SizedBox(height: 16),
                  // XP Gamification Bar
                  Builder(
                    builder: (context) {
                      final totalXp = _user?.totalExpPoints ?? 0;
                      final currentLevel = totalXp ~/ 500;
                      final xpInCurrentLevel = totalXp - (currentLevel * 500);
                      final progress = xpInCurrentLevel / 500;
                      final xpNeeded = 500 - xpInCurrentLevel;
                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Level $currentLevel',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '$xpNeeded XP to level up',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(180),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white.withAlpha(40),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.greenAccent,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isOrganizer
                          ? colorScheme.secondary.withAlpha(200)
                          : Colors.white.withAlpha(50),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isOrganizer ? l.get('organizer') : l.get('participant'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          if (_user != null)
            FadeInUp(
              delay: const Duration(milliseconds: 50),
              child: AchievementsMatrixWidget(
                user: _user!,
                isMe: true,
                onEdit: () async {
                  final updated = await context.push(
                    '/edit-profile',
                    extra: _user,
                  );
                  if (updated == true && mounted) _loadProfile();
                },
              ),
            ),

          // Stats Row
          FadeInUp(
            child: Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    theme,
                    LucideIcons.calendarCheck,
                    l.get('attended'),
                    '${_user?.eventsAttended ?? 0}',
                    Colors.orange.shade400,
                  ),
                ),
                if (isOrganizer) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      theme,
                      LucideIcons.users,
                      l.get('organized'),
                      '${_user?.eventsOrganized ?? 0}',
                      Colors.purple.shade400,
                    ),
                  ),
                ],
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    theme,
                    LucideIcons.zap,
                    l.get('totalXp'),
                    '${_user?.totalExpPoints ?? 0}',
                    Colors.green.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Settings / Menu
          FadeInUp(
            delay: const Duration(milliseconds: 100),
            child: _buildMenuTile(
              theme,
              LucideIcons.trophy,
              l.get('viewGlobalRanking'),
              colorScheme.secondary,
              onTap: () => context.push('/leaderboard'),
            ),
          ),
          const SizedBox(height: 12),
          if (_user?.isAdminBypass == true) ...[
            FadeInUp(
              delay: const Duration(milliseconds: 150),
              child: _buildMenuTile(
                theme,
                LucideIcons.shield,
                'Superadmin Panel',
                Colors.redAccent,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const SuperadminPanelScreen()),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (isOrganizer || _user?.userCategory == 'Organizer') ...[
            FadeInUp(
              delay: const Duration(milliseconds: 200),
              child: _buildMenuTile(
                theme,
                LucideIcons.plusCircle,
                l.get('createNewEvent'),
                Colors.green.shade600,
                onTap: () {
                  if (_user?.isOrganizerApproved == true) {
                    context.push('/create-event');
                  } else {
                    context.push('/request-organizer');
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            FadeInUp(
              delay: const Duration(milliseconds: 250),
              child: _buildMenuTile(
                theme,
                LucideIcons.users,
                'Manage Workspace Team',
                Colors.blue.shade600,
                onTap: () {
                  context.push('/workspace-directory');
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Gamification Level Up Card
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: Builder(
              builder: (context) {
                final xp = _user?.totalExpPoints ?? 0;
                final currentLevel = (xp ~/ 100) + 1;
                final progress = (xp % 100) / 100;

                return InkWell(
                  onTap: () => context.push('/xp-guide'),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.primary.withAlpha(50),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withAlpha(10),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.amber.withAlpha(30),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.zap,
                                color: Colors.amber,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.get('levelUpYourProfile'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${l.get('level')} $currentLevel  •  ${xp % 100}/100 XP',
                                    style: TextStyle(
                                      color: theme.textTheme.bodyMedium?.color,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              LucideIcons.chevronRight,
                              size: 20,
                              color: Colors.grey,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: colorScheme.primary.withAlpha(20),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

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

          if (_user != null)
            if (_selectedTab == 0)
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: context.read<FirestoreService>().getUserBadges(
                  _user!.uid,
                ),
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
                            const SizedBox(height: 4),
                            Text(
                              l.get('attendToEarnBadges'),
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 12,
                              ),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
              !_user!.isUserPremiumOrUnlocked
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
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Certificate privacy toggle
                        _buildCertificatePrivacyTile(context),
                        const SizedBox(height: 12),
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: context
                              .read<FirestoreService>()
                              .getUserCertificatesStream(_user!.uid),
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
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Attend events and scan tickets to earn certificates',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 12,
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
                                final certHash =
                                    cert['hash'] as String? ?? 'N/A';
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
                                  child: Material(color: Colors.transparent, child: ListTile(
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
                                  )),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    )
            else
              StreamBuilder<List<Post>>(
                stream: context.read<FirestoreService>().getUserPostsStream(
                  _user!.uid,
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
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: colorScheme.primary
                                          .withAlpha(50),
                                      child: Text(
                                        post.userName[0].toUpperCase(),
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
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
          const SizedBox(height: 24),

          // Interests
          Text(
            l.get('myInterests'),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.get('feedPersonalized'),
            style: TextStyle(color: Colors.grey.shade500),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: _allInterests.map((interest) {
              final isSelected = _selectedInterests.contains(interest);
              return FilterChip(
                label: Text(l.getCategoryName(interest)),
                selected: isSelected,
                onSelected: (_) => _toggleInterest(interest),
                selectedColor: colorScheme.primary.withAlpha(30),
                checkmarkColor: colorScheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    ThemeData theme,
    IconData icon,
    String label,
    String value,
    Color color,
  ) => Container(
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
    decoration: BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.grey.withAlpha(40)),
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
      ],
    ),
  );

  Widget _buildMenuTile(
    ThemeData theme,
    IconData icon,
    String title,
    Color color, {
    required VoidCallback onTap,
  }) => InkWell(
    onTap: () {
      HapticFeedback.lightImpact();
      onTap();
    },
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(40)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 16),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
          ),
          const Spacer(),
          Icon(LucideIcons.chevronRight, color: color),
        ],
      ),
    ),
  );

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
}
