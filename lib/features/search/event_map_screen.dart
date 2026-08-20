import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../core/services/firestore_service.dart';
import '../../core/models/event.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Maps Uzbekistan region names to approximate coordinates.
const Map<String, LatLng> _regionCoordinates = {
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

/// Dark mode map styling (Midnight Navy)
const String _darkMapStyle = '''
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

class EventMapScreen extends StatefulWidget {
  const EventMapScreen({super.key});

  @override
  State<EventMapScreen> createState() => _EventMapScreenState();
}

class _EventMapScreenState extends State<EventMapScreen> {
  GoogleMapController? _mapController;
  Event? _selectedEvent;

  // Default center: Uzbekistan
  static const _uzbekistanCenter = LatLng(41.3775, 64.5853);

  LatLng? _parseCoordinates(String location) {
    try {
      final parts = location.split(',');
      if (parts.length == 2) {
        final lat = double.tryParse(parts[0].trim());
        final lng = double.tryParse(parts[1].trim());
        if (lat != null && lng != null) {
          return LatLng(lat, lng);
        }
      }
    } catch (_) {}
    return null;
  }

  Set<Marker> _buildMarkers(List<Event> events, ColorScheme colorScheme) {
    final markers = <Marker>{};
    for (final event in events) {
      if (event.isOnline) continue;
      
      LatLng? coords;
      if (event.lat != null && event.lng != null) {
        coords = LatLng(event.lat!, event.lng!);
      } else {
        coords = _parseCoordinates(event.location) ?? _regionCoordinates[event.location];
      }
      
      if (coords == null) continue;

      // Offset slightly for overlapping markers in same region
      final offset = events.where((e) {
        if (e.isOnline) return false;
        final eCoords = (e.lat != null && e.lng != null)
            ? LatLng(e.lat!, e.lng!)
            : (_parseCoordinates(e.location) ?? _regionCoordinates[e.location]);
        return eCoords?.latitude == coords?.latitude && eCoords?.longitude == coords?.longitude;
      }).toList().indexOf(event);

      final adjustedCoords = LatLng(
        coords.latitude + (offset * 0.002),
        coords.longitude + (offset * 0.002),
      );

      markers.add(Marker(
        markerId: MarkerId(event.id),
        position: adjustedCoords,
        infoWindow: InfoWindow.noText,
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() => _selectedEvent = event);
        },
      ));
    }
    return markers;
  }

  Future<void> _goToMyLocation() async {
    final l = AppLocalizations.of(context);
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.get('locationDisabled'))));
      }
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.get('locationDenied'))));
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.get('locationDenied'))));
      }
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(position.latitude, position.longitude),
        zoom: 13,
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final firestoreService = Provider.of<FirestoreService>(context);
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('eventMap'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: StreamBuilder<List<ConnectivityResult>>(
        stream: Connectivity().onConnectivityChanged,
        builder: (context, connectivitySnapshot) {
          final connResults = connectivitySnapshot.data ?? [];
          final isOffline = connResults.isNotEmpty && connResults.every((r) => r == ConnectivityResult.none);

          if (isOffline) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(LucideIcons.wifiOff, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text(
                      l.get('noInternetForMap'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            );
          }

          return StreamBuilder<List<Event>>(
            stream: firestoreService.getEventsStream(),
            builder: (context, snapshot) {
              final events = snapshot.data ?? [];
              final markers = _buildMarkers(events, colorScheme);

              return Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: const CameraPosition(
                      target: _uzbekistanCenter,
                      zoom: 5.5,
                    ),
                    markers: markers,
                    style: isDark ? _darkMapStyle : null,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    onTap: (_) => setState(() => _selectedEvent = null),
                  ),

                  // Locate Me button
                  Positioned(
                    bottom: _selectedEvent != null ? 180 : 24,
                    right: 16,
                    child: FloatingActionButton(
                      mini: true,
                      heroTag: 'locate_me',
                      backgroundColor: colorScheme.primary,
                      onPressed: _goToMyLocation,
                      child: const Icon(LucideIcons.locate, color: Colors.white, size: 20),
                    ),
                  ),

                  // Mini Event Card
                  if (_selectedEvent != null)
                    Positioned(
                      bottom: 24,
                      left: 16,
                      right: 16,
                      child: _MiniEventCard(
                        event: _selectedEvent!,
                        onTap: () => context.push('/event-detail/${_selectedEvent!.id}'),
                        onClose: () => setState(() => _selectedEvent = null),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _MiniEventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final VoidCallback onClose;

  const _MiniEventCard({required this.event, required this.onTap, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Material(
      borderRadius: BorderRadius.circular(20),
      elevation: 8,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: () { HapticFeedback.lightImpact(); onTap(); },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 140,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colorScheme.primary.withAlpha(40)),
          ),
          child: Row(
            children: [
              // Image
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
                child: SizedBox(
                  width: 120,
                  height: 140,
                  child: event.imageUrl.startsWith('http')
                      ? CachedNetworkImage(
                          imageUrl: event.imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
                              ),
                            ),
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: colorScheme.primary.withAlpha(30),
                            child: Icon(LucideIcons.image, color: colorScheme.primary.withAlpha(80), size: 40),
                          ),
                        )
                      : Container(
                          color: colorScheme.primary.withAlpha(30),
                          child: Icon(LucideIcons.image, color: colorScheme.primary.withAlpha(80), size: 40),
                        ),
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(event.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(LucideIcons.mapPin, size: 14, color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Flexible(child: Text(event.displayLocation, style: TextStyle(color: Colors.grey.shade500, fontSize: 13), overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(LucideIcons.zap, size: 14, color: colorScheme.secondary),
                        const SizedBox(width: 4),
                        Text('+${event.expPoints} EXP', style: TextStyle(color: colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 12)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: colorScheme.primary, borderRadius: BorderRadius.circular(10)),
                          child: Text(l.get('viewDetails'), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
              // Close button
              Padding(
                padding: const EdgeInsets.only(right: 8, top: 8),
                child: Align(
                  alignment: Alignment.topRight,
                  child: InkWell(
                    onTap: onClose,
                    borderRadius: BorderRadius.circular(20),
                    child: Icon(LucideIcons.x, size: 18, color: Colors.grey.shade400),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
