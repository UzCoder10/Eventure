import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import 'package:animate_do/animate_do.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/event.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import '../events/widgets/event_card.dart';

class MyEventsScreen extends StatefulWidget {
  const MyEventsScreen({super.key});

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  late Stream<List<Event>> _registeredEventsStream;
  late Stream<List<Event>> _hostingEventsStream;
  late Stream<UserModel?> _userProfileStream;
  bool _isInit = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final authService = Provider.of<FirebaseAuthService>(context, listen: false);
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      final userId = authService.currentUser?.uid;
      
      _userProfileStream = authService.userProfileStream;
      if (userId != null) {
        _registeredEventsStream = firestoreService.getRegisteredEventsStream(userId);
        _hostingEventsStream = firestoreService.getHostedEventsStream(userId);
      }
      _isInit = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final authService = Provider.of<FirebaseAuthService>(context);
    final userId = authService.currentUser?.uid;

    if (userId == null) return Scaffold(body: Center(child: Text(AppLocalizations.of(context).get('pleaseSignIn'))));

    return StreamBuilder<UserModel?>(
      stream: _userProfileStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final user = snapshot.data;
        final isOrganizer = user?.role == 'organizer';

        if (isOrganizer) {
          return _buildOrganizerView(context, userId);
        } else {
          return _buildParticipantView(context, userId);
        }
      },
    );
  }

  Widget _buildOrganizerView(BuildContext context, String userId) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.get('myEvents'), style: const TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              tooltip: l.get('aiEventCreator'),
              icon: const Icon(LucideIcons.sparkles, color: Colors.amber),
              onPressed: () => context.push('/ai-event-creator'),
            ),
          ],
          elevation: 0,
          bottom: TabBar(
            labelColor: theme.colorScheme.primary, unselectedLabelColor: Colors.grey,
            indicatorColor: theme.colorScheme.primary,
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [Tab(text: l.get('attending')), Tab(text: l.get('hosting'))],
          ),
        ),
        body: TabBarView(
          children: [
            _buildStreamedList(
              context, 
              _registeredEventsStream, 
              l.get('noRegisteredEvents')
            ),
            _buildStreamedList(
              context, 
              _hostingEventsStream, 
              l.get('noRegisteredEvents'),
              isHosting: true
            ),
          ],
        ),
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 80.0), // Padding to lift it above bottom nav bar
          child: FloatingActionButton.extended(
            onPressed: () => context.push('/ai-event-creator'),
            backgroundColor: const Color(0xFF6366F1),
            icon: const Icon(LucideIcons.sparkles, color: Colors.amber),
            label: Text(l.get('aiEventCreator'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantView(BuildContext context, String userId) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    // Using DefaultTabController for Participant Upcoming/Past
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.get('myEvents'), style: const TextStyle(fontWeight: FontWeight.bold)),
          elevation: 0,
          bottom: TabBar(
            labelColor: theme.colorScheme.primary, unselectedLabelColor: Colors.grey,
            indicatorColor: theme.colorScheme.primary,
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: [Tab(text: l.get('upcoming')), Tab(text: l.get('past'))],
          ),
        ),
        body: StreamBuilder<List<Event>>(
          stream: _registeredEventsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return _buildShimmer(context);
            
            final events = snapshot.data ?? [];
            final upcomingEvents = events.where((e) => e.date.isAfter(DateTime.now())).toList();
            final pastEvents = events.where((e) => e.date.isBefore(DateTime.now())).toList();

            return TabBarView(children: [
              _buildEventList(context, upcomingEvents, l.get('noRegisteredEvents')),
              _buildEventList(context, pastEvents, l.get('noPastEvents')),
            ]);
          },
        ),
      ),
    );
  }

  Widget _buildStreamedList(BuildContext context, Stream<List<Event>> stream, String emptyMessage, {bool isHosting = false}) {
    return StreamBuilder<List<Event>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return _buildShimmer(context);
        final events = snapshot.data ?? [];
        return _buildEventList(context, events, emptyMessage, isHosting: isHosting);
      },
    );
  }

  Widget _buildShimmer(BuildContext context) {
    final theme = Theme.of(context);
    final double bottomNavbarHeight = kBottomNavigationBarHeight;
    final double systemSafeAreaBottom = MediaQuery.of(context).padding.bottom;
    final double secureBottomPadding = bottomNavbarHeight + systemSafeAreaBottom + 32.0;

    return ListView.builder(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: secureBottomPadding),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: theme.colorScheme.surface,
          highlightColor: theme.scaffoldBackgroundColor,
          child: Container(
            height: 120,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEventList(BuildContext context, List<Event> events, String emptyMessage, {bool isHosting = false}) {
    if (events.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(LucideIcons.calendarX, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(emptyMessage, style: TextStyle(color: Colors.grey.shade500)),
        ]),
      );
    }
    final double bottomNavbarHeight = kBottomNavigationBarHeight;
    final double systemSafeAreaBottom = MediaQuery.of(context).padding.bottom;
    final double secureBottomPadding = bottomNavbarHeight + systemSafeAreaBottom + 32.0;

    return ListView.builder(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: secureBottomPadding),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        return FadeInUp(
          delay: Duration(milliseconds: 50 * index),
          child: EventCard(
            event: event,
            onTap: () => context.push('/event-detail/${event.id}'),
            isHosting: isHosting,
            onEdit: (isHosting || context.read<FirebaseAuthService>().cachedUserProfile?.role == 'admin') ? () {
              context.push('/create-event', extra: event);
            } : null,
            onDelete: (isHosting || context.read<FirebaseAuthService>().cachedUserProfile?.role == 'admin') ? () {
              final authService = Provider.of<FirebaseAuthService>(context, listen: false);
              // Simple permission check (admin bypasses _uid == organizerId)
              if (authService.currentUser?.uid == event.organizerId || authService.cachedUserProfile?.role == 'admin') {
                final firestoreService = Provider.of<FirestoreService>(context, listen: false);
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (loadingCtx) => const Center(child: CircularProgressIndicator()),
                );
                
                firestoreService.getParticipantCount(event.id).then((participantCount) {
                  if (!context.mounted) return;
                  Navigator.of(context).pop(); // Dismiss loading
                  
                  if (participantCount >= 5) {
                    showDialog(
                      context: context,
                      builder: (ctx) {
                        return AlertDialog(
                          title: Text(AppLocalizations.of(context).get('deleteEvent'), style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                          content: Text(
                            AppLocalizations.of(context).get('deleteEventWarning')
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(AppLocalizations.of(context).get('cancel')),
                            ),
                            TextButton(
                              onPressed: () {
                                firestoreService.deleteEvent(event.id);
                                Navigator.pop(ctx);
                              },
                              child: Text(AppLocalizations.of(context).get('confirm'), style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        );
                      },
                    );
                  } else {
                    showDialog(
                      context: context,
                      builder: (ctx) {
                        final dl = AppLocalizations.of(ctx);
                        return AlertDialog(
                          title: Text(dl.get('delete')),
                          content: Text(dl.get('deleteEventConfirm')),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(dl.get('close'))),
                            TextButton(
                              onPressed: () {
                                firestoreService.deleteEvent(event.id);
                                Navigator.pop(ctx);
                              },
                              child: Text(dl.get('delete'), style: const TextStyle(color: Colors.red)),
                            ),
                          ],
                        );
                      },
                    );
                  }
                }).catchError((e) {
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                  debugPrint("Error fetching participant count: $e");
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppLocalizations.of(context).get('onlyOwnerDelete'))),
                );
              }
            } : null,
          ),
        );
      },
    );
  }
}
