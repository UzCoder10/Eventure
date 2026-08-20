import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:add_2_calendar/add_2_calendar.dart' as add2cal;
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/services/event_matchmaking_service.dart';
import '../../core/models/event.dart';
import '../../core/models/post.dart';
import '../../core/models/user_model.dart';
import '../../core/widgets/glass_avatar.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../core/l10n/app_localizations.dart';
import 'widgets/countdown_timer_widget.dart';

class EventDetailScreen extends StatefulWidget {
  final String eventId;
  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  String? _uid;
  String? _selectedRegion;
  List<Event> _childOverrides = [];
  StreamSubscription? _overridesSub;
  bool _initializedOverrides = false;

  @override
  void dispose() {
    _overridesSub?.cancel();
    super.dispose();
  }

  static const Map<String, LatLng> _regionCoordinates = {
    'Toshkent': LatLng(41.2995, 69.2401),
    'Xorazm': LatLng(41.5500, 60.6333),
    'Buxoro': LatLng(39.7745, 64.4286),
    'Samarqand': LatLng(39.6542, 66.9597),
    'Namangan': LatLng(40.9983, 71.6726),
    'Andijon': LatLng(40.7821, 72.3442),
    'Farg\'ona': LatLng(40.3834, 71.7870),
    'Jizzax': LatLng(40.1158, 67.8422),
    'Navoiy': LatLng(40.0844, 65.3792),
    'Qashqadaryo': LatLng(38.8628, 65.8000),
    'Surxondaryo': LatLng(37.2365, 67.2783),
    'Sirdaryo': LatLng(40.8386, 68.6650),
    'Nukus': LatLng(42.4628, 59.6035),
  };

  static const String _darkMapStyle = '''
  [
    {"elementType": "geometry", "stylers": [{"color": "#0F172A"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#8B98B3"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#0F172A"}]},
    {"featureType": "administrative", "elementType": "geometry", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.country", "elementType": "geometry.stroke", "stylers": [{"color": "#334155"}]},
    {"featureType": "administrative.province", "elementType": "geometry.stroke", "stylers": [{"color": "#1E293B"}]},
    {"featureType": "landscape", "elementType": "geometry", "stylers": [{"color": "#0F172A"}]},
    {"featureType": "poi", "stylers": [{"visibility": "off"}]},
    {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#1E293B"}]},
    {"featureType": "road", "elementType": "geometry.stroke", "stylers": [{"color": "#0F172A"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#1E293B"}]},
    {"featureType": "transit", "stylers": [{"visibility": "off"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#0B1120"}]},
    {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#334155"}]}
  ]
  ''';

  String _formatEventDate(DateTime date, String langCode) {
    final monthsEn = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final monthsUz = [
      'Yan',
      'Fev',
      'Mar',
      'Apr',
      'May',
      'Iyun',
      'Iyul',
      'Avg',
      'Sen',
      'Okt',
      'Noy',
      'Dek',
    ];
    final monthsRu = [
      'Янв',
      'Фев',
      'Мар',
      'Апр',
      'Май',
      'Июн',
      'Июл',
      'Авг',
      'Сен',
      'Окт',
      'Ноя',
      'Дек',
    ];

    String monthStr = monthsEn[date.month - 1];
    if (langCode == 'uz') monthStr = monthsUz[date.month - 1];
    if (langCode == 'ru') monthStr = monthsRu[date.month - 1];

    return '${date.day} $monthStr, ${date.year}';
  }

  String _formatEventTime(Event event, String langCode) {
    final date = event.date;
    final weekdaysEn = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final weekdaysUz = [
      'Dushanba',
      'Seshanba',
      'Chorshanba',
      'Payshanba',
      'Juma',
      'Shanba',
      'Yakshanba',
    ];
    final weekdaysRu = [
      'Понедельник',
      'Вторник',
      'Среда',
      'Четверг',
      'Пятница',
      'Суббота',
      'Воскресенье',
    ];

    String weekdayStr = weekdaysEn[date.weekday - 1];
    if (langCode == 'uz') weekdayStr = weekdaysUz[date.weekday - 1];
    if (langCode == 'ru') weekdayStr = weekdaysRu[date.weekday - 1];

    if (event.localStartTime == null || event.localStartTime!.isEmpty) {
      return weekdayStr;
    }

    final start = event.localStartTime!;
    final end = (event.localEndTime != null && event.localEndTime!.isNotEmpty)
        ? ' - ${event.localEndTime}'
        : '';
    return '$weekdayStr • $start$end';
  }

  Widget _buildGlassmorphicInfoRow(
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.black.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  LucideIcons.calendar,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatEventDate(event.date, l.locale.languageCode),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      _formatEventTime(event, l.locale.languageCode),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              if (event.localStartTime != null &&
                  event.localStartTime!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.clock,
                        color: colorScheme.secondary,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${event.localStartTime!}${event.localEndTime != null && event.localEndTime!.isNotEmpty ? " - ${event.localEndTime!}" : ""}',
                        style: TextStyle(
                          color: colorScheme.secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 0.5),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.mapPin,
                  color: Colors.red,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.isOnline
                          ? l.get('onlineEvent')
                          : event.displayLocation,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      event.isOnline
                          ? l.get('onlineEventNoMap')
                          : (event.location == 'Online'
                                ? 'Virtual space'
                                : 'Uzbekistan, ${event.displayLocation}'),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEventMapCard(
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    final isUz = l.locale.languageCode == 'uz';
    final isRu = l.locale.languageCode == 'ru';
    final openInMapsText = isUz
        ? 'Xaritada ochish'
        : (isRu ? 'Открыть на карте' : 'Open in Maps');

    if (event.isOnline) {
      return Container(
        margin: const EdgeInsets.only(top: 8, bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.05),
          ),
        ),
        child: Row(
          children: [
            Icon(LucideIcons.globe, color: colorScheme.secondary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.get('onlineEvent'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.get('onlineEventNoMap'),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    bool isValidLatLng(double? lat, double? lng) {
      if (lat == null || lng == null) return false;
      return lat >= -90.0 && lat <= 90.0 && lng >= -180.0 && lng <= 180.0;
    }

    final hasValidCoords =
        isValidLatLng(event.lat, event.lng) ||
        (event.regionId != null &&
            _regionCoordinates.containsKey(event.regionId)) ||
        _regionCoordinates.containsKey(event.location);

    final coordinates = isValidLatLng(event.lat, event.lng)
        ? LatLng(event.lat!, event.lng!)
        : (_regionCoordinates[event.regionId ?? ''] ??
              _regionCoordinates[event.location] ??
              const LatLng(41.2995, 69.2401));

    if (!hasValidCoords) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            l.get('eventLocationOnMap'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                colors: [theme.cardColor, colorScheme.primary.withAlpha(20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: colorScheme.primary.withAlpha(30)),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.map,
                    color: colorScheme.primary.withAlpha(120),
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      event.location.isNotEmpty
                          ? event.location
                          : 'Region/Location not specified',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'No precise coordinates set',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          l.get('eventLocationOnMap'),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.05),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                AbsorbPointer(
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: coordinates,
                      zoom: 12,
                    ),
                    markers: {
                      Marker(
                        markerId: MarkerId(event.id),
                        position: coordinates,
                      ),
                    },
                    style: theme.brightness == Brightness.dark
                        ? _darkMapStyle
                        : null,
                    zoomControlsEnabled: false,
                    myLocationEnabled: false,
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: false,
                  ),
                ),
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => _showMapZoomDialog(
                        event,
                        coordinates,
                        theme,
                        colorScheme,
                        l,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.3),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _openInMaps(
                            coordinates.latitude,
                            coordinates.longitude,
                            event.title,
                          );
                        },
                        icon: const Icon(LucideIcons.navigation, size: 14),
                        label: Text(
                          openInMapsText,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.75),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _shareEventLocation(event);
                        },
                        icon: const Icon(
                          LucideIcons.share2,
                          size: 14,
                          color: Colors.white,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.75),
                          padding: const EdgeInsets.all(8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.cardColor.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.withAlpha(20)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.maximize2,
                              size: 14,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l.get('tapToZoom'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showMapZoomDialog(
    Event event,
    LatLng coordinates,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    HapticFeedback.mediumImpact();
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              width: double.infinity,
              height: MediaQuery.of(context).size.height * 0.65,
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: coordinates,
                      zoom: 14,
                    ),
                    markers: {
                      Marker(
                        markerId: MarkerId(event.id),
                        position: coordinates,
                        infoWindow: InfoWindow(
                          title: event.title,
                          snippet: event.location,
                        ),
                      ),
                    },
                    style: theme.brightness == Brightness.dark
                        ? _darkMapStyle
                        : null,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                    zoomControlsEnabled: true,
                  ),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: FloatingActionButton(
                      mini: true,
                      heroTag: 'close_map_dialog_btn',
                      backgroundColor: theme.cardColor,
                      child: Icon(
                        LucideIcons.x,
                        color: theme.colorScheme.onSurface,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      color: theme.cardColor,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.mapPin,
                                  size: 14,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    event.location,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${coordinates.latitude.toStringAsFixed(5)}, ${coordinates.longitude.toStringAsFixed(5)}',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 11,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _isApplied = false;
  bool _hasAttended = false;
  List<String> _targetInterests = [];
  final List<String> _preferenceCategories = [
    'Software',
    'AI/ML',
    'Mobile Dev',
    'Cybersecurity',
    'Web Dev',
    'Cloud',
    'Travel',
    'Gaming',
    'Fitness',
    'Music',
    'Photography',
    'Art',
    'Fintech',
    'Edtech',
    'SaaS',
    'Venture Capital',
    'Pitching',
    'Bootstrapping',
    'UI/UX',
    'Graphic Design',
    'Motion Design',
    'Product Design',
    'Figma',
    '3D Art',
    'Marketing',
    'Product Management',
    'Entrepreneurship',
    'Sales',
    'Strategy',
    'Finance',
    'Yoga',
    'Meditation',
    'Mental Health',
    'Nutrition',
    'Mindfulness',
    'Biohacking',
  ];

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _checkRegistration();
  }

  Future<void> _checkRegistration() async {
    if (_uid != null) {
      final isReg = await context.read<FirestoreService>().isUserRegistered(
        widget.eventId,
        _uid!,
      );

      // Also check attendance
      bool attended = false;
      try {
        final doc = await FirebaseFirestore.instance
            .collection('events')
            .doc(widget.eventId)
            .collection('attendees')
            .doc(_uid)
            .get();
        if (doc.exists) attended = doc.data()?['attended'] == true;
      } catch (e) {
        // ignore
      }

      if (mounted) {
        setState(() {
          _isApplied = isReg;
          _hasAttended = attended;
        });
      }
    }
  }

  void _listenToOverrides(String parentId) {
    _overridesSub?.cancel();
    _overridesSub = context
        .read<FirestoreService>()
        .getChildEventsStream(parentId)
        .listen((events) {
          if (mounted) {
            setState(() {
              _childOverrides = events;
            });
          }
        });
  }

  bool _isLocalCoordinator = false;
  String? _coordinatorRegion;
  bool _checkingCoordinator = false;
  bool _isMentorOrOrganizer = false;
  bool _isExporting = false;

  bool _isUserAuthorizedOrganizer(Event event) {
    if (_uid == null) return false;
    if (_uid == event.createdBy ||
        _uid == event.organizerId ||
        event.authorizedCoordinators.contains(_uid)) {
      return true;
    }
    final role = context.read<FirebaseAuthService>().cachedUserProfile?.role;
    if (role == 'admin') return true;
    if (_isMentorOrOrganizer) return true;
    return false;
  }

  Future<void> _exportAttendanceReport(Event event) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final firestoreService = context.read<FirestoreService>();
      final attendees = await firestoreService.getCheckedInAttendeesProfiles(
        event.id,
      );

      if (attendees.isEmpty) {
        if (mounted) {
          Navigator.pop(context); // Dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).get('noCheckedInAttendeesFound')),
            ),
          );
        }
        setState(() => _isExporting = false);
        return;
      }

      var excel = Excel.createExcel();
      var sheet = excel.sheets[excel.getDefaultSheet()!];

      sheet!.appendRow([
        TextCellValue('Name'),
        TextCellValue('Email'),
        TextCellValue('Check-in Time'),
        TextCellValue('Earned XP'),
      ]);

      for (var row in attendees) {
        sheet.appendRow([
          TextCellValue(row['name'] ?? ''),
          TextCellValue(row['email'] ?? ''),
          TextCellValue(row['checkInTime'] ?? ''),
          IntCellValue(row['xp'] ?? 50),
        ]);
      }

      final fileBytes = excel.save();
      final directory = await getApplicationDocumentsDirectory();
      final cleanTitle = event.title.replaceAll(RegExp(r'[^\w\s\-]'), '_');
      final path = "${directory.path}/Attendance_$cleanTitle.xlsx";

      final file = File(path);
      await file.create(recursive: true);
      await file.writeAsBytes(fileBytes!);

      if (mounted) {
        Navigator.pop(context); // Dismiss loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context).get('reportExportedTo')}: $path'),
            action: SnackBarAction(
              label: 'Share',
              onPressed: () async {
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(path)],
                    text: 'Eventure Attendance Report - ${event.title}',
                    subject: 'Eventure Attendance Report',
                  ),
                );
              },
            ),
          ),
        );
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: 'Eventure Attendance Report - ${event.title}',
            subject: 'Eventure Attendance Report',
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Dismiss loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context).get('failedToExportReport')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isExporting = false);
    }
  }

  void _showAnnouncementDialog(Event event) {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final l = AppLocalizations.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          top: 24,
          left: 24,
          right: 24,
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Draft Regional push blast',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Target Region: ${event.regionId == null || event.regionId == 'National / Default' || event.regionId == 'National' ? l.get('nationalDefault') : event.regionId}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Announcement Title',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Title is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: bodyCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Announcement Message',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Message body is required'
                    : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.pop(ctx);

                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (loadingCtx) =>
                            const Center(child: CircularProgressIndicator()),
                      );

                      try {
                        final firestoreService = context
                            .read<FirestoreService>();
                        await firestoreService.sendPushAnnouncement(
                          eventId: event.id,
                          title: titleCtrl.text.trim(),
                          body: bodyCtrl.text.trim(),
                          regionId: event.regionId ?? 'National',
                          senderId: _uid!,
                        );

                        if (mounted) {
                          Navigator.pop(context); // Dismiss loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Push blast successfully transmitted to target geofence!',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          Navigator.pop(context); // Dismiss loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Failed to transmit push blast: $e',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    }
                  },
                  icon: const Icon(LucideIcons.send, size: 18),
                  label: const Text(
                    'Send Push Blast',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkCoordinatorStatus(String orgId) async {
    if (_checkingCoordinator || _uid == null || orgId.isEmpty) return;
    _checkingCoordinator = true;
    final firestore = context.read<FirestoreService>();
    final org = await firestore.getOrganization(orgId);
    if (org != null && mounted) {
      String? matchedRegion;
      org.regionalCoordinators.forEach((reg, userUid) {
        if (userUid == _uid) matchedRegion = reg;
      });
      if (matchedRegion == null && org.teamMembers.containsKey(_uid)) {
        matchedRegion = org.teamRegions[_uid];
      }

      final role = org.teamMembers[_uid]?.toLowerCase();
      final isMentorOrOrg =
          role == 'mentor' ||
          role == 'organizer' ||
          (_uid != null && org.isNationalOwner(_uid!));

      setState(() {
        if (matchedRegion != null) {
          _isLocalCoordinator = true;
          _coordinatorRegion = matchedRegion;
        }
        _isMentorOrOrganizer = isMentorOrOrg;
      });
    }
  }

  Future<void> _toggleApplication(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) async {
    HapticFeedback.mediumImpact();
    if (_uid == null) return;

    if (event.registrationDeadline != null &&
        DateTime.now().isAfter(event.registrationDeadline!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l.locale.languageCode == 'uz'
                ? 'Ro\'yxatdan o\'tish muddati yakunlandi'
                : (l.locale.languageCode == 'ru'
                      ? 'Срок регистрации истек'
                      : 'Registration deadline expired'),
          ),
        ),
      );
      return;
    }

    if (_isApplied) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l.get('cancelApplication')),
          content: Text(AppLocalizations.of(context).get('confirmCancelRegistration')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.get('cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await firestore.unregisterFromEvent(event.id, _uid!);
                if (mounted) setState(() => _isApplied = false);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade500,
              ),
              child: Text(
                l.get('cancelApplication'),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    } else {
      if (event.accessGateCode != null && event.accessGateCode!.isNotEmpty) {
        _showAccessGateDialog(event, firestore, l);
      } else {
        _proceedWithRegistration(event, firestore, l);
      }
    }
  }

  Future<void> _proceedWithRegistration(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) async {
    // ignore: unnecessary_null_comparison
    if (event.registrationQuestions != null &&
        event.registrationQuestions.isNotEmpty) {
      final success = await context.push('/registration-form', extra: event);
      if (success == true && mounted) {
        setState(() => _isApplied = true);
        _showQRTicket(context, event);
      }
    } else {
      await firestore.registerForEvent(event.id, _uid!);
      if (mounted) {
        setState(() => _isApplied = true);
        _showQRTicket(context, event);
      }
    }
  }

  void _showReviewSheet(BuildContext context, Event event, AppLocalizations l) {
    int rating = 5;
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final theme = Theme.of(ctx);
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 24,
              right: 24,
              top: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.get('writeReview'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (index) => IconButton(
                      icon: Icon(
                        index < rating ? LucideIcons.star : LucideIcons.star,
                        color: index < rating
                            ? Colors.orange.shade400
                            : Colors.grey.shade300,
                        size: 32,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setModalState(() => rating = index + 1);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: l.get('description'),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      final userProfile = context
                          .read<FirebaseAuthService>()
                          .cachedUserProfile;
                      final post = Post(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        userId: _uid!,
                        userName: userProfile?.fullName ?? 'User',
                        userAvatarUrl: userProfile?.profileImageUrl ?? '',
                        eventId: event.id,
                        eventTitle: event.title,
                        text: controller.text.trim(),
                        rating: rating,
                        createdAt: DateTime.now(),
                      );
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);
                      await context.read<FirestoreService>().submitReviewPost(
                        post,
                      );
                      if (mounted) {
                        navigator.pop();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(AppLocalizations.of(context).get('reviewSubmitted')),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      l.get('submitReview'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    ).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _showQRTicket(BuildContext context, Event event) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
    final qrData = 'eventure://ticket?user=$uid&event=${event.id}';
    final l = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.ticket, size: 32, color: colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  l.get('yourTicket'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.title,
                  style: TextStyle(color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 200,
                    eyeStyle: QrEyeStyle(
                      eyeShape: QrEyeShape.circle,
                      color: colorScheme.primary,
                    ),
                    dataModuleStyle: QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.circle,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l.get('presentCode'),
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.calendarPlus,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.locale.languageCode == 'uz'
                                  ? 'Taqvimga qo\'shish'
                                  : (l.locale.languageCode == 'ru'
                                        ? 'Добавить в календарь'
                                        : 'Add to Calendar'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l.locale.languageCode == 'uz'
                                  ? 'Tadbirni taqvimingizga qo\'shing'
                                  : (l.locale.languageCode == 'ru'
                                        ? 'Синхронизируйте с календарем'
                                        : 'Sync to your calendar'),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _syncToCalendar(event);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          l.locale.languageCode == 'uz'
                              ? 'Qo\'shish'
                              : (l.locale.languageCode == 'ru'
                                    ? 'Добавить'
                                    : 'Add'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(l.get('close')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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

  Future<void> _openInMaps(double lat, double lng, String eventTitle) async {
    final cleanTitle = Uri.encodeComponent(eventTitle);
    Uri? uri;
    if (Platform.isAndroid) {
      uri = Uri.tryParse('geo:$lat,$lng?q=$lat,$lng($cleanTitle)');
    } else if (Platform.isIOS) {
      uri = Uri.tryParse('https://maps.apple.com/?q=$lat,$lng');
    }

    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      final webUri = Uri.tryParse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
      );
      if (webUri != null && await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _shareEventLocation(Event event) async {
    final langCode = AppLocalizations.of(context).locale.languageCode;
    final formattedDate = _formatEventDate(event.date, langCode);
    final districtText = event.districtId ?? '';
    final lat = event.lat;
    final lng = event.lng;

    final mapUrl = (lat != null && lng != null)
        ? 'https://www.google.com/maps/search/?api=1&query=$lat,$lng'
        : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(event.location)}';

    final shareMessage = langCode == 'uz'
        ? 'Tadbir: ${event.title}\nSana: $formattedDate\nHudud: $districtText\nManzil: ${event.location}\nJoylashuv xaritada: $mapUrl'
        : (langCode == 'ru'
              ? 'Мероприятие: ${event.title}\nДата: $formattedDate\nРегион: $districtText\nАдрес: ${event.location}\nМестоположение на карте: $mapUrl'
              : 'Event: ${event.title}\nDate: $formattedDate\nRegion: $districtText\nLocation: ${event.location}\nMap Location: $mapUrl');

    await SharePlus.instance.share(ShareParams(text: shareMessage));
  }

  Future<void> _syncToCalendar(Event event) async {
    try {
      DateTime startDate = event.date;
      DateTime endDate = startDate.add(const Duration(hours: 2));

      if (event.localStartTime != null && event.localStartTime!.isNotEmpty) {
        try {
          final parts = event.localStartTime!.split(':');
          final startHour = int.parse(parts[0]);
          final startMin = int.parse(parts[1]);
          startDate = DateTime(
            event.date.year,
            event.date.month,
            event.date.day,
            startHour,
            startMin,
          );
        } catch (_) {}
      }

      if (event.localEndTime != null && event.localEndTime!.isNotEmpty) {
        try {
          final parts = event.localEndTime!.split(':');
          final endHour = int.parse(parts[0]);
          final endMin = int.parse(parts[1]);
          endDate = DateTime(
            startDate.year,
            startDate.month,
            startDate.day,
            endHour,
            endMin,
          );
          if (endDate.isBefore(startDate) ||
              endDate.isAtSameMomentAs(startDate)) {
            endDate = endDate.add(const Duration(days: 1));
          }
        } catch (_) {}
      } else {
        endDate = startDate.add(const Duration(hours: 2));
      }

      final calEvent = add2cal.Event(
        title: event.title,
        description: event.description.isNotEmpty
            ? event.description
            : 'Eventure Event - ${event.title}',
        location:
            (event.localAddressDescription != null &&
                event.localAddressDescription!.isNotEmpty)
            ? event.localAddressDescription!
            : event.location,
        startDate: startDate,
        endDate: endDate,
        iosParams: const add2cal.IOSParams(reminder: Duration(minutes: 30)),
      );

      await add2cal.Add2Calendar.addEvent2Cal(calEvent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).locale.languageCode == 'uz'
                  ? 'Taqvim ilovasi ochilmoqda...'
                  : (AppLocalizations.of(context).locale.languageCode == 'ru'
                        ? 'Открытие календаря...'
                        : 'Opening calendar app...'),
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildSocialButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        onPressed: () {
          HapticFeedback.lightImpact();
          onPressed();
        },
      ),
    );
  }

  Widget _buildMatchmakingTab(
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    if (!_isApplied) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.02),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: theme.brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.05),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.lock,
                    size: 36,
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l.get('networkingLocked'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  l.get('registerToUnlockMatchmaking'),
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    height: 1.5,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final activeUser = context.watch<FirebaseAuthService>().cachedUserProfile;
    if (activeUser == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final matchmakingService = EventMatchmakingService(
      context.read<FirestoreService>(),
    );

    return Column(
      children: [
        // ── Preferences Bar ──
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    LucideIcons.sliders,
                    size: 18,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.get('networkingPreferences'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _showMatchmakingPreferencesSheet(
                  context,
                  activeUser,
                  l,
                  theme,
                  colorScheme,
                ),
                icon: const Icon(LucideIcons.edit3, size: 14),
                label: const Text(
                  'Configure',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),

        // ── Matches List ──
        Expanded(
          child: FutureBuilder<List<MatchmakerResult>>(
            future: matchmakingService.getMatches(
              eventId: event.id,
              currentUser: activeUser,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('${AppLocalizations.of(context).get('anErrorOccurred')} ${snapshot.error}'));
              }

              final matches = snapshot.data ?? [];

              // Apply target interests dynamic filtering
              final filteredMatches = _targetInterests.isEmpty
                  ? matches
                  : matches.where((match) {
                      return match.peer.interests.any((interest) {
                        return _targetInterests.any(
                          (t) =>
                              t.toLowerCase().trim() ==
                              interest.toLowerCase().trim(),
                        );
                      });
                    }).toList();

              if (filteredMatches.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.users,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.get('noMatchesFound'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                itemCount: filteredMatches.length,
                itemBuilder: (context, index) {
                  final match = filteredMatches[index];
                  final peer = match.peer;
                  final peerInitials = peer.fullName
                      .split(' ')
                      .map((e) => e.isNotEmpty ? e[0] : '')
                      .take(2)
                      .join()
                      .toUpperCase();

                  return GestureDetector(
                    onTap: () => _showPeerPreviewSheet(
                      context,
                      peer,
                      match,
                      l,
                      theme,
                      colorScheme,
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.black.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.brightness == Brightness.dark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.04),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  context.push('/public-profile/${peer.uid}');
                                },
                                child: GlassAvatar(
                                  imageUrl: peer.profileImageUrl,
                                  initials: peerInitials.isNotEmpty
                                      ? peerInitials
                                      : 'P',
                                  radius: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        context.push(
                                          '/public-profile/${peer.uid}',
                                        );
                                      },
                                      child: Text(
                                        peer.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '@${peer.username}',
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${match.score} ${l.get('sharedInterests')}',
                                  style: TextStyle(
                                    color: colorScheme.secondary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (match.sharedInterests.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: match.sharedInterests
                                  .map(
                                    (interest) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary.withValues(
                                          alpha: 0.08,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        interest,
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showMatchmakingPreferencesSheet(
    BuildContext context,
    UserModel currentUser,
    AppLocalizations l,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    List<String> tempUserInterests = List.from(currentUser.interests);
    List<String> tempTargetInterests = List.from(_targetInterests);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l.get('networkingPreferences'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Question 1: Update own interests
                    Text(
                      l.get('updateOwnInterests'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _preferenceCategories.map((interest) {
                        final isSelected = tempUserInterests.any(
                          (i) =>
                              i.toLowerCase().trim() ==
                              interest.toLowerCase().trim(),
                        );
                        return FilterChip(
                          label: Text(interest),
                          selected: isSelected,
                          onSelected: (selected) {
                            HapticFeedback.lightImpact();
                            setModalState(() {
                              if (selected) {
                                tempUserInterests.add(interest);
                              } else {
                                tempUserInterests.removeWhere(
                                  (i) =>
                                      i.toLowerCase().trim() ==
                                      interest.toLowerCase().trim(),
                                );
                              }
                            });
                          },
                          selectedColor: colorScheme.primary.withValues(
                            alpha: 0.2,
                          ),
                          checkmarkColor: colorScheme.primary,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // Question 2: Specific interests in others
                    Text(
                      l.get('lookingForInterests'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _preferenceCategories.map((interest) {
                        final isSelected = tempTargetInterests.any(
                          (i) =>
                              i.toLowerCase().trim() ==
                              interest.toLowerCase().trim(),
                        );
                        return FilterChip(
                          label: Text(interest),
                          selected: isSelected,
                          onSelected: (selected) {
                            HapticFeedback.lightImpact();
                            setModalState(() {
                              if (selected) {
                                tempTargetInterests.add(interest);
                              } else {
                                tempTargetInterests.removeWhere(
                                  (i) =>
                                      i.toLowerCase().trim() ==
                                      interest.toLowerCase().trim(),
                                );
                              }
                            });
                          },
                          selectedColor: colorScheme.secondary.withValues(
                            alpha: 0.2,
                          ),
                          checkmarkColor: colorScheme.secondary,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () async {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(ctx);

                          // Save own interests to Firestore
                          await context
                              .read<FirestoreService>()
                              .updateUserInterests(
                                currentUser.uid,
                                tempUserInterests,
                              );

                          // Save target interests to state
                          setState(() {
                            _targetInterests = tempTargetInterests;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          l.get('savePreferences'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showPeerPreviewSheet(
    BuildContext context,
    UserModel peer,
    MatchmakerResult match,
    AppLocalizations l,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    final initials = peer.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar
              GlassAvatar(
                imageUrl: peer.profileImageUrl,
                initials: initials.isNotEmpty ? initials : 'P',
                radius: 40,
              ),
              const SizedBox(height: 16),
              // Name & Username
              Text(
                peer.fullName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              Text(
                '@${peer.username}',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              ),
              const SizedBox(height: 16),
              // Category/Role Badge
              if (peer.userCategory.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    peer.userCategory,
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              // Bio
              if (peer.bio.isNotEmpty) ...[
                Text(
                  peer.bio,
                  style: TextStyle(color: Colors.grey.shade600, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
              ],

              // Shared Interests count
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${match.score} ${l.get('sharedInterests')}',
                  style: TextStyle(
                    color: colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Stylized Row of brand socials (LinkedIn, GitHub, Telegram, Instagram)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (peer.linkedIn.isNotEmpty)
                    _buildSocialButton(
                      icon: LucideIcons.linkedin,
                      color: const Color(0xFF0077B5),
                      onPressed: () => _launchLinkedIn(peer.linkedIn),
                    ),
                  if (peer.gitHub.isNotEmpty)
                    _buildSocialButton(
                      icon: LucideIcons.github,
                      color: isDark ? Colors.white : Colors.black,
                      onPressed: () => _launchURL(peer.gitHub),
                    ),
                  if (peer.telegram.isNotEmpty)
                    _buildSocialButton(
                      icon: LucideIcons.send,
                      color: const Color(0xFF0088CC),
                      onPressed: () => _launchTelegram(peer.telegram),
                    ),
                  if (peer.instagram.isNotEmpty)
                    _buildSocialButton(
                      icon: LucideIcons.instagram,
                      color: const Color(0xFFE1306C),
                      onPressed: () {
                        var url = peer.instagram.trim();
                        if (!url.startsWith('http')) {
                          url = 'https://instagram.com/$url';
                        }
                        _launchURL(url);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Button to view full profile
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/public-profile/${peer.uid}');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Full Profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDynamicAvatarStack(List<UserModel> users) {
    if (users.isEmpty) return const SizedBox.shrink();
    final displayCount = users.length > 4 ? 4 : users.length;
    final stackWidth = 28.0 + (displayCount - 1) * 16.0;

    return SizedBox(
      width: stackWidth,
      height: 32,
      child: Stack(
        clipBehavior: Clip.none,
        children: List.generate(displayCount, (index) {
          final user = users[index];
          final initials = user.fullName.isNotEmpty
              ? user.fullName
                    .split(' ')
                    .map((e) => e.isNotEmpty ? e[0] : '')
                    .take(2)
                    .join()
                    .toUpperCase()
              : 'U';

          return Positioned(
            left: index * 16.0,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black, width: 1.5),
              ),
              child: GlassAvatar(
                imageUrl: user.profileImageUrl,
                initials: initials,
                radius: 14,
              ),
            ),
          );
        }),
      ),
    );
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firestoreService = Provider.of<FirestoreService>(context);
    final l = AppLocalizations.of(context);
    _uid = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<Event?>(
      stream: firestoreService.getEventStream(widget.eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            snapshot.data == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final event =
            snapshot.data ??
            Event(
              id: '',
              title: 'Not Found',
              date: DateTime.now(),
              location: '',
              category: '',
              isOnline: false,
            );

        if (event.id.isNotEmpty) {
          if (!_initializedOverrides) {
            _initializedOverrides = true;
            final parentId = event.parentEventId ?? event.id;
            if (parentId.isNotEmpty) {
              _listenToOverrides(parentId);
            }
          }
          if (event.organizationId.isNotEmpty && !_checkingCoordinator) {
            _checkCoordinatorStatus(event.organizationId);
          }
        }

        // Active event override resolution
        Event activeEvent = event;
        if (_selectedRegion != null &&
            _selectedRegion != 'National / Default') {
          final matched = _childOverrides.firstWhere(
            (e) => e.regionId == _selectedRegion,
            orElse: () => event,
          );
          if (matched.id.isNotEmpty && matched.id != event.id) {
            activeEvent = matched;
          }
        }

        return Scaffold(
          body: PremiumBackground(
            child: DefaultTabController(
              length: 4,
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  SliverAppBar(
                    expandedHeight: 250,
                    pinned: true,
                    backgroundColor: colorScheme.primary,
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          Hero(
                            tag: 'event_image_${event.id}',
                            child: Material(
                              color: Colors.transparent,
                              child: event.imageUrl.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: event.imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Center(
                                        child: CircularProgressIndicator(
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                colorScheme.primary,
                                              ),
                                        ),
                                      ),
                                      errorWidget: (_, _, _) => Container(
                                        color: colorScheme.primary.withAlpha(
                                          50,
                                        ),
                                        child: Center(
                                          child: Icon(
                                            LucideIcons.image,
                                            size: 80,
                                            color: colorScheme.primary
                                                .withAlpha(100),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary.withAlpha(
                                          50,
                                        ),
                                      ),
                                      child: Center(
                                        child: Icon(
                                          LucideIcons.image,
                                          size: 80,
                                          color: colorScheme.primary.withAlpha(
                                            100,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withAlpha(150),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            right: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        event.title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if ((event.eventType == 'ExternalLink' ||
                                            event.eventType ==
                                                'Announcement') &&
                                        event.registrationDeadline != null) ...[
                                      const SizedBox(width: 12),
                                      CountdownTimerWidget(
                                        registrationDeadline:
                                            event.registrationDeadline!,
                                      ),
                                    ],
                                  ],
                                ),
                                if (event.organizerName.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        LucideIcons.building,
                                        size: 14,
                                        color: Colors.white.withAlpha(200),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${l.get("createdBy")} ${event.organizerName}',
                                        style: TextStyle(
                                          color: Colors.white.withAlpha(200),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (activeEvent.hasVerifiedCertificate)
                            const Positioned(
                              top: kToolbarHeight + 16,
                              right: 16,
                              child: _ShimmeringBadge(),
                            ),
                        ],
                      ),
                    ),
                    leading: IconButton(
                      icon: const Icon(
                        LucideIcons.arrowLeft,
                        color: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    actions: [
                      if (_uid != null &&
                          (_uid == event.createdBy ||
                              _uid == event.organizerId ||
                              event.authorizedCoordinators.contains(_uid) ||
                              context
                                      .watch<FirebaseAuthService>()
                                      .cachedUserProfile
                                      ?.role ==
                                  'admin')) ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: IconButton(
                            icon: const Icon(
                              LucideIcons.edit3,
                              color: Colors.white,
                            ),
                            tooltip: l.get('editEvent'),
                            onPressed: () =>
                                context.push('/create-event', extra: event),
                          ),
                        ),
                      ],
                      if (context
                              .watch<FirebaseAuthService>()
                              .cachedUserProfile
                              ?.role ==
                          'admin') ...[
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: IconButton(
                            icon: const Icon(
                              LucideIcons.trash2,
                              color: Colors.white,
                            ),
                            tooltip: 'Admin Delete',
                            onPressed: () {
                              showDialog(
                                context: context,
                                barrierDismissible: false,
                                builder: (loadingCtx) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );

                              firestoreService
                                  .getParticipantCount(event.id)
                                  .then((participantCount) {
                                    if (!context.mounted) return;
                                    Navigator.of(
                                      context,
                                    ).pop(); // Dismiss loading

                                    if (participantCount >= 5) {
                                      showDialog(
                                        context: context,
                                        builder: (ctx) {
                                          return AlertDialog(
                                            title: const Text(
                                              "Tadbirni o'chirish",
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            content: const Text(
                                              "Bu tadbirda 5 tadan ortiq faol ishtirokchi mavjud! Uni o'chirish qatnashchilar tajribasiga salbiy ta'sir ko'rsatishi mumkin. Rostdan ham o'chirishni tasdiqlaysizmi?",
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: const Text(
                                                  "Bekor qilish",
                                                ),
                                              ),
                                              TextButton(
                                                onPressed: () {
                                                  firestoreService.deleteEvent(
                                                    event.id,
                                                  );
                                                  Navigator.pop(ctx);
                                                  Navigator.pop(context);
                                                },
                                                child: const Text(
                                                  "Tasdiqlayman",
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    } else {
                                      showDialog(
                                        context: context,
                                        builder: (ctx) {
                                          return AlertDialog(
                                            backgroundColor:
                                                theme.colorScheme.surface,
                                            title: const Text(
                                              'Admin Delete?',
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            content: const Text(
                                              'Delete this event? Cannot be undone.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx),
                                                child: Text(AppLocalizations.of(context).get('cancel')),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.red,
                                                ),
                                                onPressed: () {
                                                  firestoreService.deleteEvent(
                                                    event.id,
                                                  );
                                                  Navigator.pop(ctx);
                                                  Navigator.pop(context);
                                                },
                                                child: const Text(
                                                  'Delete Event',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      );
                                    }
                                  })
                                  .catchError((e) {
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                    }
                                    debugPrint(
                                      "Error fetching participant count: $e",
                                    );
                                  });
                            },
                          ),
                        ),
                      ],
                      if (_hasAttended)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: IconButton(
                            icon: const Icon(
                              LucideIcons.messageSquarePlus,
                              color: Colors.white,
                            ),
                            tooltip: l.get('writeReview'),
                            onPressed: () =>
                                _showReviewSheet(context, event, l),
                          ),
                        ),
                      if (_uid != null &&
                          (_uid == event.organizerId ||
                              _uid == event.createdBy ||
                              event.authorizedCoordinators.contains(_uid) ||
                              context
                                      .watch<FirebaseAuthService>()
                                      .cachedUserProfile
                                      ?.role ==
                                  'admin'))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: IconButton(
                            icon: const Icon(
                              LucideIcons.scanLine,
                              color: Colors.white,
                            ),
                            tooltip: l.get('scanAttendee'),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.push(
                                '/scan-event/${event.id}',
                                extra: event.title,
                              );
                            },
                          ),
                        ),
                      if (_uid != null &&
                          (_uid == event.organizerId ||
                              _uid == event.createdBy ||
                              event.authorizedCoordinators.contains(_uid) ||
                              context
                                      .watch<FirebaseAuthService>()
                                      .cachedUserProfile
                                      ?.role ==
                                  'admin') &&
                          event.hasQuiz)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: IconButton(
                            icon: const Icon(
                              LucideIcons.gamepad2,
                              color: Colors.white,
                            ),
                            tooltip: l.get('manageQuiz'),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.push('/quiz-builder/${event.id}');
                            },
                          ),
                        ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.push('/event-participants/${event.id}');
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                                horizontal: 4.0,
                              ),
                              child: StreamBuilder<List<UserModel>>(
                                stream: firestoreService
                                    .getEventParticipantsProfilesStream(
                                      event.id,
                                      _uid,
                                    ),
                                builder: (context, snapshot) {
                                  final users = snapshot.data ?? [];
                                  return Row(
                                    children: [
                                      if (users.isNotEmpty) ...[
                                        _buildDynamicAvatarStack(users),
                                        const SizedBox(width: 8),
                                      ],
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${users.length} ${l.get('attendeesRegistered')}',
                                              style: TextStyle(
                                                color:
                                                    theme.colorScheme.onSurface,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              l.get('seeWhoIsGoing'),
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        LucideIcons.chevronRight,
                                        size: 20,
                                        color: Colors.grey.shade400,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      LucideIcons.zap,
                                      size: 16,
                                      color: colorScheme.secondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '+${event.expPoints} EXP',
                                      style: TextStyle(
                                        color: colorScheme.secondary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withAlpha(20),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.award,
                                        size: 16,
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          event.badgeToEarn,
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // ── Region Switcher Dropdown & Override Button ──
                          Builder(
                            builder: (context) {
                              final parentRegions = event.targetRegions;
                              final availableChildRegions = _childOverrides
                                  .map((e) => e.regionId)
                                  .whereType<String>()
                                  .toList();
                              final allAvailableRegions = <String>{
                                if (event.regionId != null) event.regionId!,
                                ...parentRegions,
                                ...availableChildRegions,
                              }.toList();

                              if (allAvailableRegions.isEmpty &&
                                  !_isLocalCoordinator) {
                                return const SizedBox.shrink();
                              }

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (allAvailableRegions.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Text(
                                      l.get('selectRegionBranch'),
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    DropdownButtonFormField<String>(
                                      initialValue:
                                          _selectedRegion ??
                                          'National / Default',
                                      decoration: InputDecoration(
                                        filled: true,
                                        fillColor:
                                            theme.brightness == Brightness.dark
                                            ? Colors.white.withAlpha(10)
                                            : Colors.black.withAlpha(5),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        prefixIcon: Icon(
                                          LucideIcons.mapPin,
                                          color: colorScheme.primary,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                            ),
                                      ),
                                      items: [
                                        DropdownMenuItem<String>(
                                          value: 'National / Default',
                                          child: Text(l.get('nationalDefault')),
                                        ),
                                        ...allAvailableRegions.map(
                                          (reg) => DropdownMenuItem(
                                            value: reg,
                                            child: Text(reg),
                                          ),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        setState(() {
                                          _selectedRegion = val;
                                        });
                                      },
                                    ),
                                  ],

                                  if (_isLocalCoordinator &&
                                      _coordinatorRegion != null) ...[
                                    const SizedBox(height: 12),
                                    Builder(
                                      builder: (context) {
                                        final hasOverride =
                                            _childOverrides.any(
                                              (e) =>
                                                  e.regionId ==
                                                  _coordinatorRegion,
                                            ) ||
                                            event.regionId ==
                                                _coordinatorRegion;
                                        return InkWell(
                                          onTap: () {
                                            HapticFeedback.lightImpact();
                                            if (hasOverride) {
                                              final matched = _childOverrides
                                                  .firstWhere(
                                                    (e) =>
                                                        e.regionId ==
                                                        _coordinatorRegion,
                                                    orElse: () => event,
                                                  );
                                              context.push(
                                                '/create-event',
                                                extra: {
                                                  'editEvent': matched,
                                                  'parentEventId': event.id,
                                                  'prefilledRegion':
                                                      _coordinatorRegion,
                                                },
                                              );
                                            } else {
                                              context.push(
                                                '/create-event',
                                                extra: {
                                                  'parentEventId': event.id,
                                                  'prefilledRegion':
                                                      _coordinatorRegion,
                                                },
                                              );
                                            }
                                          },
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.primary
                                                  .withAlpha(20),
                                              border: Border.all(
                                                color: colorScheme.primary
                                                    .withAlpha(50),
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  LucideIcons.edit3,
                                                  color: colorScheme.primary,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    hasOverride
                                                        ? 'Edit local override for $_coordinatorRegion branch'
                                                        : 'Initialize local override for $_coordinatorRegion branch',
                                                    style: TextStyle(
                                                      color:
                                                          colorScheme.primary,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  LucideIcons.chevronRight,
                                                  color: colorScheme.primary,
                                                  size: 16,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                ],
                              );
                            },
                          ),
                          _buildGlassmorphicInfoRow(
                            activeEvent,
                            theme,
                            colorScheme,
                            l,
                          ),

                          // ── Organizer Dashboard Panel ──
                          if (_isUserAuthorizedOrganizer(event)) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: theme.brightness == Brightness.dark
                                    ? Colors.white.withAlpha(10)
                                    : Colors.black.withAlpha(5),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.white.withAlpha(15)
                                      : Colors.black.withAlpha(8),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        LucideIcons.shieldCheck,
                                        color: colorScheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Organizer Dashboard',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () =>
                                              _showAnnouncementDialog(
                                                activeEvent,
                                              ),
                                          icon: const Icon(
                                            LucideIcons.megaphone,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Announce',
                                            style: TextStyle(fontSize: 13),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                colorScheme.secondary,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () =>
                                              _exportAttendanceReport(
                                                activeEvent,
                                              ),
                                          icon: const Icon(
                                            LucideIcons.fileSpreadsheet,
                                            size: 16,
                                          ),
                                          label: const Text(
                                            'Export Report',
                                            style: TextStyle(fontSize: 13),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                colorScheme.primary,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // ── Quiz Section (Real-time via outer StreamBuilder<Event?>) ──
                          if (event.hasQuiz) ...[
                            const SizedBox(height: 16),
                            // Organizer: Game Control Panel
                            if (_uid == event.organizerId ||
                                _uid == event.createdBy ||
                                event.authorizedCoordinators.contains(_uid) ||
                                context
                                        .read<FirebaseAuthService>()
                                        .cachedUserProfile
                                        ?.role ==
                                    'admin')
                              Builder(
                                builder: (context) {
                                  final status = event.gameStatus;
                                  final isActive = status == 'active';
                                  final isScheduled = status == 'scheduled';
                                  final isFinished = status == 'finished';

                                  List<Color> gradColors;
                                  if (isActive) {
                                    gradColors = [
                                      Colors.green.shade400,
                                      Colors.green.shade600,
                                    ];
                                  } else if (isScheduled) {
                                    gradColors = [
                                      Colors.orange.shade400,
                                      Colors.orange.shade600,
                                    ];
                                  } else if (isFinished) {
                                    gradColors = [
                                      Colors.grey.shade500,
                                      Colors.grey.shade700,
                                    ];
                                  } else {
                                    gradColors = [
                                      colorScheme.primary,
                                      colorScheme.secondary,
                                    ];
                                  }

                                  String statusLabel;
                                  if (isActive) {
                                    statusLabel = l.get('live');
                                  } else if (isScheduled) {
                                    statusLabel = l.get('scheduled');
                                  } else if (isFinished) {
                                    statusLabel = l.get('finished');
                                  } else {
                                    statusLabel = l.get('pending');
                                  }

                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: gradColors,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(
                                              LucideIcons.gamepad2,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              l.get('quizControl'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            const Spacer(),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withAlpha(
                                                  40,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                statusLabel,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (isScheduled &&
                                            event.quizStartTime != null) ...[
                                          const SizedBox(height: 12),
                                          _QuizCountdownWidget(
                                            startTime: event.quizStartTime!,
                                            label: l.get('startsIn'),
                                            eventId: event.id,
                                            firestoreService: firestoreService,
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: () {
                                                  HapticFeedback.mediumImpact();
                                                  if (isActive) {
                                                    firestoreService
                                                        .updateGameStatus(
                                                          event.id,
                                                          'finished',
                                                        );
                                                  } else {
                                                    // "Run Now" — bypasses schedule
                                                    firestoreService.runQuizNow(
                                                      event.id,
                                                    );
                                                  }
                                                },
                                                icon: Icon(
                                                  isActive
                                                      ? LucideIcons.square
                                                      : LucideIcons.play,
                                                  size: 18,
                                                ),
                                                label: Text(
                                                  isActive
                                                      ? l.get('stopGame')
                                                      : l.get('runNow'),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Colors.white,
                                                  foregroundColor: isActive
                                                      ? Colors.red
                                                      : colorScheme.primary,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton.icon(
                                              onPressed: () => context.push(
                                                '/quiz-results/${event.id}',
                                              ),
                                              icon: const Icon(
                                                LucideIcons.trophy,
                                                size: 18,
                                              ),
                                              label: Text(l.get('results')),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white
                                                    .withAlpha(40),
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (isFinished) ...[
                                          const SizedBox(height: 8),
                                          SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton.icon(
                                              onPressed: () {
                                                HapticFeedback.lightImpact();
                                                firestoreService
                                                    .updateGameStatus(
                                                      event.id,
                                                      'pending',
                                                    );
                                              },
                                              icon: const Icon(
                                                LucideIcons.refreshCw,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              label: Text(
                                                l.get('resetGame'),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                ),
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(
                                                  color: Colors.white54,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              )
                            // Participant view
                            else if (_isApplied)
                              Builder(
                                builder: (context) {
                                  final status = event.gameStatus;

                                  if (status == 'scheduled' &&
                                      event.quizStartTime != null) {
                                    return Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.orange.shade400,
                                            Colors.orange.shade600,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                LucideIcons.calendarClock,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      l.get('quizScheduled'),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    Text(
                                                      l.get('getReady'),
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withAlpha(200),
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          _QuizCountdownWidget(
                                            startTime: event.quizStartTime!,
                                            label: l.get('startsIn'),
                                            eventId: event.id,
                                            firestoreService: firestoreService,
                                          ),
                                        ],
                                      ),
                                    );
                                  }

                                  if (status == 'active') {
                                    return TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0.95, end: 1.0),
                                      duration: const Duration(
                                        milliseconds: 800,
                                      ),
                                      curve: Curves.easeInOut,
                                      builder: (context, scale, child) =>
                                          Transform.scale(
                                            scale: scale,
                                            child: child,
                                          ),
                                      child: InkWell(
                                        onTap: () {
                                          HapticFeedback.mediumImpact();
                                          context.push(
                                            '/live-quiz/${event.id}',
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(16),
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.green.shade400,
                                                Colors.green.shade600,
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.green.withAlpha(
                                                  80,
                                                ),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                LucideIcons.gamepad2,
                                                color: Colors.white,
                                                size: 28,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      l.get('joinLiveQuiz'),
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                    Text(
                                                      l.get('quizIsLive'),
                                                      style: TextStyle(
                                                        color: Colors.white
                                                            .withAlpha(200),
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Icon(
                                                LucideIcons.arrowRight,
                                                color: Colors.white,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  if (status == 'finished') {
                                    return InkWell(
                                      onTap: () => context.push(
                                        '/quiz-results/${event.id}',
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: colorScheme.surface,
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: Colors.grey.withAlpha(50),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              LucideIcons.trophy,
                                              color: Colors.amber.shade600,
                                              size: 28,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    l.get('quizEnded'),
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                      color:
                                                          colorScheme.onSurface,
                                                    ),
                                                  ),
                                                  Text(
                                                    l.get('viewLeaderboard'),
                                                    style: TextStyle(
                                                      color:
                                                          Colors.grey.shade500,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              LucideIcons.chevronRight,
                                              color: Colors.grey.shade400,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  return const SizedBox.shrink();
                                },
                              ),
                            if (event.gameStatus == 'active' ||
                                event.gameStatus == 'finished')
                              _LiveQuizLeaderboardMatrix(eventId: event.id),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    delegate: _SliverAppBarDelegate(
                      TabBar(
                        labelColor: colorScheme.primary,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: colorScheme.primary,
                        tabs: [
                          Tab(text: l.get('about')),
                          Tab(text: l.get('timeline')),
                          Tab(text: l.get('organizers')),
                          Tab(text: l.get('findPeers')),
                        ],
                      ),
                    ),
                    pinned: true,
                  ),
                ],
                body: TabBarView(
                  children: [
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (_isApplied) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colorScheme.primary.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.calendarRange,
                                  color: colorScheme.primary,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l.locale.languageCode == 'uz'
                                            ? 'Taqvimga qo\'shish'
                                            : (l.locale.languageCode == 'ru'
                                                  ? 'Добавить в календарь'
                                                  : 'Add to Calendar'),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        l.locale.languageCode == 'uz'
                                            ? 'Tadbirni taqvimingizga sinxronlashtiring'
                                            : (l.locale.languageCode == 'ru'
                                                  ? 'Синхронизируйте мероприятие с календарем'
                                                  : 'Sync this event to your calendar'),
                                        style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    _syncToCalendar(event);
                                  },
                                  icon: const Icon(LucideIcons.plus, size: 14),
                                  label: Text(
                                    l.locale.languageCode == 'uz'
                                        ? 'Qo\'shish'
                                        : (l.locale.languageCode == 'ru'
                                              ? 'Добавить'
                                              : 'Add'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: colorScheme.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (event.isPaid) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFEAB308), Color(0xFFCA8A04)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFCA8A04).withAlpha(60),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.dollarSign,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Paid Event',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (event.paymentLink != null &&
                                          event.paymentLink!.isNotEmpty)
                                        Text(
                                          'This is a paid event. Tap "Get Link" below to register and pay.',
                                          style: TextStyle(
                                            color: Colors.white.withAlpha(220),
                                            fontSize: 11,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        Text(
                          l.get('description'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getSanitizedDescription(
                            event.description,
                            event.timeline.isNotEmpty,
                          ),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            height: 1.5,
                          ),
                        ),
                        if (event.imageAlbumUrls.isNotEmpty)
                          _EventAlbumCarousel(images: event.imageAlbumUrls),
                        if (activeEvent.isTeamRegistration && _isApplied) ...[
                          const SizedBox(height: 24),
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('events')
                                .doc(activeEvent.id)
                                .collection('teams')
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }
                              final docs = snapshot.data!.docs;
                              Map<String, dynamic>? myTeam;
                              for (final doc in docs) {
                                final data = doc.data() as Map<String, dynamic>;
                                final members = List<String>.from(
                                  data['members'] ?? [],
                                );
                                if (members.contains(_uid)) {
                                  myTeam = data;
                                  break;
                                }
                              }

                              if (myTeam == null) {
                                return const SizedBox.shrink();
                              }

                              final teamName = myTeam['name'] ?? 'Team';
                              final memberNames = List<String>.from(
                                myTeam['memberNames'] ?? [],
                              );
                              final maxSz = activeEvent.maxTeamSize ?? 5;

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: colorScheme.secondary.withAlpha(40),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          LucideIcons.users,
                                          color: colorScheme.secondary,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          l.locale.languageCode == 'uz'
                                              ? 'Sizning jamoangiz'
                                              : (l.locale.languageCode == 'ru'
                                                    ? 'Ваша команда'
                                                    : 'Your Team'),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.secondary,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme.secondary
                                                .withAlpha(40),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            '${memberNames.length}/$maxSz',
                                            style: TextStyle(
                                              color: colorScheme.secondary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      teamName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      l.locale.languageCode == 'uz'
                                          ? 'Jamoa a\'zolari:'
                                          : (l.locale.languageCode == 'ru'
                                                ? 'Состав команды:'
                                                : 'Team Members:'),
                                      style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: memberNames
                                          .map(
                                            (name) => Chip(
                                              label: Text(name),
                                              avatar: const Icon(
                                                LucideIcons.user,
                                                size: 12,
                                              ),
                                              backgroundColor:
                                                  theme.brightness ==
                                                      Brightness.dark
                                                  ? Colors.white.withAlpha(10)
                                                  : Colors.black.withAlpha(5),
                                              side: BorderSide.none,
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                        if (activeEvent.eventType == 'Educational' &&
                            activeEvent.speakers.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Text(
                            l.get('speakersPresenters'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 100,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: activeEvent.speakers.length,
                              itemBuilder: (context, index) {
                                final sp = activeEvent.speakers[index];
                                final name = sp['name'] ?? 'Speaker';
                                final title = sp['title'] ?? '';
                                final avatar = sp['avatar'] as String?;
                                final initials = name
                                    .split(' ')
                                    .map((e) => e.isNotEmpty ? e[0] : '')
                                    .take(2)
                                    .join()
                                    .toUpperCase();

                                return Container(
                                  width: 240,
                                  margin: const EdgeInsets.only(right: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: theme.brightness == Brightness.dark
                                        ? Colors.white.withValues(alpha: 0.1)
                                        : Colors.black.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: theme.brightness == Brightness.dark
                                          ? Colors.white.withValues(alpha: 0.15)
                                          : Colors.black.withValues(
                                              alpha: 0.08,
                                            ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 24,
                                        backgroundImage:
                                            (avatar != null &&
                                                avatar.startsWith('http'))
                                            ? NetworkImage(avatar)
                                            : null,
                                        child:
                                            (avatar == null ||
                                                !avatar.startsWith('http'))
                                            ? Text(
                                                initials.isNotEmpty
                                                    ? initials
                                                    : 'S',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              title,
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 11,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),
                        _buildEventMapCard(activeEvent, theme, colorScheme, l),
                        if (event.eventType != 'Normal') ...[
                          const SizedBox(height: 24),
                          Text(
                            '${_getLocalizedEventType(event.eventType, l)} ${l.get('details')}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: theme.brightness == Brightness.dark
                                  ? Colors.white.withAlpha(10)
                                  : Colors.black.withAlpha(5),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.brightness == Brightness.dark
                                    ? Colors.white.withAlpha(20)
                                    : Colors.black.withAlpha(10),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (event.eventType == 'Hackathon' ||
                                    event.eventType == 'Ideathon') ...[
                                  _buildSpecRow(
                                    LucideIcons.users,
                                    l.get('maxTeamSize'),
                                    '${event.maxTeamSize ?? "N/A"} ${l.get('members')}',
                                  ),
                                  if (event.techStackRequirements != null &&
                                      event
                                          .techStackRequirements!
                                          .isNotEmpty) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.code,
                                      l.get('techStack'),
                                      event.techStackRequirements!,
                                    ),
                                  ],
                                  const Divider(height: 20),
                                  _buildSpecRow(
                                    LucideIcons.github,
                                    l.get('submissionMethod'),
                                    (event.githubSubmissionRequired == true)
                                        ? l.get('githubRequired')
                                        : l.get('generalSubmission'),
                                  ),
                                ],
                                if (event.eventType == 'Marathon/Sports') ...[
                                  if (event.kitCollectionPoints != null &&
                                      event
                                          .kitCollectionPoints!
                                          .isNotEmpty) ...[
                                    _buildSpecRow(
                                      LucideIcons.package,
                                      l.get('kitCollection'),
                                      event.kitCollectionPoints!,
                                    ),
                                  ],
                                  if (event.trackingNumberPrefix != null &&
                                      event
                                          .trackingNumberPrefix!
                                          .isNotEmpty) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.hash,
                                      l.get('trackingPrefix'),
                                      event.trackingNumberPrefix!,
                                    ),
                                  ],
                                  const Divider(height: 20),
                                  _buildSpecRow(
                                    LucideIcons.heartHandshake,
                                    l.get('liabilityWaiver'),
                                    (event.healthDisclaimerRequired == true)
                                        ? l.get('healthDisclaimerRequired')
                                        : l.get('standardRulesApply'),
                                  ),
                                ],
                                if (event.eventType == 'Olympiad' ||
                                    event.eventType == 'Competition') ...[
                                  if (event.prizePool != null &&
                                      event.prizePool!.isNotEmpty) ...[
                                    _buildSpecRow(
                                      LucideIcons.trophy,
                                      l.get('prizePool'),
                                      event.prizePool!,
                                    ),
                                  ],
                                  if (event.olympiadSubject != null &&
                                      event.olympiadSubject!.isNotEmpty) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.bookOpen,
                                      l.get('subjectArea'),
                                      event.olympiadSubject!,
                                    ),
                                  ],
                                  if (event.scoringRubric != null &&
                                      event.scoringRubric!.isNotEmpty) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.award,
                                      l.get('scoringCriteria'),
                                      event.scoringRubric!,
                                    ),
                                  ],
                                ],
                                if (event.eventType == 'Debate') ...[
                                  if (event.debateSpeakerFormat != null &&
                                      event
                                          .debateSpeakerFormat!
                                          .isNotEmpty) ...[
                                    _buildSpecRow(
                                      LucideIcons.megaphone,
                                      l.get('speakerFormat'),
                                      event.debateSpeakerFormat!,
                                    ),
                                  ],
                                  if (event.debateMotion != null &&
                                      event.debateMotion!.isNotEmpty) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.messageSquare,
                                      l.get('motionResolution'),
                                      event.debateMotion!,
                                    ),
                                  ],
                                  if (event.debateRoundCount != null) ...[
                                    const Divider(height: 20),
                                    _buildSpecRow(
                                      LucideIcons.listOrdered,
                                      l.get('rounds'),
                                      '${event.debateRoundCount} ${l.get('totalRounds')}',
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),
                        if (event.technicalSkills.isNotEmpty) ...[
                          Text(
                            l.get('skills'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: event.technicalSkills
                                .map(
                                  (skill) => Chip(
                                    label: Text(skill),
                                    backgroundColor: colorScheme.primary
                                        .withAlpha(15),
                                    side: BorderSide.none,
                                    labelStyle: TextStyle(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 100),
                      ],
                    ),
                    // Timeline Tab View
                    Builder(
                      builder: (context) {
                        if (event.timeline.isEmpty) {
                          return Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.calendar,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  l.get('noTimelineAvailable'),
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 20,
                          ),
                          itemCount: event.timeline.length,
                          itemBuilder: (context, index) {
                            final node = event.timeline[index];
                            final time = node['time'] as String? ?? '';
                            final title = node['title'] as String? ?? '';
                            final isLast = index == event.timeline.length - 1;

                            return IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Column(
                                    children: [
                                      Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          color: colorScheme.secondary,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: colorScheme.secondary
                                                  .withValues(alpha: 0.4),
                                              blurRadius: 6,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!isLast)
                                        Expanded(
                                          child: CustomPaint(
                                            size: const Size(
                                              2,
                                              double.infinity,
                                            ),
                                            painter: _DashedLinePainter(
                                              color: Colors.grey.shade400,
                                              dashHeight: 6,
                                              dashGap: 4,
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 20.0,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? Colors.white.withValues(
                                                  alpha: 0.05,
                                                )
                                              : Colors.black.withValues(
                                                  alpha: 0.02,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color:
                                                theme.brightness ==
                                                    Brightness.dark
                                                ? Colors.white.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : Colors.black.withValues(
                                                    alpha: 0.05,
                                                  ),
                                            width: 1,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              time,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: colorScheme.primary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              title,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),

                    // Head Organizer Tab View
                    FutureBuilder<UserModel?>(
                      future: firestoreService.getUserProfile(
                        event.organizerId,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final organizer = snapshot.data;
                        if (organizer == null) {
                          return ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: Colors.grey.shade200,
                                    child: const Icon(
                                      LucideIcons.building,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          event.organizerName.isNotEmpty
                                              ? event.organizerName
                                              : 'Organizer',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                        Text(
                                          event.organizerInfo,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                l.get('trustedPartner'),
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ],
                          );
                        }

                        final initials = organizer.fullName
                            .split(' ')
                            .map((e) => e.isNotEmpty ? e[0] : '')
                            .take(2)
                            .join()
                            .toUpperCase();

                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Text(
                              l.get('headOrganizer'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: theme.brightness == Brightness.dark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.02),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.white.withValues(alpha: 0.1)
                                      : Colors.black.withValues(alpha: 0.05),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => context.push(
                                          '/public-profile/${organizer.uid}',
                                        ),
                                        child: GlassAvatar(
                                          imageUrl: organizer.profileImageUrl,
                                          initials: initials.isNotEmpty
                                              ? initials
                                              : 'O',
                                          radius: 32,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            GestureDetector(
                                              onTap: () => context.push(
                                                '/public-profile/${organizer.uid}',
                                              ),
                                              child: Text(
                                                organizer.fullName,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '@${organizer.username}',
                                              style: TextStyle(
                                                color: Colors.grey.shade500,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          LucideIcons.chevronRight,
                                          color: colorScheme.primary,
                                        ),
                                        onPressed: () => context.push(
                                          '/public-profile/${organizer.uid}',
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (organizer.bio.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Text(
                                      organizer.bio,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 14,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      if (organizer.linkedIn.isNotEmpty) ...[
                                        _buildSocialButton(
                                          icon: LucideIcons.linkedin,
                                          color: const Color(0xFF0077B5),
                                          onPressed: () => _launchLinkedIn(
                                            organizer.linkedIn,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                      ],
                                      if (organizer.gitHub.isNotEmpty) ...[
                                        _buildSocialButton(
                                          icon: LucideIcons.github,
                                          color:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : Colors.black,
                                          onPressed: () =>
                                              _launchURL(organizer.gitHub),
                                        ),
                                        const SizedBox(width: 12),
                                      ],
                                      if (organizer.socialLink.isNotEmpty) ...[
                                        _buildSocialButton(
                                          icon: LucideIcons.globe,
                                          color: colorScheme.secondary,
                                          onPressed: () =>
                                              _launchURL(organizer.socialLink),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (event.organizerInfo.isNotEmpty)
                              Text(
                                event.organizerInfo,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            const SizedBox(height: 12),
                            Text(
                              l.get('trustedPartner'),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    _buildMatchmakingTab(event, theme, colorScheme, l),
                  ],
                ),
              ),
            ),
          ),
          floatingActionButton: (event.eventType == 'ExternalLink')
              ? (event.registrationDeadline != null &&
                        DateTime.now().isAfter(event.registrationDeadline!))
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: FloatingActionButton.extended(
                                heroTag: 'external_expired_btn',
                                onPressed: null,
                                backgroundColor: Colors.grey.shade600,
                                icon: const Icon(
                                  LucideIcons.calendarX,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  l.get('registrationDeadlineExpired'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: FloatingActionButton.extended(
                                heroTag: 'external_go_btn',
                                onPressed: () => _launchURL(
                                  event.externalRegistrationUrl ?? '',
                                ),
                                backgroundColor: colorScheme.secondary,
                                icon: const Icon(
                                  LucideIcons.externalLink,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  l.get('goToSource'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (event.registrationDeadline != null)
                              CountdownTimerWidget(
                                registrationDeadline:
                                    event.registrationDeadline!,
                                isDarkBackground: false,
                              ),
                          ],
                        ),
                      )
              : (_uid == event.organizerId ||
                    _uid == event.createdBy ||
                    event.authorizedCoordinators.contains(_uid) ||
                    context
                            .read<FirebaseAuthService>()
                            .cachedUserProfile
                            ?.role ==
                        'admin')
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FloatingActionButton.extended(
                    heroTag: 'view_answers_btn',
                    onPressed: () =>
                        context.push('/participant-answers/${event.id}'),
                    backgroundColor: colorScheme.primary,
                    icon: const Icon(LucideIcons.users, color: Colors.white),
                    label: Text(
                      l.get('participantsAndAnswers'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )
              : (event.registrationDeadline != null &&
                    DateTime.now().isAfter(event.registrationDeadline!))
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: FloatingActionButton.extended(
                          heroTag: 'expired_btn',
                          onPressed: null,
                          backgroundColor: Colors.grey.shade600,
                          icon: const Icon(
                            LucideIcons.calendarX,
                            color: Colors.white,
                          ),
                          label: Text(
                            l.get('registrationDeadlineExpired'),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : (event.isPaid)
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: FloatingActionButton.extended(
                          heroTag: 'get_link_btn',
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            if (event.paymentLink != null &&
                                event.paymentLink!.isNotEmpty) {
                              String url = event.paymentLink!.trim();
                              if (!url.startsWith('http://') &&
                                  !url.startsWith('https://')) {
                                url = 'https://$url';
                              }
                              final uri = Uri.tryParse(url);
                              if (uri != null) {
                                try {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                } catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e'),
                                    ),
                                  );
                                }
                              } else {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} format'),
                                  ),
                                );
                              }
                            } else {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'No payment/registration link provided.',
                                  ),
                                ),
                              );
                            }
                          },
                          backgroundColor: const Color(0xFFEAB308),
                          icon: const Icon(
                            LucideIcons.externalLink,
                            color: Colors.black,
                          ),
                          label: Text(
                            l.get('getLink'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isApplied) ...[
                        FloatingActionButton(
                          heroTag: 'cancel_btn',
                          onPressed: () =>
                              _toggleApplication(event, firestoreService, l),
                          backgroundColor: Colors.red.shade500,
                          child: const Icon(LucideIcons.x, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                      ],
                      Expanded(
                        child: FloatingActionButton.extended(
                          heroTag: 'apply_btn',
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            if (_isApplied) {
                              _showQRTicket(context, event);
                            } else {
                              if (event.isTeamRegistration) {
                                _showTeamRegistrationOptionsDialog(
                                  event,
                                  firestoreService,
                                  l,
                                );
                              } else {
                                _toggleApplication(event, firestoreService, l);
                              }
                            }
                          },
                          backgroundColor: _isApplied
                              ? Colors.green.shade600
                              : colorScheme.secondary,
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: Icon(
                              _isApplied
                                  ? LucideIcons.qrCode
                                  : LucideIcons.check,
                              key: ValueKey<bool>(_isApplied),
                              color: Colors.white,
                            ),
                          ),
                          label: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                            child: Text(
                              _isApplied
                                  ? l.get('viewQrTicket')
                                  : l.get('applyNow'),
                              key: ValueKey<bool>(_isApplied),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        );
      },
    );
  }

  Widget _buildAvatar(double leftOffset, Color color) => Positioned(
    left: leftOffset,
    child: Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    ),
  );

  Widget _buildTimelineStepper(
    BuildContext context,
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    if (event.timeline.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Row(
          children: [
            Icon(
              LucideIcons.calendarClock,
              color: colorScheme.primary,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).get('timeline'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...event.timeline.asMap().entries.map((entry) {
          final index = entry.key;
          final node = entry.value;
          final time = node['time'] as String? ?? '';
          final title = node['title'] as String? ?? '';
          final isLast = index == event.timeline.length - 1;

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colorScheme.secondary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.secondary.withAlpha(100),
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: CustomPaint(
                          size: const Size(2, double.infinity),
                          painter: _DashedLinePainter(
                            color: Colors.grey.shade400,
                            dashHeight: 6,
                            dashGap: 4,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark
                            ? Colors.white.withAlpha(12)
                            : Colors.black.withAlpha(5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.brightness == Brightness.dark
                              ? Colors.white.withAlpha(20)
                              : Colors.black.withAlpha(10),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            time,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 13,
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
          );
        }),
      ],
    );
  }

  String _getSanitizedDescription(String desc, bool hasTimeline) {
    if (!hasTimeline || desc.isEmpty) return desc;

    final lines = desc.split('\n');
    final cleaned = <String>[];
    bool inTimeTableSection = false;

    for (final line in lines) {
      final lower = line.trim().toLowerCase();

      if (lower.contains('time table') ||
          lower.contains('timetable') ||
          lower.contains('jadval') ||
          lower.contains('tadbirlar jadvali') ||
          lower.contains('timeline:')) {
        inTimeTableSection = true;
        continue;
      }

      final isTimeLinePattern = RegExp(
        r'^\d{1,2}[:.]\d{2}',
      ).hasMatch(line.trim());
      if (inTimeTableSection && (isTimeLinePattern || lower.isEmpty)) {
        continue;
      } else if (inTimeTableSection &&
          !isTimeLinePattern &&
          line.trim().isNotEmpty) {
        inTimeTableSection = false;
      }

      cleaned.add(line);
    }

    final result = cleaned.join('\n').trim();
    return result.isNotEmpty ? result : desc;
  }

  Widget _buildSpecRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Passcode, Team and Helper Dialogs ---
  Future<void> _showAccessGateDialog(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) async {
    final controller = TextEditingController();

    bool showError = false;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                l.get('passcodeRequiredTitle'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.get('passcodeRequiredDesc'),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l.get('passcode'),
                      errorText: showError ? l.get('incorrectPasscode') : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.get('cancel')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (controller.text.trim() == event.accessGateCode) {
                      Navigator.pop(context);
                      _proceedWithRegistration(event, firestore, l);
                    } else {
                      setStateDialog(() {
                        showError = true;
                      });
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(l.get('verify')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showTeamRegistrationOptionsDialog(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            l.get('registrationType'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(l.get('teamRegistrationHelper')),
          actions: [
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _toggleApplication(event, firestore, l);
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(l.get('soloParticipation')),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showTeamWorkspaceDialog(event, firestore, l);
                    },
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(l.get('teamParticipation')),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.get('cancel')),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  void _showTeamWorkspaceDialog(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            l.get('teamSelection'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showCreateTeamDialog(event, firestore, l);
                  },
                  icon: const Icon(LucideIcons.userPlus),
                  label: Text(l.get('createTeam')),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showJoinTeamDialog(event, firestore, l);
                  },
                  icon: const Icon(LucideIcons.users),
                  label: Text(l.get('joinTeam')),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.get('cancel')),
            ),
          ],
        );
      },
    );
  }

  void _showCreateTeamDialog(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) {
    final nameCtrl = TextEditingController();
    final emailsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        bool isLoading = false;
        String? errorText;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                l.get('createTeam'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l.get('teamNameLabel'),
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: emailsCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: l.get('teammateEmailsLabel'),
                        helperText: l.get('teammateEmailsHelper'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (isLoading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.get('cancel')),
                ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            setStateDialog(() {
                              errorText = l.get('teamNameRequired');
                            });
                            return;
                          }

                          setStateDialog(() {
                            isLoading = true;
                          });

                          try {
                            final emails = emailsCtrl.text
                                .split(',')
                                .map((e) => e.trim().toLowerCase())
                                .where((e) => e.isNotEmpty)
                                .toList();

                            final List<String> memberUids = [_uid!];
                            final List<String> memberNames = [
                              context
                                      .read<FirebaseAuthService>()
                                      .cachedUserProfile
                                      ?.fullName ??
                                  'User',
                            ];

                            for (final email in emails) {
                              final userSnap = await FirebaseFirestore.instance
                                  .collection('users')
                                  .where('email', isEqualTo: email)
                                  .limit(1)
                                  .get();
                              if (userSnap.docs.isNotEmpty) {
                                final data = userSnap.docs.first.data();
                                final uid = userSnap.docs.first.id;
                                final name =
                                    data['fullName'] ??
                                    data['userName'] ??
                                    email;
                                if (!memberUids.contains(uid)) {
                                  memberUids.add(uid);
                                  memberNames.add(name);
                                }
                              }
                            }

                            final maxSz = event.maxTeamSize ?? 5;
                            if (memberUids.length > maxSz) {
                              setStateDialog(() {
                                isLoading = false;
                                errorText = l.get('maxTeamSizeExceeded');
                              });
                              return;
                            }

                            final teamId = FirebaseFirestore.instance
                                .collection('events')
                                .doc(event.id)
                                .collection('teams')
                                .doc()
                                .id;

                            await FirebaseFirestore.instance
                                .collection('events')
                                .doc(event.id)
                                .collection('teams')
                                .doc(teamId)
                                .set({
                                  'id': teamId,
                                  'name': nameCtrl.text.trim(),
                                  'members': memberUids,
                                  'memberNames': memberNames,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });

                            await firestore.registerForEvent(event.id, _uid!);

                            if (mounted) {
                              setState(() {
                                _isApplied = true;
                              });
                            }

                            if (!context.mounted) return;
                            Navigator.pop(context); // close dialog

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l.get('teamCreatedSuccessfully')),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } catch (e) {
                            setStateDialog(() {
                              isLoading = false;
                              errorText = 'Error: $e';
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(l.get('create')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showJoinTeamDialog(
    Event event,
    FirestoreService firestore,
    AppLocalizations l,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            l.get('joinTeam'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .doc(event.id)
                  .collection('teams')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      l.get('noTeamsFound'),
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: docs.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final teamDoc = docs[index].data() as Map<String, dynamic>;
                    final teamId = docs[index].id;
                    final teamName = teamDoc['name'] ?? 'Team';
                    final members = List<String>.from(teamDoc['members'] ?? []);
                    final memberNames = List<String>.from(
                      teamDoc['memberNames'] ?? [],
                    );
                    final maxSz = event.maxTeamSize ?? 5;
                    final isFull = members.length >= maxSz;

                    return ListTile(
                      title: Text(
                        teamName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${l.get('teamMembersLabel')}: ${members.length}/$maxSz\n${memberNames.join(", ")}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      trailing: ElevatedButton(
                        onPressed: isFull
                            ? null
                            : () async {
                                final myName =
                                    context
                                        .read<FirebaseAuthService>()
                                        .cachedUserProfile
                                        ?.fullName ??
                                    'User';
                                if (!members.contains(_uid!)) {
                                  members.add(_uid!);
                                  memberNames.add(myName);
                                }

                                await FirebaseFirestore.instance
                                    .collection('events')
                                    .doc(event.id)
                                    .collection('teams')
                                    .doc(teamId)
                                    .update({
                                      'members': members,
                                      'memberNames': memberNames,
                                    });

                                await firestore.registerForEvent(
                                  event.id,
                                  _uid!,
                                );

                                if (mounted) {
                                  setState(() {
                                    _isApplied = true;
                                  });
                                }

                                if (!context.mounted) return;
                                Navigator.pop(context); // close dialog

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      l.get('joinedTeamSuccessfully'),
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFull ? Colors.grey : null,
                        ),
                        child: Text(isFull ? l.get('teamFull') : l.get('join')),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.get('cancel')),
            ),
          ],
        );
      },
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _SliverAppBarDelegate(this._tabBar);
  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Container(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: _tabBar,
  );
  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) => false;
}

class _QuizCountdownWidget extends StatefulWidget {
  final DateTime startTime;
  final String label;
  final String? eventId;
  final FirestoreService? firestoreService;
  const _QuizCountdownWidget({
    required this.startTime,
    required this.label,
    this.eventId,
    this.firestoreService,
  });

  @override
  State<_QuizCountdownWidget> createState() => _QuizCountdownWidgetState();
}

class _QuizCountdownWidgetState extends State<_QuizCountdownWidget> {
  late Timer _timer;
  Duration _remaining = Duration.zero;
  bool _hasTriggeredActivation = false;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateRemaining(),
    );
  }

  void _updateRemaining() {
    final now = DateTime.now();
    if (mounted) {
      final diff = widget.startTime.isAfter(now)
          ? widget.startTime.difference(now)
          : Duration.zero;
      setState(() => _remaining = diff);

      // Auto-activate when countdown reaches zero
      if (diff == Duration.zero &&
          !_hasTriggeredActivation &&
          widget.eventId != null &&
          widget.firestoreService != null) {
        _hasTriggeredActivation = true;
        widget.firestoreService!.autoActivateQuiz(widget.eventId!);
      }
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hours = _remaining.inHours;
    final minutes = _remaining.inMinutes.remainder(60);
    final seconds = _remaining.inSeconds.remainder(60);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          _timeBox(hours.toString().padLeft(2, '0')),
          const Text(
            ' : ',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          _timeBox(minutes.toString().padLeft(2, '0')),
          const Text(
            ' : ',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          _timeBox(seconds.toString().padLeft(2, '0')),
        ],
      ),
    );
  }

  Widget _timeBox(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withAlpha(40),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      value,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        fontSize: 20,
      ),
    ),
  );
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashHeight;
  final double dashGap;
  final double strokeWidth;

  _DashedLinePainter({
    required this.color,
    this.dashHeight = 6,
    this.dashGap = 4,
    this.strokeWidth = 2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    double startY = 0;
    while (startY < size.height) {
      canvas.drawLine(
        Offset(size.width / 2, startY),
        Offset(size.width / 2, startY + dashHeight),
        paint,
      );
      startY += dashHeight + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LiveQuizLeaderboardMatrix extends StatelessWidget {
  final String eventId;
  const _LiveQuizLeaderboardMatrix({required this.eventId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firestoreService = context.read<FirestoreService>();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: firestoreService.getQuizResultsStream(eventId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final results = snapshot.data ?? [];
        if (results.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colorScheme.primary.withAlpha(30)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(5),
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
                  Icon(
                    LucideIcons.trophy,
                    color: Colors.amber.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Live Quiz Top-10',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.green.shade600,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length,
                separatorBuilder: (context, index) =>
                    Divider(color: Colors.grey.withAlpha(20)),
                itemBuilder: (context, index) {
                  final res = results[index];
                  final name = res['userName'] ?? 'Participant';
                  final score = res['score'] ?? 0;
                  final total = res['totalQuestions'] ?? 0;
                  final timeMs = res['timeTakenMs'] ?? 0;
                  final timeSec = (timeMs / 1000).toStringAsFixed(1);
                  final rank = index + 1;

                  Color? rankColor;
                  if (rank == 1) rankColor = const Color(0xFFFFD700);
                  if (rank == 2) rankColor = const Color(0xFFC0C0C0);
                  if (rank == 3) rankColor = const Color(0xFFCD7F32);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Text(
                          '#$rank',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: rankColor ?? Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '#$rank',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: rankColor ?? Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$score/$total',
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${timeSec}s',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShimmeringBadge extends StatefulWidget {
  const _ShimmeringBadge();

  @override
  State<_ShimmeringBadge> createState() => _ShimmeringBadgeState();
}

class _ShimmeringBadgeState extends State<_ShimmeringBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: const [
                Color(0xFFCA8A04),
                Color(0xFFFACC15),
                Color(0xFFCA8A04),
              ],
              stops: [0.0, _controller.value, 1.0],
            ).createShader(bounds);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.shade300, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFCA8A04).withValues(alpha: 0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.award, color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  l.get('verifiedCertificate'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

String _getLocalizedEventType(String? type, AppLocalizations l) {
  if (type == null) return '';
  switch (type) {
    case 'Normal':
      return l.get('typeNormal');
    case 'Coworking':
      return l.get('typeCoworking');
    case 'Educational':
      return l.get('typeEducational');
    case 'Olympiad':
      return l.get('typeOlympiad');
    case 'Marathon/Sports':
      return l.get('typeMarathonSports');
    case 'Competition':
      return l.get('typeCompetition');
    case 'Debate':
      return l.get('typeDebate');
    case 'Hackathon':
      return l.get('typeHackathon');
    case 'Ideathon':
      return l.get('typeIdeathon');
    case 'ExternalLink':
      return l.get('typeExternalLink');
    case 'Announcement':
      return l.get('typeAnnouncement');
    default:
      return type;
  }
}

class _EventAlbumCarousel extends StatefulWidget {
  final List<String> images;
  const _EventAlbumCarousel({required this.images});

  @override
  State<_EventAlbumCarousel> createState() => _EventAlbumCarouselState();
}

class _EventAlbumCarouselState extends State<_EventAlbumCarousel> {
  int _currentIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    if (widget.images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.image,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l.get('eventGallery'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_currentIndex + 1} / ${widget.images.length}',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (idx) {
              setState(() => _currentIndex = idx);
            },
            itemBuilder: (context, index) {
              final imageUrl = widget.images[index];
              return GestureDetector(
                onTap: () =>
                    _showFullscreenGallery(context, widget.images, index),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(30),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (ctx, url) => Container(
                        color: theme.colorScheme.surface,
                        child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (ctx, url, err) => Container(
                        color: Colors.grey.shade300,
                        child: const Icon(
                          LucideIcons.image,
                          size: 40,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.images.length, (idx) {
            final isSelected = idx == _currentIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isSelected ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.grey.withAlpha(80),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  void _showFullscreenGallery(
    BuildContext context,
    List<String> images,
    int initialIndex,
  ) {
    HapticFeedback.lightImpact();
    int activePage = initialIndex;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.black.withAlpha(240),
              insetPadding: EdgeInsets.zero,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: PageController(initialPage: initialIndex),
                    itemCount: images.length,
                    onPageChanged: (pageIdx) {
                      setDialogState(() => activePage = pageIdx);
                    },
                    itemBuilder: (context, index) {
                      return InteractiveViewer(
                        panEnabled: true,
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Center(
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.contain,
                            placeholder: (ctx, url) => const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 40,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(150),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${activePage + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 36,
                    right: 16,
                    child: IconButton(
                      icon: const Icon(
                        LucideIcons.x,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
