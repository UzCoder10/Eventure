import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:geocoding/geocoding.dart' as geo;
import '../../core/models/event.dart';
import '../../core/models/hub.dart';
import '../../core/models/organization.dart';
import '../../core/models/user_model.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';
import '../../core/widgets/premium_widgets.dart';
import 'ai_event_creator_screen.dart';

class EventCreationScreen extends StatefulWidget {
  final Event? editEvent;
  final String? parentEventId;
  final String? prefilledRegion;
  const EventCreationScreen({
    super.key,
    this.editEvent,
    this.parentEventId,
    this.prefilledRegion,
  });

  @override
  State<EventCreationScreen> createState() => _EventCreationScreenState();
}

class _EventCreationScreenState extends State<EventCreationScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _expController = TextEditingController(text: '100');
  final _badgeController = TextEditingController();
  final _customCategoryController = TextEditingController();
  final _registrationQuestionController = TextEditingController();
  final _ambassadorSearchController = TextEditingController();

  // Paid ticketing & routing
  bool _isPaid = false;
  final _paymentLinkController = TextEditingController();

  // Multi-asset album
  final List<XFile> _pickedAlbumImages = [];
  List<String> _uploadedAlbumImageUrls = [];

  // Event Type dropdown
  String _selectedEventType = 'Normal';

  // Hackathon/Ideathon
  final _maxTeamSizeController = TextEditingController();
  final _techStackController = TextEditingController();
  bool _githubSubmissionRequired = false;

  // Marathon/Sports
  final _kitCollectionPointsController = TextEditingController();
  final _trackingPrefixController = TextEditingController();
  bool _healthDisclaimerRequired = false;

  // Olympiad/Competition
  final _prizePoolController = TextEditingController();
  final _olympiadSubjectController = TextEditingController();
  final _scoringRubricController = TextEditingController();

  // Debate
  final _debateSpeakerFormatController = TextEditingController();
  final _debateMotionController = TextEditingController();
  final _debateRoundCountController = TextEditingController();

  // Stage 5 dynamic features controllers & states
  final _externalRegistrationUrlController = TextEditingController();
  bool _isTeamRegistration = false;
  bool _hasVerifiedCertificate = false;
  final List<Map<String, dynamic>> _speakers = [];
  bool _hasAccessGateCode = false;
  final _accessGateCodeController = TextEditingController();

  final List<String> _registrationQuestions = [];
  final List<String> _targetHubIds = [];
  String _hubSearchQuery = '';
  List<UserModel> _selectedCoordinators = [];
  String _ambassadorSearchQuery = '';

  String _selectedCategory = 'IT & Technology';
  bool _isOnline = false;
  double? _selectedLat;
  double? _selectedLng;
  bool _isSubmitting = false;
  bool _hasQuiz = false;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 7));
  String _startTimeString = '09:00';
  String _endTimeString = '18:00';
  bool _specifyExactTime = true;
  DateTime? _registrationDeadline;
  bool _hasRegistrationDeadline = false;
  XFile? _pickedImage;
  String? _uploadedImageUrl;
  List<Map<String, dynamic>> _timeline = [];
  int _dataRetentionDays = 1;

  // Permission checks
  bool _checkingPermission = false;
  bool _permissionDenied = false;
  String _permissionDeniedReason = '';

  // Multi-region features
  String? _selectedRegion;
  bool _isParentEvent = false;
  final List<String> _targetRegions = [];
  final List<String> _regions = [
    'Xorazm',
    'Toshkent',
    'Nukus',
    'Samarqand',
    'Sirdaryo',
    'Farg\'ona',
    'Buxoro',
    'Namangan',
    'Andijon',
    'Jizzax',
    'Navoiy',
    'Qashqadaryo',
    'Surxondaryo',
  ];
  
  String? _selectedDistrict;

  final Map<String, List<String>> _districtsByRegion = {
    'Andijon': ['Andijon shahar', 'Andijon tumani', 'Asaka tumani', 'Baliqchi tumani', 'Bo‘ston tumani', 'Buloqboshi tumani', 'Izboskan tumani', 'Jalaquduq tumani', 'Xo‘jaobod tumani', 'Qo‘rg‘ontepa tumani', 'Marhamat tumani', 'Oltinko‘l tumani', 'Paxtaobod tumani', 'Shahrixon tumani', 'Ulug‘nor tumani'],
    'Buxoro': ['Buxoro shahar', 'Buxoro tumani', 'Olot tumani', 'G‘ijduvon tumani', 'Jondor tumani', 'Kogon shahar', 'Kogon tumani', 'Qorako‘l tumani', 'Qorovulbozor tumani', 'Peshku tumani', 'Romitan tumani', 'Shofirkon tumani', 'Vobkent tumani'],
    'Farg\'ona': ['Farg‘ona shahar', 'Farg‘ona tumani', 'Beshariq tumani', 'Bog‘dod tumani', 'Buvayda tumani', 'Dang‘ara tumani', 'Yozyovon tumani', 'Quva tumani', 'Quvasoy shahar', 'Qo‘qon shahar', 'Qo‘shtepa tumani', 'Marg‘ilon shahar', 'Oltiariq tumani', 'Rishton tumani', 'So‘x tumani', 'Toshloq tumani', 'Uchko‘prik tumani', 'O‘zbekiston tumani'],
    'Jizzax': ['Jizzax shahar', 'Arnasoy tumani', 'Baxmal tumani', 'Do‘stlik tumani', 'Forish tumani', 'G‘allaorol tumani', 'Sharof Rashidov tumani', 'Mirzacho‘l tumani', 'Paxtakor tumani', 'Yangiobod tumani', 'Zomin tumani', 'Zafarobod tumani', 'Zarbdor tumani'],
    'Xorazm': ['Urganch shahar', 'Urganch tumani', 'Bog‘ot tumani', 'Gurlan tumani', 'Xonqa tumani', 'Xiva shahar', 'Xiva tumani', 'Qo‘shko‘pir tumani', 'Shovot tumani', 'Xazorasp tumani', 'Yangiariq tumani', 'Yangibozor tumani', 'Tupproqqal\'a tumani'],
    'Namangan': ['Namangan shahar', 'Namangan tumani', 'Chortoq tumani', 'Chust tumani', 'Kosonsoy tumani', 'Mingbuloq tumani', 'Norin tumani', 'Pop tumani', 'To‘raqo‘rg‘on tumani', 'Uchqo‘rg‘on tumani', 'Uychi tumani', 'Yangiqo‘rg‘on tumani'],
    'Navoiy': ['Navoiy shahar', 'Zarafshon shahar', 'Karmana tumani', 'Qiziltepa tumani', 'Xatirchi tumani', 'Navbahor tumani', 'Nurota tumani', 'Tomdi tumani', 'Uchquduq tumani'],
    'Qashqadaryo': ['Qarshi shahar', 'Qarshi tumani', 'Dehqonobod tumani', 'G‘uzor tumani', 'Qamashi tumani', 'Koson tumani', 'Kasbi tumani', 'Kitob tumani', 'Mirishkor tumani', 'Muborak tumani', 'Nishon tumani', 'Shahrisabz shahar', 'Shahrisabz tumani', 'Yakkabog‘ tumani'],
    'Nukus': ['Nukus shahar', 'Amudaryo tumani', 'Beruniy tumani', 'Chimboy tumani', 'Ellikqal‘a tumani', 'Kegeyli tumani', 'Mo‘ynoq tumani', 'Nukus tumani', 'Qanliko‘l tumani', 'Qo‘ng‘irot tumani', 'Qorao‘zak tumani', 'Shumanay tumani', 'Taxtako‘pir tumani', 'To‘rtko‘l tumani', 'Xo‘jayli tumani', 'Taxiatosh tumani', 'Bozatao‘ tumani'],
    'Samarqand': ['Samarqand shahar', 'Samarqand tumani', 'Kattaqo‘rg‘on shahar', 'Kattaqo‘rg‘on tumani', 'Oqdaryo tumani', 'Bulung‘ur tumani', 'Jomboy tumani', 'Ishtixon tumani', 'Qo‘shrabot tumani', 'Narpay tumani', 'Nurobod tumani', 'Payariq tumani', 'Pastdarg‘om tumani', 'Paxtachi tumani', 'Toyloq tumani', 'Urgut tumani'],
    'Sirdaryo': ['Guliston shahar', 'Guliston tumani', 'Boyovut tumani', 'Oqoltin tumani', 'Sardoba tumani', 'Sayxunobod tumani', 'Sirdaryo tumani', 'Xovos tumani', 'Shirin shahar', 'Yangiyer shahar'],
    'Surxondaryo': ['Termiz shahar', 'Termiz tumani', 'Angor tumani', 'Boysun tumani', 'Denov tumani', 'Jarqo‘rg‘on tumani', 'Muzrabot tumani', 'Oltinsoy tumani', 'Qiziriq tumani', 'Qumqo‘rg‘on tumani', 'Sariosiyo tumani', 'Sherobod tumani', 'Sho‘rchi tumani', 'Uzun tumani', 'Bandixon tumani'],
    'Toshkent': ['Toshkent shahar', 'Bektemir tumani', 'Chilonzor tumani', 'Mirobod tumani', 'Mirzo Ulug‘bek tumani', 'Olmazor tumani', 'Sergeli tumani', 'Shayxontohur tumani', 'Uchtepa tumani', 'Yakkasaroy tumani', 'Yashnobod tumani', 'Yunusobod tumani', 'Yangihayot tumani', 'Bekobod shahar', 'Bekobod tumani', 'Bo‘ka tumani', 'Bo‘stonliq tumani', 'Chinoz tumani', 'Chirchiq shahar', 'Ohangaron shahar', 'Ohangaron tumani', 'Oqqo‘rg‘on tumani', 'Parkent tumani', 'Piskent tumani', 'Qibray tumani', 'Quyichirchiq tumani', 'O‘rtachirchiq tumani', 'Yangiyo‘l shahar', 'Yangiyo‘l tumani', 'Toshkent tumani', 'Yuqorichirchiq tumani'],
  };

  List<Organization> _userOrganizations = [];
  Organization? _selectedOrganization;
  bool _loadingOrganizations = true;

  bool get _isEditMode => widget.editEvent != null;

  @override
  void initState() {
    super.initState();
    _loadOrganizations();
    if (_isEditMode) {
      _checkEditPermission();
      final e = widget.editEvent!;
      _titleController.text = e.title;
      _descriptionController.text = e.description;
      _locationController.text = e.location;
      _expController.text = e.expPoints.toString();
      _badgeController.text = e.badgeToEarn;
      _selectedCategory = e.category;
      _isOnline = e.isOnline;
      _hasQuiz = e.hasQuiz;
      _selectedDate = e.date;
      _startTimeString = e.localStartTime ?? '09:00';
      _endTimeString = e.localEndTime ?? '18:00';
      _specifyExactTime =
          e.localStartTime != null && e.localStartTime!.isNotEmpty;
      _registrationDeadline = e.registrationDeadline;
      _hasRegistrationDeadline = e.registrationDeadline != null;
      _uploadedImageUrl = e.imageUrl;
      _registrationQuestions.addAll(e.registrationQuestions);
      _loadCoordinators(e.authorizedCoordinators);
      _selectedLat = e.lat;
      _selectedLng = e.lng;
      _timeline = List<Map<String, dynamic>>.from(e.timeline);

      _selectedRegion = e.regionId;
      _selectedDistrict = e.districtId;
      _isParentEvent = e.isParentEvent;
      _targetRegions.addAll(e.targetRegions);
      _targetHubIds.addAll(e.targetHubIds);
      if (e.localAddressDescription != null &&
          e.localAddressDescription!.isNotEmpty) {
        _locationController.text = e.localAddressDescription!;
      }

      // Load new fields
      _selectedEventType = e.eventType;
      _isPaid = e.isPaid;
      _paymentLinkController.text = e.paymentLink ?? '';
      _uploadedAlbumImageUrls = List<String>.from(e.imageAlbumUrls);

      _maxTeamSizeController.text = e.maxTeamSize?.toString() ?? '';
      _techStackController.text = e.techStackRequirements ?? '';
      _githubSubmissionRequired = e.githubSubmissionRequired ?? false;

      _kitCollectionPointsController.text = e.kitCollectionPoints ?? '';
      _trackingPrefixController.text = e.trackingNumberPrefix ?? '';
      _healthDisclaimerRequired = e.healthDisclaimerRequired ?? false;

      _prizePoolController.text = e.prizePool ?? '';
      _olympiadSubjectController.text = e.olympiadSubject ?? '';
      _scoringRubricController.text = e.scoringRubric ?? '';

      _debateSpeakerFormatController.text = e.debateSpeakerFormat ?? '';
      _debateMotionController.text = e.debateMotion ?? '';
      _debateRoundCountController.text = e.debateRoundCount?.toString() ?? '';

      // Prefill Stage 5 fields
      _externalRegistrationUrlController.text = e.externalRegistrationUrl ?? '';
      _isTeamRegistration = e.isTeamRegistration;
      _hasVerifiedCertificate = e.hasVerifiedCertificate;
      _speakers.addAll(e.speakers);
      _hasAccessGateCode =
          e.accessGateCode != null && e.accessGateCode!.isNotEmpty;
      _accessGateCodeController.text = e.accessGateCode ?? '';
      _dataRetentionDays = e.dataRetentionDays;
    } else if (widget.parentEventId != null) {
      _selectedRegion = widget.prefilledRegion;
      _loadParentEventDetails();
    }
  }

  Future<void> _loadParentEventDetails() async {
    final firestoreService = context.read<FirestoreService>();
    final parent = await firestoreService.getEventById(widget.parentEventId!);
    if (parent != null && mounted) {
      setState(() {
        _titleController.text =
            "${parent.title} - ${widget.prefilledRegion ?? ''} Branch";
        _descriptionController.text = parent.description;
        _selectedCategory = parent.category;
        _hasQuiz = parent.hasQuiz;
        _timeline = List<Map<String, dynamic>>.from(parent.timeline);
        _selectedDate = parent.date;
        _uploadedImageUrl = parent.imageUrl;
        _startTimeString = parent.localStartTime ?? '09:00';
        _endTimeString = parent.localEndTime ?? '18:00';
        _specifyExactTime =
            parent.localStartTime != null && parent.localStartTime!.isNotEmpty;
        _registrationQuestions.addAll(parent.registrationQuestions);
        _selectedEventType = parent.eventType;
        _isPaid = parent.isPaid;
        _paymentLinkController.text = parent.paymentLink ?? '';
        _uploadedAlbumImageUrls = List<String>.from(parent.imageAlbumUrls);

        // Replicate Stage 5 fields
        _externalRegistrationUrlController.text =
            parent.externalRegistrationUrl ?? '';
        _isTeamRegistration = parent.isTeamRegistration;
        _hasVerifiedCertificate = parent.hasVerifiedCertificate;
        _speakers.clear();
        _speakers.addAll(parent.speakers);
        _hasAccessGateCode =
            parent.accessGateCode != null && parent.accessGateCode!.isNotEmpty;
        _accessGateCodeController.text = parent.accessGateCode ?? '';
      });
    }
  }

  Future<void> _checkEditPermission() async {
    if (!_isEditMode) return;
    setState(() => _checkingPermission = true);

    try {
      final authService = context.read<FirebaseAuthService>();
      final user = authService.currentUser;
      if (user == null) return;

      final e = widget.editEvent!;
      if (e.createdBy == user.uid || e.organizerId == user.uid) {
        setState(() => _checkingPermission = false);
        return;
      }

      final firestoreService = context.read<FirestoreService>();
      if (e.organizationId.isNotEmpty) {
        final org = await firestoreService.getOrganization(e.organizationId);
        if (org != null) {
          if (org.ownerUid == user.uid) {
            setState(() => _checkingPermission = false);
            return;
          }

          final isTeamMember = org.teamMembers.containsKey(user.uid);
          if (isTeamMember) {
            final teamRegion = org.teamRegions[user.uid];

            if (e.parentEventId == null || e.parentEventId!.isEmpty) {
              setState(() {
                _permissionDenied = true;
                _permissionDeniedReason =
                    'National Parent events can only be edited by the Organization Owner.';
                _checkingPermission = false;
              });
              return;
            }

            if (teamRegion != null &&
                teamRegion != 'All / National' &&
                e.regionId != teamRegion) {
              setState(() {
                _permissionDenied = true;
                _permissionDeniedReason =
                    'You are only authorized to edit override variants in your geofenced region: $teamRegion.';
                _checkingPermission = false;
              });
              return;
            }
          }
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _checkingPermission = false);
    }
  }

  Future<void> _loadCoordinators(List<String> uids) async {
    if (uids.isEmpty) return;
    final firestoreService = context.read<FirestoreService>();
    final List<UserModel> loaded = [];
    for (final uid in uids) {
      final profile = await firestoreService.getUserProfile(uid);
      if (profile != null) {
        loaded.add(profile);
      }
    }
    if (mounted) {
      setState(() {
        _selectedCoordinators = loaded;
      });
    }
  }

  Future<void> _loadOrganizations() async {
    final authService = context.read<FirebaseAuthService>();
    final user = authService.currentUser;
    if (user == null) return;

    final firestoreService = context.read<FirestoreService>();
    // Resolve a meaningful personal name from cached profile, Firebase Auth displayName, or fallback
    final cachedProfile = authService.cachedUserProfile;
    final personalBrandName = cachedProfile?.fullName.isNotEmpty == true
        ? cachedProfile!.fullName
        : (cachedProfile?.username.isNotEmpty == true
              ? '@${cachedProfile!.username}'
              : (user.displayName ?? 'My Personal Brand'));

    try {
      final orgs = await firestoreService.getOrganizationsForRepresentative(
        user.uid,
      );

      // Check if we need to rename any personal organization that has the old placeholder name
      for (var i = 0; i < orgs.length; i++) {
        final org = orgs[i];
        if (org.ownerUid == user.uid &&
            (org.orgName == "Organizer's Personal Brand" ||
                org.orgName == "My Personal Brand" ||
                org.orgName.isEmpty)) {
          final updatedOrg = Organization(
            id: org.id,
            ownerUid: org.ownerUid,
            orgName: personalBrandName,
            logoUrl: cachedProfile?.profileImageUrl ?? org.logoUrl,
            representatives: org.representatives,
            createdAt: org.createdAt,
          );
          await firestoreService.createOrganization(updatedOrg);
          orgs[i] = updatedOrg;
        }
      }

      // Auto-create a personal organization fallback so users are never fully stuck
      if (orgs.isEmpty) {
        var personalOrg = await firestoreService.getOrganizationByOwner(
          user.uid,
        );
        if (personalOrg == null) {
          personalOrg = Organization(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            ownerUid: user.uid,
            orgName: personalBrandName,
            logoUrl: cachedProfile?.profileImageUrl ?? '',
            representatives: [user.uid],
            createdAt: DateTime.now(),
          );
          await firestoreService.createOrganization(personalOrg);
        } else if (personalOrg.orgName == "Organizer's Personal Brand" ||
            personalOrg.orgName == "My Personal Brand" ||
            personalOrg.orgName.isEmpty) {
          personalOrg = Organization(
            id: personalOrg.id,
            ownerUid: personalOrg.ownerUid,
            orgName: personalBrandName,
            logoUrl: cachedProfile?.profileImageUrl ?? personalOrg.logoUrl,
            representatives: personalOrg.representatives,
            createdAt: personalOrg.createdAt,
          );
          await firestoreService.createOrganization(personalOrg);
        }
        orgs.add(personalOrg);
      }

      if (_isEditMode) {
        final e = widget.editEvent!;
        final matchedOrg = orgs.firstWhere(
          (o) => o.id == e.organizationId,
          orElse: () {
            return Organization(
              id: e.organizationId,
              ownerUid: e.createdBy.isNotEmpty ? e.createdBy : user.uid,
              orgName: e.organizationName.isNotEmpty
                  ? e.organizationName
                  : personalBrandName,
              logoUrl: e.organizationLogoUrl,
              representatives: [
                e.createdBy.isNotEmpty ? e.createdBy : user.uid,
              ],
              createdAt: DateTime.now(),
            );
          },
        );
        if (!orgs.any((o) => o.id == matchedOrg.id)) {
          orgs.add(matchedOrg);
        }
        setState(() {
          _userOrganizations = orgs;
          _selectedOrganization = matchedOrg;
          _loadingOrganizations = false;
        });
      } else {
        setState(() {
          _userOrganizations = orgs;
          // Auto-select if only 1 org available
          _selectedOrganization = orgs.length == 1 ? orgs.first : null;
          _loadingOrganizations = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingOrganizations = false);
      }
      debugPrint('Error loading organizations: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _expController.dispose();
    _badgeController.dispose();
    _customCategoryController.dispose();
    _registrationQuestionController.dispose();
    _ambassadorSearchController.dispose();
    _paymentLinkController.dispose();
    _maxTeamSizeController.dispose();
    _techStackController.dispose();
    _kitCollectionPointsController.dispose();
    _trackingPrefixController.dispose();
    _prizePoolController.dispose();
    _olympiadSubjectController.dispose();
    _scoringRubricController.dispose();
    _debateSpeakerFormatController.dispose();
    _debateMotionController.dispose();
    _debateRoundCountController.dispose();
    _externalRegistrationUrlController.dispose();
    _accessGateCodeController.dispose();
    super.dispose();
  }

  final _categories = [
    'IT & Technology',
    'Business & Startups',
    'Sport & Health',
    'Art & Culture',
    'Education & Science',
    'Volunteering & Community',
    'Entertainment & Media',
    'Others',
  ];

  void _showAddSpeakerDialog() {
    final nameController = TextEditingController();
    final titleController = TextEditingController();
    final avatarController = TextEditingController();
    final l = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            l.get('addSpeakerProfile'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: l.get('speakerName')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: l.get('speakerOrgTitle'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: avatarController,
                decoration: InputDecoration(
                  labelText: l.get('avatarUrlOptional'),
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
              onPressed: () {
                if (nameController.text.trim().isEmpty ||
                    titleController.text.trim().isEmpty) {
                  return;
                }
                setState(() {
                  _speakers.add({
                    'name': nameController.text.trim(),
                    'title': titleController.text.trim(),
                    'avatar': avatarController.text.trim(),
                  });
                });
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(l.get('add')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickImage() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (image != null) setState(() => _pickedImage = image);
  }

  Future<String?> _uploadImage() async {
    if (_pickedImage == null) return null;
    final file = File(_pickedImage!.path);
    if (!file.existsSync()) return null;
    final ref = FirebaseStorage.instance
        .refFromURL('gs://eventure-uz')
        .child('event_banners')
        .child('${DateTime.now().millisecondsSinceEpoch}.jpg');
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<void> _pickAlbumImages() async {
    final images = await ImagePicker().pickMultiImage(
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (images.isNotEmpty) {
      setState(() {
        _pickedAlbumImages.addAll(images);
      });
    }
  }

  Future<List<String>> _uploadAlbumImages() async {
    final List<String> urls = [];
    for (final xfile in _pickedAlbumImages) {
      final file = File(xfile.path);
      if (!file.existsSync()) continue;
      final ref = FirebaseStorage.instance
          .refFromURL('gs://eventure-uz')
          .child('event_albums')
          .child('${DateTime.now().millisecondsSinceEpoch}_${xfile.name}');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      urls.add(url);
    }
    return urls;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickStartTime() async {
    final initialTime = TimeOfDay(
      hour: int.tryParse(_startTimeString.split(':')[0]) ?? 9,
      minute: int.tryParse(_startTimeString.split(':')[1]) ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked != null) {
      setState(() {
        _startTimeString =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickEndTime() async {
    final initialTime = TimeOfDay(
      hour: int.tryParse(_endTimeString.split(':')[0]) ?? 18,
      minute: int.tryParse(_endTimeString.split(':')[1]) ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked != null) {
      setState(() {
        _endTimeString =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _submitEvent() async {
    final l = AppLocalizations.of(context);
    if (_selectedOrganization == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.get('selectOrgErr'))));
      return;
    }
    if (_titleController.text.isEmpty || _descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.get('fillRequired'))));
      return;
    }
    if (_selectedEventType == 'ExternalLink') {
      if (_externalRegistrationUrlController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('External registration URL is required'),
          ),
        );
        return;
      }
      final urlPattern = RegExp(
        r'^(https?:\/\/)?([\da-z\.-]+)\.([a-z\.]{2,6})([\/\w \.-]*)*\/?$',
        caseSensitive: false,
      );
      if (!urlPattern.hasMatch(
        _externalRegistrationUrlController.text.trim(),
      )) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid registration URL'),
          ),
        );
        return;
      }
      if (_registrationDeadline == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration deadline is required')),
        );
        return;
      }
    }
    if (_hasAccessGateCode && _accessGateCodeController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Access gate code is required when enabled'),
        ),
      );
      return;
    }
    if (_isPaid && _paymentLinkController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment link is required for paid events'),
        ),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);
    final firestoreService = context.read<FirestoreService>();

    try {
      final authService = context.read<FirebaseAuthService>();
      final user = authService.currentUser;
      if (user == null) throw Exception('User not authenticated');
      final profile = authService.cachedUserProfile;
      if (profile == null) throw Exception('User profile not loaded');

      if (!_isEditMode) {
        if (!profile.isUserPremiumOrUnlocked) {
          if (_selectedEventType != 'Normal') {
            if (!mounted) return;
            context.push('/premium-paywall');
            setState(() => _isSubmitting = false);
            return;
          }
          final count = await firestoreService.getEventsCreatedThisMonthCount(
            user.uid,
          );
          if (count >= 1) {
            if (!mounted) return;
            context.push('/premium-paywall?isLimitBreach=true');
            setState(() => _isSubmitting = false);
            return;
          }
        } else if (!profile.isAdminBypass) {
          final countMonth = await firestoreService
              .getEventsCreatedThisMonthCount(user.uid);
          if (countMonth >= 7) {
            if (!mounted) return;
            _showEventLimitReachedDialog(7);
            setState(() => _isSubmitting = false);
            return;
          }
        }
      }

      if (_pickedImage != null) _uploadedImageUrl = await _uploadImage();
      final newAlbumUrls = await _uploadAlbumImages();
      final totalAlbumUrls = [..._uploadedAlbumImageUrls, ...newAlbumUrls];

      final startHour = int.tryParse(_startTimeString.split(':')[0]) ?? 9;
      final startMin = int.tryParse(_startTimeString.split(':')[1]) ?? 0;
      final combinedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        startHour,
        startMin,
      );

      final event = Event(
        id: _isEditMode ? widget.editEvent!.id : '',
        title: _titleController.text.trim(),
        date: combinedDate,
        location: _isOnline
            ? 'Online'
            : (widget.parentEventId != null
                  ? (_selectedRegion ?? 'Online')
                  : _locationController.text.trim()),
        category: _selectedCategory == 'Others'
            ? _customCategoryController.text.trim()
            : _selectedCategory,
        isOnline: _isOnline,
        description: _descriptionController.text.trim(),
        expPoints: int.tryParse(_expController.text) ?? 100,
        badgeToEarn: _badgeController.text.trim(),
        imageUrl: _uploadedImageUrl ?? '',
        organizerId: user.uid,
        organizationId: _selectedOrganization!.id,
        organizationName: _selectedOrganization!.orgName,
        organizationLogoUrl: _selectedOrganization!.logoUrl,
        createdBy: user.uid,
        organizerName: _selectedOrganization!.orgName,
        hasQuiz: _hasQuiz,
        registrationQuestions: _registrationQuestions,
        authorizedCoordinators: _selectedCoordinators
            .map((u) => u.uid)
            .toList(),
        timeline: _timeline,
        lat: _selectedLat,
        lng: _selectedLng,
        regionId: _selectedRegion,
        districtId: _selectedDistrict,
        parentEventId: widget.parentEventId ?? widget.editEvent?.parentEventId,
        isParentEvent: widget.parentEventId != null ? false : _isParentEvent,
        targetRegions: widget.parentEventId != null ? const [] : _targetRegions,
        targetHubIds: _targetHubIds,
        localStartTime: _specifyExactTime ? _startTimeString : null,
        localEndTime: _specifyExactTime ? _endTimeString : null,
        registrationDeadline: _hasRegistrationDeadline
            ? _registrationDeadline
            : null,
        localAddressDescription: widget.parentEventId != null
            ? _locationController.text.trim()
            : null,
        eventType: _selectedEventType,
        isPaid: _isPaid,
        paymentLink: _isPaid ? _paymentLinkController.text.trim() : null,
        imageAlbumUrls: totalAlbumUrls,
        externalRegistrationUrl: _selectedEventType == 'ExternalLink'
            ? _externalRegistrationUrlController.text.trim()
            : null,
        isTeamRegistration:
            (_selectedEventType == 'Competition' ||
                _selectedEventType == 'Olympiad')
            ? _isTeamRegistration
            : false,
        hasVerifiedCertificate: (_selectedEventType == 'Educational')
            ? _hasVerifiedCertificate
            : false,
        speakers: (_selectedEventType == 'Educational') ? _speakers : const [],
        accessGateCode: _hasAccessGateCode
            ? _accessGateCodeController.text.trim()
            : null,
        maxTeamSize:
            (_selectedEventType == 'Hackathon' ||
                _selectedEventType == 'Ideathon')
            ? int.tryParse(_maxTeamSizeController.text.trim())
            : null,
        techStackRequirements:
            (_selectedEventType == 'Hackathon' ||
                _selectedEventType == 'Ideathon')
            ? _techStackController.text.trim()
            : null,
        githubSubmissionRequired:
            (_selectedEventType == 'Hackathon' ||
                _selectedEventType == 'Ideathon')
            ? _githubSubmissionRequired
            : null,
        kitCollectionPoints: _selectedEventType == 'Marathon/Sports'
            ? _kitCollectionPointsController.text.trim()
            : null,
        trackingNumberPrefix: _selectedEventType == 'Marathon/Sports'
            ? _trackingPrefixController.text.trim()
            : null,
        healthDisclaimerRequired: _selectedEventType == 'Marathon/Sports'
            ? _healthDisclaimerRequired
            : null,
        prizePool:
            (_selectedEventType == 'Olympiad' ||
                _selectedEventType == 'Competition')
            ? _prizePoolController.text.trim()
            : null,
        olympiadSubject:
            (_selectedEventType == 'Olympiad' ||
                _selectedEventType == 'Competition')
            ? _olympiadSubjectController.text.trim()
            : null,
        scoringRubric:
            (_selectedEventType == 'Olympiad' ||
                _selectedEventType == 'Competition')
            ? _scoringRubricController.text.trim()
            : null,
        debateSpeakerFormat: _selectedEventType == 'Debate'
            ? _debateSpeakerFormatController.text.trim()
            : null,
        debateMotion: _selectedEventType == 'Debate'
            ? _debateMotionController.text.trim()
            : null,
        debateRoundCount: _selectedEventType == 'Debate'
            ? int.tryParse(_debateRoundCountController.text.trim())
            : null,
        dataRetentionDays: profile.isUserPremiumOrUnlocked
            ? _dataRetentionDays
            : 1,
      );
      if (_isEditMode) {
        await firestoreService.updateEvent(event);
      } else {
        await firestoreService.createEvent(event);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.get('eventPublished')),
          backgroundColor: Colors.green.shade600,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final profile = context.watch<FirebaseAuthService>().cachedUserProfile;

    if (profile == null || _checkingPermission) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? l.get('editEvent') : l.get('createEvent')),
          elevation: 0,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_permissionDenied) {
      return Scaffold(
        appBar: AppBar(title: const Text('Permission Denied'), elevation: 0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  LucideIcons.shieldAlert,
                  color: Colors.red.shade600,
                  size: 64,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Access Restricted',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(height: 12),
                Text(
                  _permissionDeniedReason,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Go Back',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? l.get('editEvent') : l.get('createEvent'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: PremiumBackground(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // ── ✨ AI Creator Banner ──
            if (!_isEditMode)
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  try {
                    context.push('/ai-event-creator');
                  } catch (_) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => AIEventCreatorScreen()),
                    );
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.sparkles, color: Colors.amber, size: 26),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "✨ AI bilan Instant Event Yaratish",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            SizedBox(height: 3),
                            Text(
                              "Ovozli habar yoki matn orqali 5 soniyada poster va detallarni yaratish",
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Icon(LucideIcons.chevronRight, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),

            // ── 'Publishing As' Selector ──
            Text(
              l.get('publishingAs'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_loadingOrganizations)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(),
                ),
              )
            else
              SizedBox(
                height: 72,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _userOrganizations.length,
                  itemBuilder: (context, index) {
                    final org = _userOrganizations[index];
                    final isSelected = _selectedOrganization?.id == org.id;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        setState(() {
                          _selectedOrganization = org;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 190,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary.withAlpha(20)
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? colorScheme.primary
                                : Colors.grey.withAlpha(50),
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: colorScheme.primary.withAlpha(30),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorScheme.primary.withAlpha(20),
                              ),
                              child: ClipOval(
                                child: org.logoUrl.isNotEmpty
                                    ? buildEventureImage(
                                        imageUrl: org.logoUrl,
                                        fit: BoxFit.cover,
                                        errorWidget: Icon(
                                          LucideIcons.building,
                                          size: 18,
                                          color: colorScheme.primary,
                                        ),
                                      )
                                    : Icon(
                                        LucideIcons.building,
                                        size: 18,
                                        color: colorScheme.primary,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                org.orgName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: isSelected
                                      ? colorScheme.primary
                                      : theme.textTheme.bodyMedium?.color,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),
            if (_selectedOrganization == null &&
                _userOrganizations.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withAlpha(15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.primary.withAlpha(30)),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.info,
                      color: colorScheme.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.get('selectBrandUnlock'),
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            IgnorePointer(
              ignoring: _selectedOrganization == null,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _selectedOrganization == null ? 0.4 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.get('eventDetails'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Banner
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.grey.withAlpha(50),
                            width: 1.5,
                          ),
                          image: _pickedImage != null
                              ? DecorationImage(
                                  image: FileImage(File(_pickedImage!.path)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _pickedImage == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.imagePlus,
                                    size: 40,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    l.get('tapUploadBanner'),
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ),
                    _buildPremiumFeatureGate(
                      isPremium: profile.isUserPremiumOrUnlocked,
                      title: 'Event Album Gallery',
                      child: _buildAlbumGallerySection(theme, colorScheme, l),
                    ),
                    const SizedBox(height: 24),
                    _buildField(
                      l.get('eventTitle'),
                      _titleController,
                      LucideIcons.type,
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      l.get('description'),
                      _descriptionController,
                      LucideIcons.fileText,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 24),

                    Text(
                      l.get('category'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(l.getCategoryName(cat)),
                          selected: isSelected,
                          onSelected: (selected) {
                            HapticFeedback.lightImpact();
                            setState(() => _selectedCategory = cat);
                          },
                          selectedColor: colorScheme.primary,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : null,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList(),
                    ),
                    // Custom category field when 'Others' is selected
                    if (_selectedCategory == 'Others') ...[
                      const SizedBox(height: 12),
                      _buildField(
                        l.get('customCategory'),
                        _customCategoryController,
                        LucideIcons.tag,
                      ),
                    ],
                    const SizedBox(height: 24),
                    _buildHubSelectorSection(theme, colorScheme),
                    const SizedBox(height: 24),

                    Text(
                      l.get('date'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.withAlpha(50)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.calendar,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l.get('specifyExactTime'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Switch.adaptive(
                          value: _specifyExactTime,
                          onChanged: (val) {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _specifyExactTime = val;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_specifyExactTime) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Start Time',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: _pickStartTime,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey.withAlpha(50),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          LucideIcons.clock,
                                          color: colorScheme.primary,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          _startTimeString,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'End Time',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 12),
                                InkWell(
                                  onTap: _pickEndTime,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.grey.withAlpha(50),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          LucideIcons.clock,
                                          color: colorScheme.primary,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          _endTimeString,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.withAlpha(50)),
                      ),
                      child: Material(color: Colors.transparent, child: SwitchListTile(
                        title: const Text(
                          'Registration Deadline',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Set a deadline for participant registration',
                        ),
                        value: _hasRegistrationDeadline,
                        onChanged: (v) {
                          HapticFeedback.lightImpact();
                          setState(() {
                            _hasRegistrationDeadline = v;
                            if (v && _registrationDeadline == null) {
                              _registrationDeadline = _selectedDate.subtract(
                                const Duration(days: 1),
                              );
                            }
                          });
                        },
                        activeTrackColor: colorScheme.secondary,
                      )),
                    ),
                    if (_hasRegistrationDeadline &&
                        _registrationDeadline != null) ...[
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _registrationDeadline!,
                            firstDate: DateTime.now(),
                            lastDate: _selectedDate,
                          );
                          if (picked != null) {
                            if (!context.mounted) return;
                            final pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay(
                                hour: _registrationDeadline!.hour,
                                minute: _registrationDeadline!.minute,
                              ),
                            );
                            setState(() {
                              if (pickedTime != null) {
                                _registrationDeadline = DateTime(
                                  picked.year,
                                  picked.month,
                                  picked.day,
                                  pickedTime.hour,
                                  pickedTime.minute,
                                );
                              } else {
                                _registrationDeadline = DateTime(
                                  picked.year,
                                  picked.month,
                                  picked.day,
                                  23,
                                  59,
                                );
                              }
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.grey.withAlpha(50),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.calendarClock,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Deadline: ${_registrationDeadline!.day}/${_registrationDeadline!.month}/${_registrationDeadline!.year} ${_registrationDeadline!.hour.toString().padLeft(2, '0')}:${_registrationDeadline!.minute.toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (profile.isUserPremiumOrUnlocked) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.withAlpha(50)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Event Data Retention',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Choose how many days after the event ends to keep active event data before automated archival.',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<int>(
                              initialValue: _dataRetentionDays,
                              dropdownColor: theme.colorScheme.surface,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: theme.colorScheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                              ),
                              items: List.generate(7, (i) => i + 1)
                                  .map(
                                    (days) => DropdownMenuItem<int>(
                                      value: days,
                                      child: Text(
                                        days == 1 ? '1 Day' : '$days Days',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _dataRetentionDays = val;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Material(color: Colors.transparent, child: SwitchListTile(
                        title: Text(
                          l.get('onlineEvent'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(l.get('toggleVirtual')),
                        value: _isOnline,
                        onChanged: (v) {
                          HapticFeedback.lightImpact();
                          setState(() => _isOnline = v);
                        },
                        activeTrackColor: colorScheme.secondary,
                      )),
                    ),
                    const SizedBox(height: 16),

                    if (!_isOnline) ...[
                      // Region Dropdown
                      Text(
                        l.get('province'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedRegion,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: Icon(
                            LucideIcons.mapPin,
                            color: colorScheme.primary,
                          ),
                          hintText: l.get('selectProvince'),
                        ),
                        items: _regions
                            .map(
                              (reg) => DropdownMenuItem(
                                value: reg,
                                child: Text(reg),
                              ),
                            )
                            .toList(),
                        onChanged: widget.parentEventId != null
                            ? null
                            : (val) {
                                setState(() {
                                  if (_selectedRegion != val) {
                                    _selectedRegion = val;
                                    _selectedDistrict = null; // Reset district when region changes
                                  }
                                });
                              },
                        validator: (v) =>
                            v == null ? l.get('selectProvinceRequired') : null,
                      ),
                      const SizedBox(height: 16),

                      if (_selectedRegion != null && _districtsByRegion.containsKey(_selectedRegion)) ...[
                        Text(
                          l.get('district'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedDistrict,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: theme.colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          hint: Text(l.get('selectDistrict')),
                          items: _districtsByRegion[_selectedRegion]!
                              .map(
                                (dist) => DropdownMenuItem(
                                  value: dist,
                                  child: Text(dist),
                                ),
                              )
                              .toList(),
                          onChanged: widget.parentEventId != null
                              ? null
                              : (val) {
                                  setState(() {
                                    _selectedDistrict = val;
                                  });
                                },
                          validator: (v) =>
                              v == null ? l.get('selectDistrictRequired') : null,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Detailed Address Input
                      Text(
                        l.get('landmark'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: Icon(
                            LucideIcons.mapPin,
                            color: colorScheme.primary,
                          ),
                          hintText: widget.parentEventId != null
                              ? l.get('landmarkHintOverride')
                              : l.get('landmarkHint'),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? l.get('fillRequired')
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Local Start & End Time overrides (only in override mode)
                      if (widget.parentEventId != null) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l.get('specifyExactTime'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Switch.adaptive(
                              value: _specifyExactTime,
                              onChanged: (val) {
                                HapticFeedback.lightImpact();
                                setState(() {
                                  _specifyExactTime = val;
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_specifyExactTime) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.get('localStartTimeOverride'),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    InkWell(
                                      onTap: _pickStartTime,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surface,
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
                                              LucideIcons.clock,
                                              color: colorScheme.primary,
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              _startTimeString,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.get('localEndTimeOverride'),
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    InkWell(
                                      onTap: _pickEndTime,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surface,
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
                                              LucideIcons.clock,
                                              color: colorScheme.primary,
                                            ),
                                            const SizedBox(width: 12),
                                            Text(
                                              _endTimeString,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ],

                      // Precise map pin
                      InkWell(
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          final result = await Navigator.of(context)
                              .push<Map<String, dynamic>>(
                                MaterialPageRoute(
                                  builder: (context) => LocationMapPicker(
                                    initialLat: _selectedLat,
                                    initialLng: _selectedLng,
                                  ),
                                ),
                              );
                          if (result != null) {
                            setState(() {
                              final latLng = result['latLng'] as LatLng;
                              _selectedLat = latLng.latitude;
                              _selectedLng = latLng.longitude;
                              if (_locationController.text.trim().isEmpty &&
                                  result['address'] != null) {
                                _locationController.text =
                                    result['address'] as String;
                              }
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _selectedLat != null
                                  ? colorScheme.primary.withAlpha(100)
                                  : Colors.grey.withAlpha(50),
                              width: _selectedLat != null ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.map,
                                color: _selectedLat != null
                                    ? colorScheme.primary
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.get('selectPreciseLocation'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _selectedLat != null
                                            ? colorScheme.primary
                                            : theme.textTheme.bodyLarge?.color,
                                      ),
                                    ),
                                    if (_selectedLat != null &&
                                        _selectedLng != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '${_selectedLat!.toStringAsFixed(5)}, ${_selectedLng!.toStringAsFixed(5)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (_selectedLat != null)
                                IconButton(
                                  icon: const Icon(LucideIcons.x, size: 18),
                                  onPressed: () {
                                    setState(() {
                                      _selectedLat = null;
                                      _selectedLng = null;
                                    });
                                  },
                                )
                              else
                                Icon(
                                  LucideIcons.chevronRight,
                                  color: Colors.grey.shade400,
                                  size: 18,
                                ),
                            ],
                          ),
                        ),
                      ),

                      // Parent Event Configuration (only for normal creation)
                      if (widget.parentEventId == null) ...[
                        const SizedBox(height: 24),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.get('eventScale'),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                // Card 1: Local Event
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      setState(() {
                                        _isParentEvent = false;
                                        _targetRegions.clear();
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !_isParentEvent
                                            ? colorScheme.primary.withAlpha(20)
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: !_isParentEvent
                                              ? colorScheme.primary
                                              : Colors.grey.withAlpha(50),
                                          width: !_isParentEvent ? 2 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            LucideIcons.mapPin,
                                            color: !_isParentEvent
                                                ? colorScheme.primary
                                                : Colors.grey,
                                            size: 28,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            l.get('scaleLocal'),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: !_isParentEvent
                                                  ? colorScheme.primary
                                                  : theme
                                                        .textTheme
                                                        .bodyLarge
                                                        ?.color,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Card 2: Multi-Region Event
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      final auth = context
                                          .read<FirebaseAuthService>();
                                      final isProOrAdmin =
                                          auth
                                              .cachedUserProfile
                                              ?.isUserPremiumOrUnlocked ==
                                          true;
                                      if (!isProOrAdmin) {
                                        context.push('/premium-paywall');
                                        return;
                                      }
                                      setState(() {
                                        _isParentEvent = true;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _isParentEvent
                                            ? colorScheme.primary.withAlpha(20)
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: _isParentEvent
                                              ? colorScheme.primary
                                              : Colors.grey.withAlpha(50),
                                          width: _isParentEvent ? 2 : 1,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Builder(
                                            builder: (context) {
                                              final auth = context
                                                  .read<FirebaseAuthService>();
                                              final isProOrAdmin =
                                                  auth
                                                      .cachedUserProfile
                                                      ?.isUserPremiumOrUnlocked ==
                                                  true;
                                              return Icon(
                                                isProOrAdmin
                                                    ? LucideIcons.globe
                                                    : LucideIcons.lock,
                                                color: _isParentEvent
                                                    ? colorScheme.primary
                                                    : Colors.grey,
                                                size: 28,
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            l.get('scaleMultiRegion'),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: _isParentEvent
                                                  ? colorScheme.primary
                                                  : theme
                                                        .textTheme
                                                        .bodyLarge
                                                        ?.color,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_isParentEvent) ...[
                          const SizedBox(height: 16),
                          Text(
                            l.get('targetRegions'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _regions.map((reg) {
                              final isSelected = _targetRegions.contains(reg);
                              return FilterChip(
                                label: Text(reg),
                                selected: isSelected,
                                selectedColor: colorScheme.primary,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _targetRegions.add(reg);
                                    } else {
                                      _targetRegions.remove(reg);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ],
                    const SizedBox(height: 24),

                    // ── Event Timeline Schedule Builder ──
                    if (!_isOnline) ...[
                      _buildPremiumFeatureGate(
                        isPremium: profile.isUserPremiumOrUnlocked,
                        title: 'Event Timeline',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.calendarClock,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l.get('timeline'),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_timeline.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 20,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.grey.withAlpha(40),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    l.get('noTimelineAvailable'),
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _timeline.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final step = _timeline[index];
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: colorScheme.primary.withAlpha(
                                          40,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme.primary
                                                .withAlpha(20),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            step['time'] ?? '',
                                            style: TextStyle(
                                              color: colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            step['title'] ?? '',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            LucideIcons.trash2,
                                            color: Colors.red,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            HapticFeedback.lightImpact();
                                            setState(() {
                                              _timeline.removeAt(index);
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            Builder(
                              builder: (context) {
                                final auth = context
                                    .read<FirebaseAuthService>();
                                final isProOrAdmin =
                                    auth
                                        .cachedUserProfile
                                        ?.isUserPremiumOrUnlocked ==
                                    true;
                                return SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      if (!isProOrAdmin) {
                                        context.push('/premium-paywall');
                                        return;
                                      }
                                      _showAddTimelineStepDialog();
                                    },
                                    icon: Icon(
                                      isProOrAdmin
                                          ? LucideIcons.plus
                                          : LucideIcons.lock,
                                      size: 16,
                                    ),
                                    label: Text(
                                      isProOrAdmin
                                          ? 'Add Timeline Step'
                                          : 'Unlock Timeline Step (Pro Only)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      side: BorderSide(
                                        color: isProOrAdmin
                                            ? colorScheme.primary
                                            : Colors.grey,
                                      ),
                                      foregroundColor: isProOrAdmin
                                          ? colorScheme.primary
                                          : Colors.grey,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── Event Type Selector & Custom fields ──
                    Text(
                      'Event Type',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.withAlpha(50)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedEventType,
                          dropdownColor: theme.colorScheme.surface,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                          ),
                          items:
                              [
                                'Normal',
                                'Coworking',
                                'Educational',
                                'Olympiad',
                                'Marathon/Sports',
                                'Competition',
                                'Debate',
                                'Hackathon',
                                'Ideathon',
                                'ExternalLink',
                                'Announcement',
                              ].map((String type) {
                                final auth = context
                                    .read<FirebaseAuthService>();
                                final isProOrAdmin =
                                    auth
                                        .cachedUserProfile
                                        ?.isUserPremiumOrUnlocked ==
                                    true;
                                final isLocked =
                                    type != 'Normal' && !isProOrAdmin;

                                return DropdownMenuItem<String>(
                                  value: type,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        type == 'Normal'
                                            ? l.get('typeNormal')
                                            : type == 'Coworking'
                                            ? l.get('typeCoworking')
                                            : type == 'Educational'
                                            ? l.get('typeEducational')
                                            : type == 'Olympiad'
                                            ? l.get('typeOlympiad')
                                            : type == 'Marathon/Sports'
                                            ? l.get('typeMarathonSports')
                                            : type == 'Competition'
                                            ? l.get('typeCompetition')
                                            : type == 'Debate'
                                            ? l.get('typeDebate')
                                            : type == 'Hackathon'
                                            ? l.get('typeHackathon')
                                            : type == 'Ideathon'
                                            ? l.get('typeIdeathon')
                                            : type == 'ExternalLink'
                                            ? l.get('typeExternalLink')
                                            : type == 'Announcement'
                                            ? l.get('typeAnnouncement')
                                            : type,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (isLocked) ...[
                                        const SizedBox(width: 8),
                                        const Icon(
                                          LucideIcons.lock,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              if (val != 'Normal') {
                                final auth = context
                                    .read<FirebaseAuthService>();
                                final isProOrAdmin =
                                    auth
                                        .cachedUserProfile
                                        ?.isUserPremiumOrUnlocked ==
                                    true;
                                if (!isProOrAdmin) {
                                  context.push('/premium-paywall');
                                  return;
                                }
                              }
                              setState(() {
                                _selectedEventType = val;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    _buildEventTypeGuidanceCard(_selectedEventType),

                    // ── Type-Specific Dynamic Fields ──
                    if (_selectedEventType == 'Hackathon' ||
                        _selectedEventType == 'Ideathon') ...[
                      Text(
                        '$_selectedEventType Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        'Maximum Team Size',
                        _maxTeamSizeController,
                        LucideIcons.users,
                        keyboardType: TextInputType.number,
                        hintText: 'e.g. 4',
                        helperText:
                            'Bitta jamoada ko\'pi bilan nechta a\'zo bo\'lishi mumkin',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Required Tech-stack',
                        _techStackController,
                        LucideIcons.code,
                        hintText: 'e.g. Flutter, Python, Firebase, Gemini AI',
                        helperText:
                            'Qatnashchilar ishlatishi tavsiya qilingan asosiy texnologiyalar',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Material(color: Colors.transparent, child: SwitchListTile(
                          title: const Text(
                            'GitHub Submission Required',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            'Require developers to submit GitHub repository link',
                          ),
                          value: _githubSubmissionRequired,
                          onChanged: (v) =>
                              setState(() => _githubSubmissionRequired = v),
                          activeTrackColor: colorScheme.primary,
                          secondary: Icon(
                            LucideIcons.github,
                            color: colorScheme.primary,
                          ),
                        )),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_selectedEventType == 'Marathon/Sports') ...[
                      Text(
                        'Sports/Marathon Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        'Kit Collection Points',
                        _kitCollectionPointsController,
                        LucideIcons.package,
                        hintText: 'e.g. Magic City kirish binosida 10:00-18:00',
                        helperText:
                            'Start paketini (nomer, futbolka) tarqatish manzili va vaqti',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Tracking Number Prefix',
                        _trackingPrefixController,
                        LucideIcons.hash,
                        hintText: 'e.g. RUN2026-',
                        helperText:
                            'Qatnashchilar ko\'krak raqami oldidan yoziluvchi prefiks',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Material(color: Colors.transparent, child: SwitchListTile(
                          title: const Text(
                            'Health Disclaimer Required',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            'Ask users to sign a health liability disclaimer upon check-in',
                          ),
                          value: _healthDisclaimerRequired,
                          onChanged: (v) =>
                              setState(() => _healthDisclaimerRequired = v),
                          activeTrackColor: colorScheme.primary,
                          secondary: Icon(
                            LucideIcons.heartHandshake,
                            color: colorScheme.primary,
                          ),
                        )),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_selectedEventType == 'Olympiad' ||
                        _selectedEventType == 'Competition') ...[
                      Text(
                        'Competition/Olympiad Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        'Prize Pool Details',
                        _prizePoolController,
                        LucideIcons.trophy,
                        hintText:
                            'e.g. 1-o\'rin 5,000,000 so\'m, 2-o\'rin Noutbuk',
                        helperText:
                            'Musobaqa g\'oliblariga beriladigan sovg\'alar va pul mukofotlari',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Olympiad Subject',
                        _olympiadSubjectController,
                        LucideIcons.bookOpen,
                        hintText: 'e.g. Matematika, Dasturlash, Fizika',
                        helperText:
                            'Musobaqa o\'tkaziladigan fan yoki yo\'nalish',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Scoring Rubric (Criteria)',
                        _scoringRubricController,
                        LucideIcons.award,
                        maxLines: 3,
                        hintText:
                            'e.g. Masalalar yechimi (50%), Ishlash tezligi (30%), Kod tozaligi (20%)',
                        helperText:
                            'Hakamlar hay\'ati qanday mezonlar bo\'yicha baholaydi',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Material(color: Colors.transparent, child: SwitchListTile(
                          title: const Text(
                            'Team Registration Mode',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: const Text(
                            'Allow participants to register as a team instead of solo',
                          ),
                          value: _isTeamRegistration,
                          onChanged: (v) =>
                              setState(() => _isTeamRegistration = v),
                          activeTrackColor: colorScheme.primary,
                          secondary: Icon(
                            LucideIcons.users,
                            color: colorScheme.primary,
                          ),
                        )),
                      ),
                      if (_isTeamRegistration) ...[
                        const SizedBox(height: 16),
                        _buildField(
                          'Maximum Team Size',
                          _maxTeamSizeController,
                          LucideIcons.userPlus,
                          keyboardType: TextInputType.number,
                          hintText: 'e.g. 4',
                          helperText: 'Bitta jamoadagi maksimal a\'zolar soni',
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                    if (_selectedEventType == 'Debate') ...[
                      Text(
                        'Debate Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        'Speaker Format (e.g. BP, WSDC)',
                        _debateSpeakerFormatController,
                        LucideIcons.megaphone,
                        hintText: 'e.g. BP (British Parliamentary)',
                        helperText: 'Debat formati (BP, WSDC, AP va h.k.)',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Debate Motion (Resolution)',
                        _debateMotionController,
                        LucideIcons.messageSquare,
                        hintText:
                            'e.g. Ushbu palata AI ni ta\'limda qo\'llashni qo\'llab-quvvatlaydi',
                        helperText:
                            'Muhokama qilinadigan asosiy rezolyutsiya / mavzu',
                      ),
                      const SizedBox(height: 16),
                      _buildField(
                        'Debate Round Count',
                        _debateRoundCountController,
                        LucideIcons.listOrdered,
                        keyboardType: TextInputType.number,
                        hintText: 'e.g. 4',
                        helperText: 'Tadbirdagi umumiy raundlar soni',
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_selectedEventType == 'ExternalLink') ...[
                      Text(
                        'External Link Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildField(
                        'Registration URL *',
                        _externalRegistrationUrlController,
                        LucideIcons.link2,
                        keyboardType: TextInputType.url,
                        hintText: 'https://forms.google.com/...',
                        helperText:
                            'Tashqi ro\'yxatdan o\'tish anketasi havolasi',
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Registration Deadline *',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final now = DateTime.now();
                          final pickedDate = await showDatePicker(
                            context: context,
                            initialDate:
                                _registrationDeadline ??
                                now.add(const Duration(days: 1)),
                            firstDate: now,
                            lastDate: now.add(const Duration(days: 365)),
                          );
                          if (pickedDate != null) {
                            if (!context.mounted) return;
                            final pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(
                                _registrationDeadline ??
                                    now.add(const Duration(days: 1)),
                              ),
                            );
                            setState(() {
                              if (pickedTime != null) {
                                _registrationDeadline = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  pickedTime.hour,
                                  pickedTime.minute,
                                );
                              } else {
                                _registrationDeadline = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  23,
                                  59,
                                );
                              }
                              _hasRegistrationDeadline = true;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _registrationDeadline != null
                                  ? colorScheme.primary.withAlpha(100)
                                  : Colors.red.withAlpha(100),
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.calendar,
                                color: _registrationDeadline != null
                                    ? colorScheme.primary
                                    : Colors.red,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _registrationDeadline != null
                                    ? '${_registrationDeadline!.day}/${_registrationDeadline!.month}/${_registrationDeadline!.year} ${_registrationDeadline!.hour.toString().padLeft(2, '0')}:${_registrationDeadline!.minute.toString().padLeft(2, '0')}'
                                    : 'Select Deadline Date & Time',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _registrationDeadline != null
                                      ? theme.textTheme.bodyLarge?.color
                                      : Colors.red.shade400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_selectedEventType == 'Educational') ...[
                      Text(
                        'Educational Event Specifications',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Material(color: Colors.transparent, child: SwitchListTile(
                          title: Text(
                            l.get('verifiedCertificate'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(l.get('verifiedCertificateDesc')),
                          value: _hasVerifiedCertificate,
                          onChanged: (v) =>
                              setState(() => _hasVerifiedCertificate = v),
                          activeTrackColor: colorScheme.primary,
                          secondary: Icon(
                            LucideIcons.award,
                            color: colorScheme.primary,
                          ),
                        )),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.get('speakersPresenters'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_speakers.isNotEmpty) ...[
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _speakers.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final sp = _speakers[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.grey.withAlpha(50),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundImage:
                                        (sp['avatar'] != null &&
                                            sp['avatar'].toString().startsWith(
                                              'http',
                                            ))
                                        ? NetworkImage(sp['avatar'])
                                        : null,
                                    child:
                                        (sp['avatar'] == null ||
                                            !sp['avatar'].toString().startsWith(
                                              'http',
                                            ))
                                        ? const Icon(LucideIcons.user, size: 20)
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sp['name'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          sp['title'] ?? '',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      LucideIcons.trash2,
                                      color: Colors.red,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _speakers.removeAt(index);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: _showAddSpeakerDialog,
                          icon: const Icon(LucideIcons.userPlus, size: 16),
                          label: Text(
                            l.get('addSpeakerProfile'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            side: BorderSide(color: colorScheme.primary),
                            foregroundColor: colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // ── Paid Ticketing & Link Routing ──
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.get('ticketingRegistration'),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Material(color: Colors.transparent, child: SwitchListTile(
                            title: Text(
                              l.get('paidEvent'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(l.get('paidEventDesc')),
                            value: _isPaid,
                            onChanged: (v) {
                              HapticFeedback.lightImpact();
                              setState(() => _isPaid = v);
                            },
                            activeTrackColor: colorScheme.primary,
                            secondary: Icon(
                              LucideIcons.dollarSign,
                              color: colorScheme.primary,
                            ),
                          )),
                        ),
                        if (_isPaid) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _paymentLinkController,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: Icon(
                                LucideIcons.link,
                                color: colorScheme.primary,
                              ),
                              hintText:
                                  'e.g. https://payme.uz/... or registration URL',
                            ),
                            validator: (v) =>
                                _isPaid && (v == null || v.trim().isEmpty)
                                ? l.get('paymentLinkRequired')
                                : null,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.get('closedGateSecurity'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Material(color: Colors.transparent, child: SwitchListTile(
                        title: Text(
                          l.get('closedAccessGate'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(l.get('closedAccessGateDesc')),
                        value: _hasAccessGateCode,
                        onChanged: (v) {
                          setState(() {
                            _hasAccessGateCode = v;
                            if (!v) {
                              _accessGateCodeController.clear();
                            }
                          });
                        },
                        activeTrackColor: colorScheme.primary,
                        secondary: Icon(
                          LucideIcons.lock,
                          color: colorScheme.primary,
                        ),
                      )),
                    ),
                    if (_hasAccessGateCode) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _accessGateCodeController,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: Icon(
                            LucideIcons.key,
                            color: colorScheme.primary,
                          ),
                          hintText: 'Passcode (e.g., OPEN2026)',
                          labelText: l.get('accessGateCodeLabel'),
                        ),
                        validator: (v) {
                          if (_hasAccessGateCode &&
                              (v == null || v.trim().isEmpty)) {
                            return l.get('accessGateCodeRequired');
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 32),

                    Text(
                      l.get('gamification'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildField(
                            l.get('expPoints'),
                            _expController,
                            LucideIcons.zap,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildField(
                            l.get('badgeName'),
                            _badgeController,
                            LucideIcons.award,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Interactive Quiz Toggle ──
                    _buildPremiumFeatureGate(
                      isPremium: profile.isUserPremiumOrUnlocked,
                      title: 'Interactive Quiz',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Material(color: Colors.transparent, child: SwitchListTile(
                              title: Text(
                                l.get('enableQuiz'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(l.get('enableQuizDesc')),
                              value: _hasQuiz,
                              onChanged: (v) {
                                HapticFeedback.lightImpact();
                                setState(() => _hasQuiz = v);
                              },
                              activeTrackColor: colorScheme.primary,
                              secondary: Icon(
                                LucideIcons.gamepad2,
                                color: colorScheme.primary,
                              ),
                            )),
                          ),
                          // ── Configure Quiz Questions Button ──
                          if (_hasQuiz && _isEditMode) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: OutlinedButton.icon(
                                onPressed: () => context.push(
                                  '/quiz-builder/${widget.editEvent!.id}',
                                ),
                                icon: Icon(
                                  LucideIcons.listChecks,
                                  color: colorScheme.primary,
                                ),
                                label: Text(
                                  l.get('configureQuiz'),
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: colorScheme.primary,
                                    width: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (_hasQuiz && !_isEditMode) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.info,
                                    color: Colors.amber.shade700,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l.get('quizAfterPublish'),
                                      style: TextStyle(
                                        color: Colors.amber.shade800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Custom Registration Questions
                    Text(
                      l.get('customRegQuestions'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.get('customRegQuestionsDesc'),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ..._registrationQuestions.asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: colorScheme.primary
                                        .withAlpha(30),
                                    child: Text(
                                      '${entry.key + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      entry.value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      LucideIcons.trash2,
                                      color: Colors.red,
                                      size: 18,
                                    ),
                                    onPressed: () => setState(
                                      () => _registrationQuestions.removeAt(
                                        entry.key,
                                      ),
                                    ),
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_registrationQuestions.isNotEmpty)
                            const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _registrationQuestionController,
                                  decoration: InputDecoration(
                                    hintText: l.get('motivationHint'),
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade400,
                                    ),
                                    isDense: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: Icon(
                                  LucideIcons.plusCircle,
                                  color: colorScheme.primary,
                                ),
                                onPressed: () {
                                  final q = _registrationQuestionController.text
                                      .trim();
                                  if (q.isNotEmpty) {
                                    setState(() {
                                      _registrationQuestions.add(q);
                                      _registrationQuestionController.clear();
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Assign Event Ambassadors / Coordinators ──
                    const SizedBox(height: 24),
                    Text(
                      l.get('assignAmbassadors'),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.get('assignAmbassadorsDesc'),
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_selectedCoordinators.isNotEmpty) ...[
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _selectedCoordinators.map((user) {
                                return InputChip(
                                  avatar: CircleAvatar(
                                    backgroundColor: colorScheme.primary
                                        .withAlpha(20),
                                    child: Text(
                                      user.fullName.isNotEmpty
                                          ? user.fullName[0].toUpperCase()
                                          : 'U',
                                      style: TextStyle(
                                        color: colorScheme.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  label: Text(
                                    user.fullName.isNotEmpty
                                        ? user.fullName
                                        : user.username,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onDeleted: () {
                                    setState(() {
                                      _selectedCoordinators.removeWhere(
                                        (u) => u.uid == user.uid,
                                      );
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _ambassadorSearchController,
                            decoration: InputDecoration(
                              hintText: l.get('searchUsernameHint'),
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade400,
                              ),
                              isDense: true,
                              prefixIcon: Icon(
                                LucideIcons.search,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _ambassadorSearchQuery = value.trim();
                              });
                            },
                          ),
                          if (_ambassadorSearchQuery.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 200),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.grey.withAlpha(50),
                                ),
                                borderRadius: BorderRadius.circular(12),
                                color: theme.colorScheme.surface,
                              ),
                              child: StreamBuilder<List<UserModel>>(
                                stream: context
                                    .read<FirestoreService>()
                                    .searchUsersStream(_ambassadorSearchQuery),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Padding(
                                      padding: EdgeInsets.all(16.0),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  }
                                  final results = snapshot.data ?? [];
                                  final currentUid = context
                                      .read<FirebaseAuthService>()
                                      .currentUser
                                      ?.uid;
                                  // Filter out current user and already selected users
                                  final filteredResults = results
                                      .where(
                                        (u) =>
                                            u.uid != currentUid &&
                                            !_selectedCoordinators.any(
                                              (sel) => sel.uid == u.uid,
                                            ),
                                      )
                                      .toList();

                                  if (filteredResults.isEmpty) {
                                    return Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Text(
                                        l.get('noUsersFound'),
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 13,
                                        ),
                                      ),
                                    );
                                  }

                                  return ListView.builder(
                                    shrinkWrap: true,
                                    physics: const ClampingScrollPhysics(),
                                    itemCount: filteredResults.length,
                                    itemBuilder: (context, index) {
                                      final user = filteredResults[index];
                                      return ListTile(
                                        dense: true,
                                        leading: CircleAvatar(
                                          radius: 14,
                                          backgroundColor: colorScheme.primary
                                              .withAlpha(20),
                                          child: Text(
                                            user.fullName.isNotEmpty
                                                ? user.fullName[0].toUpperCase()
                                                : 'U',
                                            style: TextStyle(
                                              color: colorScheme.primary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          user.fullName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        subtitle: Text(
                                          '@${user.username}',
                                          style: TextStyle(
                                            color: Colors.grey.shade500,
                                            fontSize: 11,
                                          ),
                                        ),
                                        trailing: const Icon(
                                          LucideIcons.plus,
                                          size: 16,
                                        ),
                                        onTap: () {
                                          setState(() {
                                            _selectedCoordinators.add(user);
                                            _ambassadorSearchController.clear();
                                            _ambassadorSearchQuery = '';
                                          });
                                        },
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),

                    ElasticScaleFeedback(
                      onTap: _isSubmitting ? null : _submitEvent,
                      child: Container(
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _isSubmitting
                              ? Colors.grey
                              : colorScheme.secondary,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _isSubmitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    LucideIcons.send,
                                    color: Colors.white,
                                  ),
                            const SizedBox(width: 8),
                            Text(
                              _isSubmitting
                                  ? l.get('publishing')
                                  : (_isEditMode
                                        ? l.get('saveChanges')
                                        : l.get('publishEvent')),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventTypeGuidanceCard(String type) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    IconData icon;
    Color accentColor;
    String title;
    String description;
    List<Map<String, String>> fieldsInfo;

    switch (type) {
      case 'Olympiad':
      case 'Competition':
        icon = LucideIcons.trophy;
        accentColor = Colors.amber;
        title = type == 'Olympiad'
            ? "Olimpiada Qoidasi & Yordam"
            : "Musobaqa Qoidasi & Yordam";
        description =
            "Aqliy yoki amaliy musobaqalar (matematika, dasturlash, fizika va h.k.) uchun. Qatnashchilar yakka yoki jamoa shaklida bellashadi.";
        fieldsInfo = [
          {
            'name': 'Prize Pool (Mukofotlar)',
            'desc':
                "G'oliblarga beriladigan sovg'alar yoki pul mukofoti (Masalan: 1-o'rin 5mln so'm, 2-o'rin Laptop)",
          },
          {
            'name': 'Olympiad Subject (Soha/Fan)',
            'desc':
                "Musobaqa fani yoki yo'nalishi (Masalan: Matematika, Python, Web dev)",
          },
          {
            'name': 'Scoring Rubric (Baholash mezonlari)',
            'desc':
                "Hakamlar qanday mezon bo'yicha baholaydi (Masalan: Aniqlik 40%, Tezlik 30%, Taqdimot 30%)",
          },
          {
            'name': 'Team Mode',
            'desc': "Yakka tartibda yoki Jamoa bo'lib qatnashish imkoniyati",
          },
        ];
        break;

      case 'Hackathon':
      case 'Ideathon':
        icon = LucideIcons.code;
        accentColor = Colors.deepPurple;
        title = type == 'Hackathon'
            ? "Xakaton Qo'llanmasi"
            : "Ideaton Qo'llanmasi";
        description =
            "Cheklangan vaqt (24-48 soat) ichida yangi dasturiy mahsulot yoki g'oya (prototype) yaratish musobaqasi.";
        fieldsInfo = [
          {
            'name': 'Max Team Size',
            'desc':
                "Bitta jamoada ko'pi bilan nechta a'zo bo'lishi mumkin (Masalan: 3-5 kishi)",
          },
          {
            'name': 'Required Tech-Stack',
            'desc':
                "Tavsiya etiladigan texnologiya va vositalar (Masalan: Flutter, Firebase, Python, AI API)",
          },
          {
            'name': 'GitHub Submission',
            'desc':
                "Dasturchilar kodi solingan GitHub repozitoriy havolasini topshirishi shartmi",
          },
        ];
        break;

      case 'Debate':
        icon = LucideIcons.megaphone;
        accentColor = Colors.orange;
        title = "Debat / Munozara Qo'llanmasi";
        description =
            "Nutq madaniyati, mantiq va argumentlash mahoratini sinovdan o'tkazuvchi intellektual bellashuv.";
        fieldsInfo = [
          {
            'name': 'Speaker Format',
            'desc':
                "Debat formati (Masalan: BP - British Parliamentary, WSDC, AP)",
          },
          {
            'name': 'Debate Motion (Mavzu)',
            'desc':
                "Muhokama qilinadigan rezolyutsiya/mavzu (Masalan: Ushbu palata AI ni maktabda qo'llashni qo'llab-quvvatlaydi)",
          },
          {
            'name': 'Round Count',
            'desc':
                "Tadbirdagi umumiy raundlar soni (Masalan: 4 saralash raundi va Final)",
          },
        ];
        break;

      case 'Marathon/Sports':
        icon = LucideIcons.activity;
        accentColor = Colors.green;
        title = "Marafon & Sport Tadbirlari Qo'llanmasi";
        description =
            "Yugurish, marafon, velopoyga hamda ochiq havodagi sport tadbirlarini tashkil etish uchun.";
        fieldsInfo = [
          {
            'name': 'Kit Collection Points',
            'desc':
                "Yuguruvchilar start paketini (nomer, futbolka) qayerdan oladi (Masalan: Magic City kassa oldi, 10:00-18:00)",
          },
          {
            'name': 'Tracking Prefix',
            'desc':
                "Qatnashchilar ko'krak raqami prefiksi (Masalan: RUN2026-, VIP-)",
          },
          {
            'name': 'Health Disclaimer',
            'desc':
                "Qatnashchilardan salomatlik bo'yicha mas'uliyat rozi-xati olinishi shartmi",
          },
        ];
        break;

      case 'Educational':
        icon = LucideIcons.graduationCap;
        accentColor = Colors.blue;
        title = "Ta'limiy Tadbirlar Qo'llanmasi";
        description =
            "Vebinar, master-klass, seminar hamda o'quv kurslar va treninglar uchun.";
        fieldsInfo = [
          {
            'name': 'Verified Certificate',
            'desc':
                "Tadbirni tamomlaganlarga tasdiqlangan va tekshiriluvchi raqamli sertifikat berilishi",
          },
          {
            'name': 'Speakers & Presenters',
            'desc':
                "Tadbirda ma'ruza qiladigan spikerlar va ekspertlar ro'yxati",
          },
        ];
        break;

      case 'ExternalLink':
        icon = LucideIcons.link;
        accentColor = Colors.teal;
        title = "Tashqi Havola (External Link) Qo'llanmasi";
        description =
            "Tadbir ro'yxatdan o'tishi boshqa tashqi veb-sayt orqali bo'lsa (Google Forms, Typeform, Eventbrite va h.k.).";
        fieldsInfo = [
          {
            'name': 'Registration URL',
            'desc':
                "Tashqi ro'yxatdan o'tish anketasi havolasi (Masalan: https://forms.google.com/...)",
          },
          {
            'name': 'Registration Deadline',
            'desc': "Tashqi ro'yxatdan o'tish yopiladigan aniq sana va vaqt",
          },
        ];
        break;

      default:
        return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentColor.withAlpha(isDark ? 25 : 15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withAlpha(80), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(40),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.grey.shade300
                            : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  LucideIcons.sparkles,
                  color: Colors.amber,
                  size: 20,
                ),
                tooltip: "AI Avto-Tavsiya",
                onPressed: () => _showAiTypeSuggestionDialog(type),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: accentColor.withAlpha(40)),
          const SizedBox(height: 12),
          Text(
            "📋 To'ldirilishi kerak bo'lgan maydonlar tushuntirishi:",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: accentColor,
            ),
          ),
          const SizedBox(height: 8),
          ...fieldsInfo.map(
            (info) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "• ",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey.shade300 : Colors.black87,
                        ),
                        children: [
                          TextSpan(
                            text: "${info['name']}: ",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextSpan(text: info['desc']),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAiTypeSuggestionDialog(String type) {
    HapticFeedback.mediumImpact();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Row(
            children: [
              Icon(LucideIcons.sparkles, color: Colors.amber, size: 24),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "✨ AI Avto-To'ldirish Yordamchisi",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Text(
            "$type turi uchun namunaviy ma'lumotlarni maydonlarga avtomatik joylashtirishni xohlaysizmi? Siz ularni keyinchalik o'zingizga moslab tahrirlashingiz mumkin.",
            style: const TextStyle(fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                "Bekor qilish",
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton.icon(
              icon: const Icon(LucideIcons.zap, size: 16),
              label: const Text("Joylashtirish"),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                HapticFeedback.heavyImpact();
                setState(() {
                  if (type == 'Olympiad' || type == 'Competition') {
                    if (_prizePoolController.text.isEmpty) {
                      _prizePoolController.text =
                          "1-o'rin 5,000,000 so'm, 2-o'rin Noutbuk, 3-o'rin Planshet";
                    }
                    if (_olympiadSubjectController.text.isEmpty) {
                      _olympiadSubjectController.text =
                          "Dasturlash & Algoritmlar";
                    }
                    if (_scoringRubricController.text.isEmpty) {
                      _scoringRubricController.text =
                          "1. Masalalar yechimi (50%)\n2. Ishlash tezligi (30%)\n3. Kod tozaligi va strukturasi (20%)";
                    }
                  } else if (type == 'Hackathon' || type == 'Ideathon') {
                    if (_maxTeamSizeController.text.isEmpty) {
                      _maxTeamSizeController.text = "4";
                    }
                    if (_techStackController.text.isEmpty) {
                      _techStackController.text =
                          "Flutter, Python, Firebase, Gemini AI";
                    }
                    _githubSubmissionRequired = true;
                  } else if (type == 'Debate') {
                    if (_debateSpeakerFormatController.text.isEmpty) {
                      _debateSpeakerFormatController.text =
                          "BP (British Parliamentary)";
                    }
                    if (_debateMotionController.text.isEmpty) {
                      _debateMotionController.text =
                          "Ushbu palata sun'iy intellektdan ta'lim tizimida foydalanishni qo'llab-quvvatlaydi";
                    }
                    if (_debateRoundCountController.text.isEmpty) {
                      _debateRoundCountController.text = "4";
                    }
                  } else if (type == 'Marathon/Sports') {
                    if (_kitCollectionPointsController.text.isEmpty) {
                      _kitCollectionPointsController.text =
                          "Markaziy bog' kassa binosi oldida (10:00 dan 18:00 gacha)";
                    }
                    if (_trackingPrefixController.text.isEmpty) {
                      _trackingPrefixController.text = "RUN2026-";
                    }
                    _healthDisclaimerRequired = true;
                  } else if (type == 'ExternalLink') {
                    if (_externalRegistrationUrlController.text.isEmpty) {
                      _externalRegistrationUrlController.text =
                          "https://forms.google.com/example-registration";
                    }
                  }
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(
                          LucideIcons.checkCircle2,
                          color: Colors.greenAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "$type uchun namunaviy ma'lumotlar muvaffaqiyatli kiritildi!",
                          ),
                        ),
                      ],
                    ),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    IconData icon, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? hintText,
    String? helperText,
  }) => TextField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      hintText: hintText,
      helperText: helperText,
      helperMaxLines: 2,
      prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.primary),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );

  void _showEventLimitReachedDialog(int limit) {
    HapticFeedback.heavyImpact();
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              const Icon(
                LucideIcons.shieldAlert,
                color: Colors.amber,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l.get('eventLimitReachedTitle'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Text(
            limit == 7
                ? l.get('eventLimitReachedMessagePro')
                : l.get('eventLimitReachedMessageFree'),
            style: TextStyle(
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(l.get('close')),
            ),
          ],
        );
      },
    );
  }

  void _showAddTimelineStepDialog() async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    DateTime stepDate = _selectedDate;
    TimeOfDay stepTime = const TimeOfDay(hour: 9, minute: 0);
    final titleController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text(
                'Add Timeline Step',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Step Title',
                      hintText: 'e.g. Opening Keynote',
                      filled: true,
                      fillColor: isDark ? Colors.black12 : Colors.grey.shade50,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(LucideIcons.textCursorInput),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: stepDate,
                              firstDate: DateTime.now().subtract(
                                const Duration(days: 365),
                              ),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                stepDate = picked;
                              });
                            }
                          },
                          icon: const Icon(LucideIcons.calendar, size: 16),
                          label: Text(
                            DateFormat('MMM dd, yyyy').format(stepDate),
                          ),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: stepTime,
                            );
                            if (picked != null) {
                              setDialogState(() {
                                stepTime = picked;
                              });
                            }
                          },
                          icon: const Icon(LucideIcons.clock, size: 16),
                          label: Text(stepTime.format(context)),
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;

                    final formattedTimeStr =
                        DateFormat('yyyy-MM-dd').format(stepDate) ==
                            DateFormat('yyyy-MM-dd').format(_selectedDate)
                        ? stepTime.format(context)
                        : '${DateFormat('MMM dd').format(stepDate)}, ${stepTime.format(context)}';

                    setState(() {
                      _timeline.add({'time': formattedTimeStr, 'title': title});
                    });

                    titleController.dispose();
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildAlbumGallerySection(
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          l.get('eventAlbumGallery') != 'eventAlbumGallery'
              ? l.get('eventAlbumGallery')
              : 'Event Album Gallery',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l.get('eventAlbumGalleryDesc') != 'eventAlbumGalleryDesc'
              ? l.get('eventAlbumGalleryDesc')
              : 'Add multiple images to showcase your event venue, past sessions, or materials.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // Add button
              GestureDetector(
                onTap: _pickAlbumImages,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.grey.withAlpha(50),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.imagePlus,
                        color: colorScheme.primary,
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Add Image',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Uploaded/Saved images
              ..._uploadedAlbumImageUrls.asMap().entries.map((entry) {
                final idx = entry.key;
                final url = entry.value;
                return Container(
                  width: 100,
                  height: 100,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    image: DecorationImage(
                      image: CachedNetworkImageProvider(parseStorageUrl(url)),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _uploadedAlbumImageUrls.removeAt(idx);
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.trash2,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }),
              // Local picked images
              ..._pickedAlbumImages.asMap().entries.map((entry) {
                final idx = entry.key;
                final xfile = entry.value;
                return Container(
                  width: 100,
                  height: 100,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    image: DecorationImage(
                      image: FileImage(File(xfile.path)),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _pickedAlbumImages.removeAt(idx);
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.trash2,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumFeatureGate({
    required bool isPremium,
    required Widget child,
    required String title,
  }) {
    if (isPremium) return child;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.5)
            : Colors.grey[200]!.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.lock, size: 22, color: Colors.grey.shade500),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$title (Premium Feature)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Upgrade to Eventure Pro to unlock this advanced feature.',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                context.push('/premium-paywall');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    LucideIcons.sparkles,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Unlock with Pro', // Consider localizing this if not done yet
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHubSelectorSection(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.radio, color: colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Tadbir joylanadigan Hublar',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tadbiringiz qaysi Hublarda ko\'rinishini tanlang (qidiruv orqali topishingiz mumkin):',
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<Hub>>(
          stream: context.read<FirestoreService>().getHubsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final hubs = snapshot.data ?? [];
            if (hubs.isEmpty) {
              return const Text('Mavjud Hublar yo\'q.');
            }

            final filteredHubs = hubs.where((h) {
              if (_hubSearchQuery.isEmpty) return true;
              final q = _hubSearchQuery.toLowerCase();
              return h.name.toLowerCase().contains(q) || h.category.toLowerCase().contains(q);
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  onChanged: (val) {
                    setState(() {
                      _hubSearchQuery = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Hub nomi yoki kategoriyasi bo\'yicha izlash...',
                    prefixIcon: const Icon(LucideIcons.search, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.withAlpha(60)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredHubs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Hub topilmadi: "$_hubSearchQuery"', style: TextStyle(color: Colors.grey.shade500)),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: filteredHubs.map((hub) {
                      final isSelected = _targetHubIds.contains(hub.id);
                      return FilterChip(
                        avatar: isSelected
                            ? const Icon(LucideIcons.check, size: 16, color: Colors.white)
                            : (hub.avatarUrl.isNotEmpty
                                ? CircleAvatar(backgroundImage: NetworkImage(hub.avatarUrl))
                                : const Icon(LucideIcons.users, size: 14)),
                        label: Text('${hub.name} (${hub.category})'),
                        selected: isSelected,
                        onSelected: (selected) {
                          HapticFeedback.lightImpact();
                          setState(() {
                            if (selected) {
                              _targetHubIds.add(hub.id);
                            } else {
                              _targetHubIds.remove(hub.id);
                            }
                          });
                        },
                        selectedColor: colorScheme.primary,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : null,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    }).toList(),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class LocationMapPicker extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  const LocationMapPicker({super.key, this.initialLat, this.initialLng});

  @override
  State<LocationMapPicker> createState() => _LocationMapPickerState();
}

class _LocationMapPickerState extends State<LocationMapPicker> {
  LatLng _currentCenter = const LatLng(41.2995, 69.2401);
  GoogleMapController? _mapController;
  bool _isMoving = false;
  String _address = 'Move the map to select location';
  bool _isGeocoding = false;

  bool _isValidLatLng(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    return lat >= -90.0 && lat <= 90.0 && lng >= -180.0 && lng <= 180.0;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null &&
        widget.initialLng != null &&
        _isValidLatLng(widget.initialLat, widget.initialLng)) {
      _currentCenter = LatLng(widget.initialLat!, widget.initialLng!);
      _geocodePosition(_currentCenter);
    } else {
      _currentCenter = const LatLng(41.2995, 69.2401);
      _geocodePosition(_currentCenter);
    }
  }

  Future<void> _geocodePosition(LatLng position) async {
    setState(() {
      _isGeocoding = true;
    });
    try {
      final placemarks = await geo.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final pm = placemarks.first;
        final name = pm.name ?? '';
        final street = pm.street ?? '';
        final subLocality = pm.subLocality ?? '';
        final locality = pm.locality ?? '';
        final country = pm.country ?? '';

        final parts = [
          street.isNotEmpty ? street : name,
          subLocality,
          locality,
          country,
        ].where((s) => s.isNotEmpty).toList();
        setState(() {
          _address = parts.join(', ');
          _isGeocoding = false;
        });
      } else {
        setState(() {
          _address =
              '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
          _isGeocoding = false;
        });
      }
    } catch (e) {
      setState(() {
        _address =
            '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
        _isGeocoding = false;
      });
    }
  }

  Future<void> _goToMyLocation() async {
    final l = AppLocalizations.of(context);
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.get('locationDisabled'))));
      }
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.get('locationDenied'))));
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.get('locationDenied'))));
      }
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition();
      final target = LatLng(position.latitude, position.longitude);
      if (!_isValidLatLng(target.latitude, target.longitude)) return;
      setState(() {
        _currentCenter = target;
      });
      if (_mapController != null) {
        _mapController!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: target, zoom: 15),
          ),
        );
      }
      _geocodePosition(target);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    const String darkMapStyle = '''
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.get('mapPickerTitle'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final centerOffset = constraints.maxHeight / 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _currentCenter,
                  zoom: widget.initialLat != null ? 15 : 12,
                ),
                onMapCreated: (controller) => _mapController = controller,
                onCameraMoveStarted: () {
                  setState(() {
                    _isMoving = true;
                  });
                },
                onCameraMove: (position) {
                  _currentCenter = position.target;
                },
                onCameraIdle: () {
                  setState(() {
                    _isMoving = false;
                  });
                  _geocodePosition(_currentCenter);
                },
                style: isDark ? darkMapStyle : null,
                zoomControlsEnabled: false,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
              ),

              Positioned(
                bottom: centerOffset - 2,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isMoving ? 0.3 : 0.7,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: _isMoving ? 6 : 14,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(150),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),

              Positioned(
                bottom: centerOffset,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  transform: Matrix4.translationValues(
                    0,
                    _isMoving ? -18.0 : 0.0,
                    0,
                  ),
                  child: Icon(
                    LucideIcons.mapPin,
                    color: colorScheme.primary,
                    size: 42,
                  ),
                ),
              ),

              Positioned(
                top: 16,
                right: 16,
                child: FloatingActionButton(
                  mini: true,
                  heroTag: 'picker_locate_me',
                  backgroundColor: colorScheme.primary,
                  onPressed: _goToMyLocation,
                  child: const Icon(
                    LucideIcons.locate,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),

              Positioned(
                bottom: 24,
                left: 16,
                right: 16,
                child: Card(
                  elevation: 10,
                  shadowColor: Colors.black38,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: colorScheme.primary.withAlpha(40),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: _isGeocoding
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      LucideIcons.mapPin,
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
                                    _isMoving
                                        ? 'Selecting...'
                                        : 'Selected Location',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _address,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isMoving || _isGeocoding
                                ? null
                                : () {
                                    Navigator.of(context).pop({
                                      'latLng': _currentCenter,
                                      'address': _address,
                                    });
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              l.get('confirmLocation'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
