import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/services/firestore_service.dart';
import '../../core/models/event.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import '../events/widgets/event_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final _searchController = TextEditingController();
  final _selectedTags = <String>{};
  String? _selectedRegion;
  late TabController _tabController;

  // ── Cached Streams (Zero-Lag) ──
  late Stream<List<Event>> _eventsStream;
  late Stream<List<UserModel>> _allUsersStream;
  bool _isInit = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      final firestoreService = Provider.of<FirestoreService>(context, listen: false);
      _eventsStream = firestoreService.getEventsStream();
      _allUsersStream = firestoreService.searchUsersStream('');
      _isInit = true;
    }
  }

  final _tags = [
    'IT & Technology',
    'Business & Startups',
    'Sport & Health',
    'Art & Culture',
    'Education & Science',
    'Volunteering & Community',
    'Entertainment & Media',
  ];
  final _regions = [
    'Xorazm', 'Toshkent', 'Nukus', 'Samarqand', 'Sirdaryo',
    'Farg\'ona', 'Buxoro', 'Namangan', 'Andijon', 'Jizzax',
    'Navoiy', 'Qashqadaryo', 'Surxondaryo',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('discover'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: colorScheme.primary, unselectedLabelColor: Colors.grey,
          indicatorColor: colorScheme.primary,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: [Tab(text: l.get('events')), Tab(text: l.get('users'))],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController, onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l.get('searchHint'), prefixIcon: const Icon(LucideIcons.search),
                filled: true, fillColor: theme.colorScheme.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () { _searchController.clear(); setState(() {}); },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildEventsTab(context),
                _buildUsersTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventsTab(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return StreamBuilder<List<Event>>(
      stream: _eventsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allEvents = snapshot.data ?? [];
        final query = _searchController.text.trim().toLowerCase();

        // Apply filters
        var filtered = allEvents.where((e) {
          final matchesQuery = query.isEmpty || e.title.toLowerCase().contains(query) || e.description.toLowerCase().contains(query);
          final matchesRegion = _selectedRegion == null ||
              e.location.contains(_selectedRegion!) ||
              e.regionId == _selectedRegion ||
              (e.isParentEvent && e.targetRegions.contains(_selectedRegion!));
          final matchesTags = _selectedTags.isEmpty || _selectedTags.contains(e.category);
          return matchesQuery && matchesRegion && matchesTags;
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Skills filter
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _tags.map((tag) {
                final isSelected = _selectedTags.contains(tag);
                return FilterChip(
                  label: Text(l.getCategoryName(tag), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : null)),
                  selected: isSelected,
                  selectedColor: colorScheme.primary,
                  onSelected: (selected) {
                    HapticFeedback.lightImpact();
                    setState(() { selected ? _selectedTags.add(tag) : _selectedTags.remove(tag); });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            // Region selector button
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  builder: (context) {
                    return ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.5,
                      ),
                      child: Container(
                        padding: EdgeInsets.only(
                          left: 24,
                          right: 24,
                          top: 24,
                          bottom: kBottomNavigationBarHeight + MediaQuery.of(context).padding.bottom + 16.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.get('selectRegion'),
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: ListView(
                                physics: const ClampingScrollPhysics(),
                                children: [
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(l.get('all'), style: TextStyle(fontWeight: _selectedRegion == null ? FontWeight.bold : FontWeight.normal)),
                                    trailing: _selectedRegion == null ? Icon(Icons.check, color: colorScheme.primary) : null,
                                    onTap: () {
                                      setState(() => _selectedRegion = null);
                                      Navigator.pop(context);
                                    },
                                  ),
                                  ..._regions.map((r) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(r, style: TextStyle(fontWeight: _selectedRegion == r ? FontWeight.bold : FontWeight.normal)),
                                    trailing: _selectedRegion == r ? Icon(Icons.check, color: colorScheme.primary) : null,
                                    onTap: () {
                                      setState(() => _selectedRegion = r);
                                      Navigator.pop(context);
                                    },
                                  )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(LucideIcons.mapPin, size: 18, color: Colors.grey),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedRegion ?? l.get('selectRegion'),
                        style: TextStyle(
                          fontSize: 15,
                          color: _selectedRegion != null
                              ? theme.textTheme.bodyLarge?.color
                              : Colors.grey.shade500,
                        ),
                      ),
                    ),
                    Icon(LucideIcons.chevronDown, size: 16, color: Colors.grey.shade500),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (query.isNotEmpty || _selectedRegion != null || _selectedTags.isNotEmpty) ...[
              Text('${l.get('results')} (${filtered.length})', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...filtered.map((event) => EventCard(event: event, onTap: () => context.push('/event-detail/${event.id}'))),
              if (filtered.isEmpty) Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Column(children: [
                  Icon(LucideIcons.searchX, size: 40, color: Colors.grey.shade400),
                  const SizedBox(height: 12),
                  Text(l.get('noMatchFilters'), style: TextStyle(color: Colors.grey.shade500)),
                ])),
              ),
            ],
            const SizedBox(height: 32),
          ]),
        );
      },
    );
  }

  Widget _buildUsersTab(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final query = _searchController.text.trim().toLowerCase();

    return StreamBuilder<List<UserModel>>(
      stream: _allUsersStream,
      builder: (context, snapshot) {
        // Show loading spinner while waiting for the initial data
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        // If user hasn't typed, show hint
        if (query.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(LucideIcons.users, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(l.get('searchUsersHint'), style: TextStyle(color: Colors.grey.shade500)),
            ]),
          );
        }

        final allUsers = snapshot.data ?? [];
        final users = allUsers.where((u) =>
            u.fullName.toLowerCase().contains(query) ||
            u.username.toLowerCase().contains(query)).toList();

        if (users.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(LucideIcons.userX, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(l.get('noMatchFilters'), style: TextStyle(color: Colors.grey.shade500)),
            ]),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 100),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            final initials = user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U';

            return Material(
              color: Colors.transparent,
              child: ListTile(
                leading: user.profileImageUrl.isNotEmpty
                  ? CircleAvatar(backgroundImage: CachedNetworkImageProvider(parseStorageUrl(user.profileImageUrl)))
                  : CircleAvatar(backgroundColor: theme.colorScheme.primary.withAlpha(50), child: Text(initials, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold))),
                title: Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('@${user.username} • ${user.role == "organizer" ? l.get("organizer") : l.get("participant")}', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                trailing: const Icon(LucideIcons.chevronRight, size: 20, color: Colors.grey),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/public-profile/${user.uid}');
                },
              ),
            );
          },
        );
      },
    );
  }
}
