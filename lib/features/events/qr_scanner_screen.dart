import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/premium_widgets.dart';

class QRScannerScreen extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  const QRScannerScreen({super.key, required this.eventId, required this.eventTitle});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  bool _isAuthorized = true;
  bool _loadingEvent = true;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  void _checkPermission() async {
    final authService = context.read<FirebaseAuthService>();
    final uid = authService.currentUser?.uid;
    final firestore = context.read<FirestoreService>();
    final event = await firestore.getEventById(widget.eventId);
    if (event == null || uid == null) {
      if (mounted) {
        setState(() {
          _isAuthorized = false;
          _loadingEvent = false;
        });
      }
      return;
    }
    
    bool isAuthorized = uid == event.createdBy ||
        uid == event.organizerId ||
        event.authorizedCoordinators.contains(uid) ||
        authService.cachedUserProfile?.role == 'admin';

    if (!isAuthorized && event.organizationId.isNotEmpty) {
      final org = await firestore.getOrganization(event.organizationId);
      if (org != null) {
        final isNational = org.isNationalOwner(uid);
        final isRegional = event.regionId != null && org.isRegionalCoordinator(uid, event.regionId!);
        final isDistrict = event.districtId != null && org.isDistrictCoordinator(uid, event.districtId!);
        final teamRole = org.getTeamMemberRole(uid);
        final roleLower = teamRole?.toLowerCase();
        final isVolunteerOrAbove = roleLower == 'volunteer' || 
                                   roleLower == 'organizer' || 
                                   roleLower == 'mentor' || 
                                   roleLower == 'judge';
                                   
        if (isNational || isRegional || isDistrict || isVolunteerOrAbove) {
          isAuthorized = true;
        }
      }
    }

    if (mounted) {
      setState(() {
        _isAuthorized = isAuthorized;
        _loadingEvent = false;
      });
    }
  }

  void _handleScan(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final uri = Uri.tryParse(barcode.rawValue!);
    if (uri == null || uri.scheme != 'eventure') {
      _showResult(false, 'Invalid QR code format');
      return;
    }
    final scannedUserId = uri.queryParameters['user'];
    final scannedEventId = uri.queryParameters['event'];
    if (scannedUserId == null || scannedEventId == null) {
      _showResult(false, 'Incomplete ticket data');
      return;
    }
    if (scannedEventId != widget.eventId) {
      _showResult(false, 'Ticket does not match this event');
      return;
    }

    setState(() => _isProcessing = true);
    _controller.stop();
    final result = await context.read<FirestoreService>().checkInAttendee(eventId: widget.eventId, userId: scannedUserId);
    
    if (!mounted) return;

    if (result['success'] as bool) {
      final userProfile = await context.read<FirestoreService>().getUserProfile(scannedUserId);
      final attendeeName = userProfile?.fullName ?? 'Attendee';
      final xp = result['xp'] as int? ?? 50;
      setState(() => _isProcessing = false);
      _showResult(true, '$attendeeName checked in successfully! +$xp XP.');
    } else {
      setState(() => _isProcessing = false);
      _showResult(false, result['message'] as String);
    }
  }

  void _showResult(bool success, String message) {
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    showDialog(context: context, barrierDismissible: false, builder: (ctx) {
      final theme = Theme.of(ctx);
      final colorScheme = theme.colorScheme;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Container(width: 64, height: 64,
            decoration: BoxDecoration(color: success ? Colors.green.shade50 : Colors.red.shade50, shape: BoxShape.circle),
            child: Icon(success ? LucideIcons.checkCircle : LucideIcons.xCircle, size: 36,
              color: success ? Colors.green.shade600 : Colors.red.shade500)),
          const SizedBox(height: 20),
          Text(success ? l.get('checkInSuccessful') : l.get('checkInFailed'),
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isProcessing = false);
              _controller.start();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: success ? colorScheme.primary : Colors.grey.shade700,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(l.get('scanNext')),
          )),
        ]),
      );
    });
  }



  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildTickerItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade400,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    if (_loadingEvent) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    if (!_isAuthorized) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: Text(l.get('permissionDenied'), style: const TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.shieldAlert, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  l.get('permissionDenied'),
                  style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  l.get('notAuthorizedScan'),
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElasticScaleFeedback(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 200,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.arrowLeft, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text(l.get('back'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(l.get('scanAttendee'), style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.black, foregroundColor: Colors.white, elevation: 0),
      body: Stack(children: [
        MobileScanner(controller: _controller, onDetect: _handleScan),
        Center(child: Container(width: 260, height: 260,
          decoration: BoxDecoration(border: Border.all(color: colorScheme.primary, width: 3), borderRadius: BorderRadius.circular(24)))),
        
        // Live summary overlay at the top
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('events')
                .doc(widget.eventId)
                .collection('participants')
                .snapshots(),
            builder: (context, participantsSnapshot) {
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('events')
                    .doc(widget.eventId)
                    .collection('attendees')
                    .snapshots(),
                builder: (context, attendeesSnapshot) {
                  final registeredCount = participantsSnapshot.hasData ? participantsSnapshot.data!.docs.length : 0;
                  final checkedInCount = attendeesSnapshot.hasData ? attendeesSnapshot.data!.docs.length : 0;
                  final double percent = registeredCount > 0 ? (checkedInCount / registeredCount) * 100 : 0.0;

                   final progress = registeredCount > 0 ? (checkedInCount / registeredCount) : 0.0;
                   return ClipRRect(
                     borderRadius: BorderRadius.circular(24),
                     child: BackdropFilter(
                       filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                       child: Container(
                         padding: const EdgeInsets.all(16),
                         decoration: BoxDecoration(
                           color: Colors.black.withValues(alpha: 0.5),
                           borderRadius: BorderRadius.circular(24),
                           border: Border.all(
                             color: Colors.white.withValues(alpha: 0.1),
                             width: 1.0,
                           ),
                         ),
                         child: Column(
                           mainAxisSize: MainAxisSize.min,
                           children: [
                             Row(
                               mainAxisAlignment: MainAxisAlignment.spaceAround,
                               children: [
                                 _buildTickerItem(
                                   icon: LucideIcons.users,
                                   label: 'Registered',
                                   value: '$registeredCount',
                                   color: colorScheme.primary,
                                 ),
                                 _buildTickerItem(
                                   icon: LucideIcons.checkSquare,
                                   label: 'Checked In',
                                   value: '$checkedInCount',
                                   color: Colors.green,
                                 ),
                                 _buildTickerItem(
                                   icon: LucideIcons.percent,
                                   label: 'Rate',
                                   value: '${percent.toStringAsFixed(1)}%',
                                   color: Colors.amber,
                                 ),
                               ],
                             ),
                             const SizedBox(height: 12),
                             ClipRRect(
                               borderRadius: BorderRadius.circular(6),
                               child: LinearProgressIndicator(
                                 value: progress,
                                 backgroundColor: Colors.white.withValues(alpha: 0.15),
                                 valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                                 minHeight: 6,
                               ),
                             ),
                           ],
                         ),
                       ),
                     ),
                   );
                },
              );
            },
          ),
        ),

        Positioned(bottom: 60, left: 0, right: 0, child: Column(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
            child: Text(widget.eventTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
          const SizedBox(height: 8),
          Text(l.get('alignQrCode'), style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
        ])),
        if (_isProcessing) Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: Colors.white))),
      ]),
    );
  }
}

