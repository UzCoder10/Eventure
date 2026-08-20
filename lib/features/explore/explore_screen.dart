import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/event.dart';
import '../../core/models/post.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import '../events/widgets/event_card.dart';
import '../../core/widgets/glass_avatar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  String _selectedCategory = 'All';
  final _categories = [
    'All',
    'IT & Technology',
    'Business & Startups',
    'Sport & Health',
    'Art & Culture',
    'Education & Science',
    'Volunteering & Community',
    'Entertainment & Media',
  ];

  // ── Cached Streams (Null-Safe) ──
  Stream<List<Event>>? _eventsStream;
  Stream<List<UserModel>>? _leaderboardStream;
  Stream<List<Post>>? _globalPostsStream;

  @override
  void initState() {
    super.initState();
    final firestoreService = Provider.of<FirestoreService>(
      context,
      listen: false,
    );
    _eventsStream = firestoreService.getEventsStream();
    _leaderboardStream = firestoreService.getLeaderboardStream();
    _globalPostsStream = firestoreService.getGlobalPostsStream();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final activeUser = context.watch<FirebaseAuthService>().cachedUserProfile;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Image.asset(
                'assets/images/app_logo.png',
                height: 32,
                width: 32,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              Text(
                l.get('eventure'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(LucideIcons.sparkles, color: Colors.amber),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                final profile = context
                    .read<FirebaseAuthService>()
                    .cachedUserProfile;
                if (profile != null && profile.isUserPremiumOrUnlocked) {
                  context.push('/ai-chat');
                } else {
                  context.push('/premium-paywall?isLimitBreach=true');
                }
              },
            ),
            // ── Live Notification Bell ────────────────────────────────────
            Builder(
              builder: (ctx) {
                final uid = ctx.read<FirebaseAuthService>().currentUser?.uid;
                if (uid == null) {
                  return IconButton(
                    icon: const Icon(LucideIcons.bell),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.push('/settings');
                    },
                  );
                }
                return StreamBuilder<int>(
                  stream: ctx
                      .read<FirestoreService>()
                      .getUnreadNotificationCount(uid),
                  builder: (context, snapshot) {
                    final count = snapshot.data ?? 0;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          icon: Icon(
                            count > 0 ? LucideIcons.bellRing : LucideIcons.bell,
                            color: count > 0 ? colorScheme.primary : null,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push('/settings');
                          },
                        ),
                        if (count > 0)
                          Positioned(
                            right: 6,
                            top: 6,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.scaffoldBackgroundColor,
                                  width: 1.5,
                                ),
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                count > 9 ? '9+' : '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: InkWell(
                onTap: () => context.push('/profile'),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: colorScheme.primary.withAlpha(30),
                  child: Icon(
                    LucideIcons.user,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
          elevation: 0,
            bottom: TabBar(
              labelColor: colorScheme.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: colorScheme.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: [
                Tab(text: l.get('events')),
                Tab(text: l.get('community')),
              ],
            ),
        ),
        body: TabBarView(
          children: [_buildEventsFeed(context), _buildCommunityFeed(context)],
        ),
        floatingActionButton: activeUser != null
            ? Padding(
                // Tugmani shaffof nav bardan yuqoriga ko'tarish uchun padding
                padding: const EdgeInsets.only(bottom: 85.0),
                child: FloatingActionButton.extended(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    _handleCreateEventTap(context, activeUser, l);
                  },
                  backgroundColor: colorScheme.primary,
                  icon: const Icon(LucideIcons.plus, color: Colors.white),
                  label: Text(
                    l.get('createEvent'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildEventsFeed(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final activeUser = context.watch<FirebaseAuthService>().cachedUserProfile;
    final isOrganizer = activeUser?.isOrganizerApproved == true;

    return StreamBuilder<List<Event>>(
      stream: _eventsStream,
      builder: (context, snapshot) {
        final events = snapshot.data ?? [];
        final isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
            events.isEmpty;
        final filteredEvents = _selectedCategory == 'All'
            ? events
            : events.where((e) => e.category == _selectedCategory).toList();
        debugPrint(
          '🎯 UI received ${events.length} events, filtered to ${filteredEvents.length} for category: $_selectedCategory',
        );

        return RepaintBoundary(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 16),
                sliver: SliverToBoxAdapter(
                  child: FadeInDown(
                    delay: const Duration(milliseconds: 100),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: _categories.map((category) {
                          final isSelected = _selectedCategory == category;
                          final label = category == 'All'
                              ? l.get('all')
                              : l.getCategoryName(category);
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(label),
                              selected: isSelected,
                              showCheckmark: true,
                              checkmarkColor: Colors.white,
                              onSelected: (selected) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _selectedCategory = category;
                                });
                              },
                              selectedColor: colorScheme.primary,
                              backgroundColor: Colors.transparent,
                              side: BorderSide(
                                color: isSelected
                                    ? Colors.transparent
                                    : Colors.grey.withAlpha(50),
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : theme.textTheme.bodyMedium?.color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
              if (isLoading)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Shimmer.fromColors(
                        baseColor: theme.colorScheme.surface,
                        highlightColor: theme.scaffoldBackgroundColor,
                        child: Container(
                          height: 120,
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    childCount: 5,
                  ),
                )
              else if (filteredEvents.isEmpty)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary.withAlpha(25),
                          colorScheme.secondary.withAlpha(15),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: colorScheme.primary.withAlpha(40),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withAlpha(30),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isOrganizer ? LucideIcons.calendarPlus : LucideIcons.calendarX,
                            size: 40,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.locale.languageCode == 'uz'
                              ? 'Hozircha faol tadbirlar yo\'q'
                              : (l.locale.languageCode == 'ru'
                                  ? 'Пока нет активных мероприятий'
                                  : 'No active events yet'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isOrganizer
                              ? (l.locale.languageCode == 'uz'
                                  ? 'Ilk tadbirni yaratib, jamoangiz va hamjamiyatingizni yig\'ing yoki AI orqali yaratib ko\'ring!'
                                  : (l.locale.languageCode == 'ru'
                                      ? 'Создайте первое мероприятие и соберите свое сообщество!'
                                      : 'Be the first to create an event and bring your community together!'))
                              : (l.locale.languageCode == 'uz'
                                  ? 'Yangi tadbirlarni kutib qoling yoki o\'zingiz Tashkilotchi bo\'lish uchun ariza topshiring!'
                                  : (l.locale.languageCode == 'ru'
                                      ? 'Следите за новыми мероприятиями или подайте заявку на статус Организатора!'
                                      : 'Stay tuned for new events or apply to become an Organizer!')),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.center,
                          children: isOrganizer
                              ? [
                                  ElevatedButton.icon(
                                    icon: const Icon(LucideIcons.plus, size: 16),
                                    label: Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'Tadbir Yaratish'
                                          : (l.locale.languageCode == 'ru'
                                              ? 'Создать мероприятие'
                                              : 'Create Event'),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      _handleCreateEventTap(context, activeUser, l);
                                    },
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(LucideIcons.sparkles, size: 16),
                                    label: Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'AI Event Creator'
                                          : 'AI Event Creator',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      context.push('/ai-event-creator');
                                    },
                                  ),
                                ]
                              : [
                                  ElevatedButton.icon(
                                    icon: const Icon(LucideIcons.award, size: 16),
                                    label: Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'Tashkilotchi Bo\'lish'
                                          : (l.locale.languageCode == 'ru'
                                              ? 'Стать организатором'
                                              : 'Become an Organizer'),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      if (activeUser != null) {
                                        _showOrganizerGuardDialog(context, activeUser, l);
                                      }
                                    },
                                  ),
                                  OutlinedButton.icon(
                                    icon: const Icon(LucideIcons.compass, size: 16),
                                    label: Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'Hublarni Izlash'
                                          : (l.locale.languageCode == 'ru'
                                              ? 'Смотреть хабы'
                                              : 'Explore Hubs'),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: () {
                                      HapticFeedback.mediumImpact();
                                      context.push('/hubs');
                                    },
                                  ),
                                ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  key: ValueKey(_selectedCategory),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final event = filteredEvents[index];
                    return RepaintBoundary(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: EventCard(
                          event: event,
                          onTap: () =>
                              context.push('/event-detail/${event.id}'),
                        ),
                      ),
                    );
                  }, childCount: filteredEvents.length),
                ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommunityFeed(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: FadeInDown(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.trendingUp,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.get('trendingOrganizers'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: StreamBuilder<List<UserModel>>(
            stream: _leaderboardStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox(height: 100);
              final users = snapshot.data!
                  .where((u) => u.role == 'organizer')
                  .take(5)
                  .toList();
              if (users.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 120,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final initials = user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : '?';
                    return FadeInRight(
                      delay: Duration(milliseconds: 100 * index),
                      child: GestureDetector(
                        onTap: () =>
                            context.push('/public-profile/${user.uid}'),
                        child: Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: theme.cardColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GlassAvatar(
                                imageUrl: user.profileImageUrl,
                                initials: initials,
                                radius: 24,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                user.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${user.followersCount} ${l.get('followersText')}',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: FadeInDown(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.award,
                    color: Colors.orange.shade400,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.get('topParticipants'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: StreamBuilder<List<UserModel>>(
            stream: _leaderboardStream,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox(height: 100);
              final users = snapshot.data!
                  .where((u) => u.role == 'participant')
                  .take(8)
                  .toList();
              if (users.isEmpty) return const SizedBox.shrink();
              return SizedBox(
                height: 100,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final initials = user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : '?';
                    return FadeInRight(
                      delay: Duration(milliseconds: 100 * index),
                      child: GestureDetector(
                        onTap: () =>
                            context.push('/public-profile/${user.uid}'),
                        child: Container(
                          width: 80,
                          margin: const EdgeInsets.only(right: 12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GlassAvatar(
                                imageUrl: user.profileImageUrl,
                                initials: initials,
                                radius: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                user.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${user.totalExpPoints} XP',
                                style: TextStyle(
                                  color: Colors.green.shade600,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: FadeInUp(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.messageSquare,
                    color: colorScheme.secondary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.get('recentReviews'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        StreamBuilder<List<Post>>(
          stream: _globalPostsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final posts = snapshot.data ?? [];
            if (posts.isEmpty) {
              return SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l.get('noCommunityPosts'),
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ),
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final post = posts[index];
                  return FadeInUp(
                    delay: Duration(milliseconds: 50 * index),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.cardColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () async {
                            if (post.eventId.isEmpty) return;
                            HapticFeedback.lightImpact();
                            final firestore = context.read<FirestoreService>();
                            final event = await firestore.getEventById(post.eventId);

                            if (!context.mounted) return;

                            if (event != null) {
                              context.push('/event-detail', extra: event);
                            } else {
                              final deletedAt = post.eventDeletedAt ?? post.createdAt;
                              final now = DateTime.now();
                              final daysDiff = now.difference(deletedAt).inDays;

                              if (daysDiff >= 3) {
                                await firestore.deleteReviewPost(post.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l.locale.languageCode == 'uz'
                                            ? 'Ushbu tadbir 3 kundan ortiq oldin o\'chirilgani sababli sharh ham o\'chirildi.'
                                            : (l.locale.languageCode == 'ru'
                                                ? 'Мероприятие было удалено более 3 дней назад, отзыв также был удален.'
                                                : 'Event was deleted over 3 days ago, so this review was removed.'),
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'Ushbu tadbir o\'chirilgan (3 kundan so\'ng ushbu sharh ham avtomatik o\'chiriladi).'
                                          : (l.locale.languageCode == 'ru'
                                              ? 'Мероприятие удалено (отзыв будет автоматически удален через 3 дня).'
                                              : 'This event was deleted (review will be auto-removed after 3 days).'),
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: colorScheme.primary.withAlpha(
                                        30,
                                      ),
                                      backgroundImage: post.userAvatarUrl.isNotEmpty
                                          ? CachedNetworkImageProvider(
                                              parseStorageUrl(post.userAvatarUrl),
                                            )
                                          : null,
                                      child: post.userAvatarUrl.isEmpty
                                          ? Text(
                                              post.userName.isNotEmpty
                                                  ? post.userName[0].toUpperCase()
                                                  : 'U',
                                              style: TextStyle(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            post.userName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'Rating: ${post.rating}/5  •  ${post.eventTitle}',
                                            style: TextStyle(
                                              color: Colors.orange.shade400,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      LucideIcons.chevronRight,
                                      size: 18,
                                      color: Colors.grey.shade400,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(post.text, style: const TextStyle(height: 1.4)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }, childCount: posts.length),
              ),
            );
          },
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
      ],
    );
  }

  void _handleCreateEventTap(
    BuildContext context,
    UserModel? user,
    AppLocalizations l,
  ) {
    if (user == null) return;
    if (user.isOrganizerApproved) {
      context.push('/create-event');
    } else {
      _showOrganizerGuardDialog(context, user, l);
    }
  }

  void _showOrganizerGuardDialog(
    BuildContext context,
    UserModel user,
    AppLocalizations l,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPending = user.status == 'pending_organizer';

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: theme.brightness == Brightness.dark
              ? const Color(0xFF1E293B).withValues(alpha: 0.95)
              : Colors.white.withValues(alpha: 0.95),
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPending ? LucideIcons.clock : LucideIcons.shieldAlert,
                    size: 36,
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l.get('organizerVerificationRequired'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  isPending
                      ? l.get('applicationPendingDescShort')
                      : l.get('organizerVerificationRequiredDesc'),
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          l.get('close'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    if (!isPending) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.push('/request-organizer');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            l.get('applyNow'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
