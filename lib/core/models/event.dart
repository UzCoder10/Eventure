import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  final String id;
  final String title;
  final DateTime date;
  final String location;
  final String category;
  final bool isOnline;
  final String description;
  final int expPoints;
  final String badgeToEarn;
  final List<String> technicalSkills;
  final List<String> schedule;
  final List<String> registrationQuestions;
  final String organizerInfo;
  final String organizerId;
  final String organizationId;
  final String organizationName;
  final String organizationLogoUrl;
  final String createdBy;
  final List<String> authorizedCoordinators;
  final String organizerName;
  final String imageUrl;
  bool isApplied;
  final bool hasQuiz;
  final String gameStatus; // pending | scheduled | active | finished
  final DateTime? quizStartTime;
  final int secondsPerQuestion;
  final List<Map<String, dynamic>> timeline;
  final double? lat;
  final double? lng;

  // New features: Tiers, Ticketing, Type-Specific parameters
  final String? regionId;
  final String? districtId;
  final String? parentEventId;
  final String eventType; // 'Normal', 'Coworking', 'Olympiad', 'Marathon/Sports', 'Competition', 'Debate', 'Hackathon', 'Ideathon'
  final bool isPaid;
  final String? paymentLink;
  final List<String> imageAlbumUrls;

  // Parent-Child and Local Overrides
  final bool isParentEvent;
  final List<String> targetRegions;
  final String? localStartTime;
  final String? localEndTime;
  final DateTime? registrationDeadline;
  final String? localAddressDescription;

  // Hackathon/Ideathon
  final int? maxTeamSize;
  final String? techStackRequirements;
  final bool? githubSubmissionRequired;

  // Marathon/Sports
  final String? kitCollectionPoints;
  final String? trackingNumberPrefix;
  final bool? healthDisclaimerRequired;

  // Olympiad/Competition
  final String? prizePool;
  final String? olympiadSubject;
  final String? scoringRubric;

  // Debate
  final String? debateSpeakerFormat;
  final String? debateMotion;
  final int? debateRoundCount;

  // Dynamic Type-Specific Stage 5 Parameters
  final String? externalRegistrationUrl;
  final bool isTeamRegistration;
  final bool hasVerifiedCertificate;
  final List<Map<String, dynamic>> speakers;
  final String? accessGateCode;
  final int dataRetentionDays;
  final List<String> targetHubIds;

  Event({
    required this.id,
    required this.title,
    required this.date,
    required this.location,
    required this.category,
    required this.isOnline,
    this.description = '',
    this.expPoints = 0,
    this.badgeToEarn = '',
    this.technicalSkills = const [],
    this.schedule = const [],
    this.registrationQuestions = const [],
    this.organizerInfo = '',
    this.organizerId = '',
    this.organizationId = '',
    this.organizationName = '',
    this.organizationLogoUrl = '',
    this.createdBy = '',
    this.authorizedCoordinators = const [],
    this.organizerName = '',
    this.imageUrl = '',
    this.isApplied = false,
    this.hasQuiz = false,
    this.gameStatus = 'pending',
    this.quizStartTime,
    this.secondsPerQuestion = 15,
    this.timeline = const [],
    this.lat,
    this.lng,
    this.regionId,
    this.districtId,
    this.parentEventId,
    this.eventType = 'Normal',
    this.isPaid = false,
    this.paymentLink,
    this.imageAlbumUrls = const [],
    this.isParentEvent = false,
    this.targetRegions = const [],
    this.localStartTime,
    this.localEndTime,
    this.registrationDeadline,
    this.localAddressDescription,
    this.maxTeamSize,
    this.techStackRequirements,
    this.githubSubmissionRequired,
    this.kitCollectionPoints,
    this.trackingNumberPrefix,
    this.healthDisclaimerRequired,
    this.prizePool,
    this.olympiadSubject,
    this.scoringRubric,
    this.debateSpeakerFormat,
    this.debateMotion,
    this.debateRoundCount,
    this.externalRegistrationUrl,
    this.isTeamRegistration = false,
    this.hasVerifiedCertificate = false,
    this.speakers = const [],
    this.accessGateCode,
    this.dataRetentionDays = 1,
    this.targetHubIds = const [],
  });

  factory Event.fromMap(Map<String, dynamic> map, String id) {
    DateTime parsedDate;
    final dateVal = map['date'];
    if (dateVal is Timestamp) {
      parsedDate = dateVal.toDate();
    } else if (dateVal is String) {
      parsedDate = DateTime.tryParse(dateVal) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    DateTime? parsedQuizStart;
    final quizStartVal = map['quizStartTime'];
    if (quizStartVal is Timestamp) {
      parsedQuizStart = quizStartVal.toDate();
    } else if (quizStartVal is String) {
      parsedQuizStart = DateTime.tryParse(quizStartVal);
    }

    DateTime? parsedDeadline;
    final deadlineVal = map['registrationDeadline'];
    if (deadlineVal is Timestamp) {
      parsedDeadline = deadlineVal.toDate();
    } else if (deadlineVal is String) {
      parsedDeadline = DateTime.tryParse(deadlineVal);
    }

    final orgId = map['organization_id'] ?? map['organizationId'] ?? '';
    final orgName = map['organization_name'] ?? map['organizerName'] ?? '';
    final creator = map['created_by'] ?? map['organizerId'] ?? '';

    double? lat;
    double? lng;
    if (map['lat'] != null) {
      lat = (map['lat'] as num).toDouble();
    }
    if (map['lng'] != null) {
      lng = (map['lng'] as num).toDouble();
    }
    final geo = map['geopoint'];
    if (geo is GeoPoint) {
      lat = geo.latitude;
      lng = geo.longitude;
    }

    return Event(
      id: id,
      title: map['title'] ?? '',
      date: parsedDate,
      location: map['location'] ?? '',
      category: map['category'] ?? '',
      isOnline: map['isOnline'] ?? false,
      description: map['description'] ?? '',
      expPoints: map['expPoints'] ?? 0,
      badgeToEarn: map['badgeToEarn'] ?? '',
      technicalSkills: List<String>.from(map['technicalSkills'] ?? []),
      schedule: List<String>.from(map['schedule'] ?? []),
      registrationQuestions: List<String>.from(map['registrationQuestions'] ?? []),
      organizerInfo: map['organizerInfo'] ?? '',
      organizerId: creator,
      organizationId: orgId,
      organizationName: orgName,
      organizationLogoUrl: map['organization_logo_url'] ?? '',
      createdBy: creator,
      authorizedCoordinators: List<String>.from(map['authorized_coordinators'] ?? []),
      organizerName: orgName,
      imageUrl: map['imageUrl'] ?? '',
      hasQuiz: map['hasQuiz'] ?? false,
      gameStatus: map['gameStatus'] ?? 'pending',
      quizStartTime: parsedQuizStart,
      secondsPerQuestion: map['secondsPerQuestion'] ?? 15,
      timeline: List<Map<String, dynamic>>.from(
        (map['timeline'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)) ?? []
      ),
      lat: lat,
      lng: lng,
      regionId: map['regionId'],
      districtId: map['districtId'],
      parentEventId: map['parentEventId'],
      isParentEvent: map['isParentEvent'] ?? false,
      targetRegions: List<String>.from(map['targetRegions'] ?? []),
      localStartTime: map['localStartTime'],
      localEndTime: map['localEndTime'],
      registrationDeadline: parsedDeadline,
      localAddressDescription: map['localAddressDescription'],
      eventType: map['eventType'] ?? 'Normal',
      isPaid: map['isPaid'] ?? false,
      paymentLink: map['paymentLink'],
      imageAlbumUrls: List<String>.from(map['imageAlbumUrls'] ?? []),
      maxTeamSize: map['maxTeamSize'],
      techStackRequirements: map['techStackRequirements'],
      githubSubmissionRequired: map['githubSubmissionRequired'],
      kitCollectionPoints: map['kitCollectionPoints'],
      trackingNumberPrefix: map['trackingNumberPrefix'],
      healthDisclaimerRequired: map['healthDisclaimerRequired'],
      prizePool: map['prizePool'],
      olympiadSubject: map['olympiadSubject'],
      scoringRubric: map['scoringRubric'],
      debateRoundCount: map['debateRoundCount'],
      externalRegistrationUrl: map['externalRegistrationUrl'],
      isTeamRegistration: map['isTeamRegistration'] ?? false,
      hasVerifiedCertificate: map['hasVerifiedCertificate'] ?? false,
      speakers: map['speakers'] != null
          ? List<Map<String, dynamic>>.from(
              (map['speakers'] as List).map((e) => Map<String, dynamic>.from(e as Map)))
          : const [],
      accessGateCode: map['accessGateCode'],
      dataRetentionDays: map['dataRetentionDays'] ?? 1,
      targetHubIds: List<String>.from(map['targetHubIds'] ?? map['hubIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'date': Timestamp.fromDate(date),
      'location': location,
      'category': category,
      'isOnline': isOnline,
      'description': description,
      'expPoints': expPoints,
      'badgeToEarn': badgeToEarn,
      'technicalSkills': technicalSkills,
      'schedule': schedule,
      'registrationQuestions': registrationQuestions,
      'organizerInfo': organizerInfo,
      'organizerId': organizerId,
      'organizationId': organizationId,
      'organization_id': organizationId,
      'organization_name': organizationName,
      'organization_logo_url': organizationLogoUrl,
      'created_by': createdBy,
      'authorized_coordinators': authorizedCoordinators,
      'organizerName': organizerName,
      'imageUrl': imageUrl,
      'hasQuiz': hasQuiz,
      'gameStatus': gameStatus,
      if (quizStartTime != null) 'quizStartTime': Timestamp.fromDate(quizStartTime!),
      'secondsPerQuestion': secondsPerQuestion,
      'timeline': timeline,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      'regionId': regionId,
      'districtId': districtId,
      'parentEventId': parentEventId,
      'isParentEvent': isParentEvent,
      'targetRegions': targetRegions,
      'localStartTime': localStartTime,
      'localEndTime': localEndTime,
      if (registrationDeadline != null) 'registrationDeadline': Timestamp.fromDate(registrationDeadline!),
      'localAddressDescription': localAddressDescription,
      'eventType': eventType,
      'isPaid': isPaid,
      'paymentLink': paymentLink,
      'imageAlbumUrls': imageAlbumUrls,
      'maxTeamSize': maxTeamSize,
      'techStackRequirements': techStackRequirements,
      'githubSubmissionRequired': githubSubmissionRequired,
      'kitCollectionPoints': kitCollectionPoints,
      'trackingNumberPrefix': trackingNumberPrefix,
      'healthDisclaimerRequired': healthDisclaimerRequired,
      'prizePool': prizePool,
      'olympiadSubject': olympiadSubject,
      'scoringRubric': scoringRubric,
      'debateSpeakerFormat': debateSpeakerFormat,
      'debateMotion': debateMotion,
      'debateRoundCount': debateRoundCount,
      'externalRegistrationUrl': externalRegistrationUrl,
      'isTeamRegistration': isTeamRegistration,
      'hasVerifiedCertificate': hasVerifiedCertificate,
      'speakers': speakers,
      'accessGateCode': accessGateCode,
      'dataRetentionDays': dataRetentionDays,
      'targetHubIds': targetHubIds,
    };
  }

  /// Returns a formatted location string guaranteed to include Province/Region if available
  /// E.g., "Sirdaryo • Sayxunobod tumani, 10-maktab" or "Online"
  String get displayLocation {
    if (isOnline) return 'Online';
    final loc = location.trim();
    final reg = regionId?.trim() ?? '';
    final dis = districtId?.trim() ?? '';

    String prefix = '';
    if (reg.isNotEmpty) {
      prefix = reg;
    }
    if (dis.isNotEmpty) {
      if (prefix.isNotEmpty) {
        prefix += ', $dis';
      } else {
        prefix = dis;
      }
    }

    if (loc.isEmpty) {
      return prefix.isNotEmpty ? prefix : 'Uzbekistan';
    }

    if (prefix.isEmpty) return loc;

    if (loc.toLowerCase().contains(reg.toLowerCase()) && reg.isNotEmpty) {
      return loc;
    }

    return '$prefix • $loc';
  }
}
