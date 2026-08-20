import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:animate_do/animate_do.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/models/event.dart';
import '../../core/models/hub.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import '../premium/premium_paywall_screen.dart';
import '../../core/widgets/eventure_image.dart';
import '../../core/widgets/mascot_widget.dart';

class AIChatScreen extends StatefulWidget {
  const AIChatScreen({super.key});

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  MascotState _mascotState = MascotState.greeting;
  String _selectedLength = 'Medium';
  List<Event> _events = [];
  StreamSubscription? _eventsSubscription;

  String _aiGoals = '';
  String _aiAge = '';
  String _aiGender = '';
  List<String> _aiRegions = [];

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

  @override
  void initState() {
    super.initState();
    _subscribeToEvents();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAiOnboarding();
      // Pass UID so history is scoped per account — no cross-account leakage
      final uid = context.read<FirebaseAuthService>().cachedUserProfile?.uid;
      if (uid != null) _loadChatHistory(uid);
    });
  }

  Future<void> _checkAiOnboarding() async {
    final profile = context.read<FirebaseAuthService>().cachedUserProfile;
    if (profile == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(profile.uid)
          .get();
      final data = doc.data() ?? {};
      final hasCompleted = data['hasCompletedAiOnboarding'] == true;
      if (!hasCompleted) {
        _showOnboardingDialog(profile.uid, profile.interests);
      } else {
        setState(() {
          _aiGoals = data['aiGoals'] ?? '';
          _aiAge = data['aiAge'] ?? '';
          _aiGender = data['aiGender'] ?? '';
          _aiRegions = List<String>.from(data['aiRegions'] ?? []);
        });
      }
    } catch (e) {
      debugPrint('Error checking AI onboarding: $e');
    }
  }

  void _showOnboardingDialog(String uid, List<String> currentInterests) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final goalsController = TextEditingController();
    final ageController = TextEditingController();
    String selectedGender = 'Male';
    final List<String> selectedInterests = List.from(currentInterests);
    final List<String> selectedRegions = [];

    final locale = Localizations.localeOf(context).languageCode;
    final contextHeader = locale == 'uz'
        ? "AI sizning ma'lumotlaringizga tayangan holatda javob beradi"
        : locale == 'ru'
        ? "AI отвечает, опираясь на ваши данные"
        : "AI answers, relying on your personal preferences";

    final regionTitle = locale == 'uz'
        ? "Sizga qulay bo‘lgan tadbir joylashuvlari"
        : locale == 'ru'
        ? "Удобные локации мероприятий"
        : "Convenient event locations";

    final List<String> regionsList = [
      'Toshkent',
      'Samarqand',
      'Buxoro',
      'Andijon',
      'Farg\'ona',
      'Namangan',
      'Xorazm',
      'Navoiy',
      'Jizzax',
      'Sirdaryo',
      'Qashqadaryo',
      'Surxondaryo',
      'Qoraqalpog\'iston',
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              title: Text(
                l.get('aiOnboardingTitle'),
                style: const TextStyle(fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        contextHeader,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      l.get('goals'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: goalsController,
                      decoration: InputDecoration(
                        hintText: 'e.g. Find coding hackathons',
                        filled: true,
                        fillColor: isDark
                            ? Colors.black12
                            : Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      l.get('age'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'e.g. 21',
                        filled: true,
                        fillColor: isDark
                            ? Colors.black12
                            : Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      l.get('gender'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGender,
                      dropdownColor: isDark
                          ? const Color(0xFF1E1E2C)
                          : Colors.white,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: isDark
                            ? Colors.black12
                            : Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        DropdownMenuItem(value: 'Male', child: Text(AppLocalizations.of(context).get('genderMale'))),
                        DropdownMenuItem(
                          value: 'Female',
                          child: Text(AppLocalizations.of(context).get('genderFemale')),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedGender = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    Text(
                      regionTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: regionsList.map((region) {
                        final isSelected = selectedRegions.contains(region);
                        return FilterChip(
                          label: Text(region),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() {
                              if (selected) {
                                selectedRegions.add(region);
                              } else {
                                selectedRegions.remove(region);
                              }
                            });
                          },
                          selectedColor: colorScheme.primary.withAlpha(40),
                          checkmarkColor: colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      l.get('interests'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((interest) {
                        final isSelected = selectedInterests.contains(interest);
                        return FilterChip(
                          label: Text(interest),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() {
                              if (selected) {
                                selectedInterests.add(interest);
                              } else {
                                selectedInterests.remove(interest);
                              }
                            });
                          },
                          selectedColor: colorScheme.primary.withAlpha(40),
                          checkmarkColor: colorScheme.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final goals = goalsController.text.trim();
                      final ageStr = ageController.text.trim();
                      if (goals.isEmpty ||
                          ageStr.isEmpty ||
                          selectedInterests.isEmpty ||
                          selectedRegions.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l.get('fillRequired'))),
                        );
                        return;
                      }

                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .update({
                            'aiGoals': goals,
                            'aiAge': ageStr,
                            'aiGender': selectedGender,
                            'interests': selectedInterests,
                            'aiRegions': selectedRegions,
                            'hasCompletedAiOnboarding': true,
                          });

                      setState(() {
                        _aiGoals = goals;
                        _aiAge = ageStr;
                        _aiGender = selectedGender;
                        _aiRegions = selectedRegions;
                      });

                      goalsController.dispose();
                      ageController.dispose();
                      if (context.mounted) {
                        Navigator.pop(ctx);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      l.get('close'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  final Map<String, Future<Event?>> _eventFutureCache = {};
  final Map<String, Future<Map<String, dynamic>?>> _hubFutureCache = {};

  Future<Event?> _getCachedEventFuture(String eventId) {
    return _eventFutureCache.putIfAbsent(
      eventId,
      () => context.read<FirestoreService>().getEventById(eventId),
    );
  }

  Future<Map<String, dynamic>?> _getCachedHubFuture(String hubId) {
    return _hubFutureCache.putIfAbsent(hubId, () => _fetchHubDetails(hubId));
  }

  List<Widget> _parseResponseAndBuildCards(
    String text,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    final List<Widget> widgets = [];
    final isDark = theme.brightness == Brightness.dark;

    final lines = text.split('\n');
    for (final line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      final eventRegex = RegExp(r'\[EVENT:([a-zA-Z0-9_-]+)\]');
      final hubRegex = RegExp(r'\[HUB:([a-zA-Z0-9_-]+)\]');

      final eventMatches = eventRegex.allMatches(line);
      final hubMatches = hubRegex.allMatches(line);

      // Clean the line by removing raw recommendation tags
      String cleanLine = line
          .replaceAll(RegExp(r'\[EVENT:[a-zA-Z0-9_-]+\]'), '')
          .replaceAll(RegExp(r'\[HUB:[a-zA-Z0-9_-]+\]'), '')
          .trim();

      // Skip bullet points if they become empty after removing tags
      if (cleanLine == '-' || cleanLine == '*' || cleanLine == '•') {
        cleanLine = '';
      }

      if (cleanLine.isNotEmpty) {
        widgets.add(
          MarkdownBody(
            data: cleanLine,
            styleSheet: MarkdownStyleSheet(
              p: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 15,
                height: 1.4,
              ),
              h1: TextStyle(
                color: colorScheme.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              h2: TextStyle(
                color: colorScheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              h3: TextStyle(
                color: colorScheme.primary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              listBullet: TextStyle(color: colorScheme.primary),
            ),
          ),
        );
      }

      // Add deep-linked cards immediately under the sentence/paragraph referencing them
      for (final match in eventMatches) {
        final eventId = match.group(1);
        if (eventId != null) {
          widgets.add(
            KeyedSubtree(
              key: ValueKey('event_card_$eventId'),
              child: FutureBuilder<Event?>(
                future: _getCachedEventFuture(eventId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.done &&
                      snapshot.hasData &&
                      snapshot.data != null) {
                    final event = snapshot.data!;
                    return RepaintBoundary(
                      child: _buildEventDeepLinkCard(
                        event,
                        theme,
                        colorScheme,
                        l,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
        }
      }

      for (final match in hubMatches) {
        final hubId = match.group(1);
        if (hubId != null) {
          widgets.add(
            KeyedSubtree(
              key: ValueKey('hub_card_$hubId'),
              child: FutureBuilder<Map<String, dynamic>?>(
                future: _getCachedHubFuture(hubId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.done &&
                      snapshot.hasData &&
                      snapshot.data != null) {
                    final hub = snapshot.data!;
                    return RepaintBoundary(
                      child: _buildHubDeepLinkCard(
                        hubId,
                        hub,
                        theme,
                        colorScheme,
                        l,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),
          );
        }
      }
    }

    return widgets;
  }

  Future<Map<String, dynamic>?> _fetchHubDetails(String hubId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('hubs')
          .doc(hubId)
          .get();
      if (doc.exists && doc.data() != null) {
        return doc.data();
      }
      final orgDoc = await FirebaseFirestore.instance
          .collection('organization_hubs')
          .doc(hubId)
          .get();
      if (orgDoc.exists && orgDoc.data() != null) {
        final data = orgDoc.data()!;
        return {
          'name': data['name'] ?? data['titleBranding'] ?? 'Org Hub',
          'description': data['titleBranding'] ?? 'Premium Organization Hub',
          'logoUrl': data['hub_logo_url'] ?? data['logoUrl'] ?? '',
          'isOrgHub': true,
        };
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Widget _buildEventDeepLinkCard(
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/event-detail/${event.id}', extra: event);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.primary.withAlpha(30)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 50,
                  height: 50,
                  color: colorScheme.primary.withAlpha(20),
                  child: event.imageUrl.isNotEmpty
                      ? buildEventureImage(
                          imageUrl: event.imageUrl,
                          fit: BoxFit.cover,
                        )
                      : Icon(LucideIcons.calendar, color: colorScheme.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 12,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.location,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: colorScheme.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHubDeepLinkCard(
    String hubId,
    Map<String, dynamic> hub,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    final name = hub['name'] as String? ?? 'Community Hub';
    final description = hub['description'] as String? ?? '';
    final logoUrl = hub['logoUrl'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/hub-detail/$hubId');
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.primary.withAlpha(30)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 50,
                  height: 50,
                  color: colorScheme.primary.withAlpha(20),
                  child: logoUrl.isNotEmpty
                      ? buildEventureImage(imageUrl: logoUrl, fit: BoxFit.cover)
                      : Icon(LucideIcons.users, color: colorScheme.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: colorScheme.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _requestCareerPrediction() async {
    final l = AppLocalizations.of(context);
    final prompt = l.locale.languageCode == 'uz'
        ? "Mening profilim, qiziqishlarim, maqsadlarim va XP darajamdan kelib chiqib, kelajakdagi martaba hisobotini (Predict Career Path) yarating."
        : l.locale.languageCode == 'ru'
        ? "На основе моего профиля, интересов, целей и уровня XP составьте отчет о прогнозировании карьеры (Predict Career Path)."
        : "Based on my profile, interests, goals, and XP, generate a Future Career Predictive Report.";

    await _sendMessage(prompt);
  }

  Widget _buildCareerPredictorBanner() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
              : [Colors.blue.shade50, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.primary.withAlpha(50)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.compass,
              color: colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.get('predictCareer'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Get AI career advice based on your profile telemetry',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _isLoading ? null : _requestCareerPrediction,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              elevation: 0,
            ),
            child: const Text(
              'Predict',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  int _getRemainingPrompts(UserModel? profile) {
    if (profile == null) return 0;
    if (profile.isAdminBypass) return 999;
    if (!profile.isPremium) return 0;
    const limit = 10;
    return (limit - profile.dailyAiRequestsCount).clamp(0, limit);
  }

  /// Loads chat history scoped to [uid] — each account has its own private history.
  Future<void> _loadChatHistory(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final historyKey = 'ai_chat_history_$uid';
    final historyString = prefs.getString(historyKey);
    if (historyString != null && historyString.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(historyString);
        final List<Map<String, String>> loadedMessages = decoded.map((item) {
          return Map<String, String>.from(item as Map);
        }).toList();
        if (loadedMessages.isNotEmpty) {
          setState(() {
            _messages.clear();
            _messages.addAll(loadedMessages);
          });
          _scrollToBottom();
          return;
        }
      } catch (e) {
        debugPrint('Error loading chat history: $e');
      }
    }

    if (!mounted) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _messages.clear();
      _messages.add({
        'role': 'assistant',
        'text': l.locale.languageCode == 'uz'
            ? 'Salom! Men Eventure AI yordamchisiman. Sizga tadbirlarni topishda va portfoliongizni oshirishda yordam beraman. Savolingizni bering!'
            : l.locale.languageCode == 'ru'
            ? 'Привет! Я ИИ-помощник Eventure. Я помогу вам найти мероприятия и прокачать портфолио. Задайте свой вопрос!'
            : 'Hello! I am Eventure AI Assistant. I will help you discover events and build your portfolio. Ask me anything!',
      });
    });
  }

  /// Saves chat history scoped to the current user's UID.
  Future<void> _saveChatHistory() async {
    final uid = context.read<FirebaseAuthService>().cachedUserProfile?.uid;
    if (uid == null) return; // No user — don't persist anything
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ai_chat_history_$uid', jsonEncode(_messages));
  }

  void _subscribeToEvents() {
    _eventsSubscription = context
        .read<FirestoreService>()
        .getEventsStream()
        .listen((eventsList) {
          if (mounted) {
            setState(() {
              _events = eventsList;
            });
          }
        });
  }

  // Prompts count managed on Firestore now

  List<String> _getPresetPrompts() {
    final lang = AppLocalizations.of(context).locale.languageCode;
    if (lang == 'uz') {
      return [
        "🎯 Menga mos eng zo'r eventlarni tavsiya eting",
        "⚡ XP ballarimni va darajamni tez oshirish sirlari",
        "🚀 90 kunlik shaxsiy karyera va o'sish rejasi",
        "🤝 Soham bo'yicha kuchli networking qilish maslahatlari",
      ];
    } else if (lang == 'ru') {
      return [
        "🎯 Посоветуйте ТОП-события по моим интересам",
        "⚡ Как быстрее прокачать XP и уровни в Eventure?",
        "🚀 90-дневный личный план развития и карьеры",
        "🤝 Секреты эффективного нетворкинга на эвентах",
      ];
    } else {
      return [
        "🎯 Recommend TOP events matching my interests",
        "⚡ Fast XP level-up strategies & growth tips",
        "🚀 Generate a 90-day personal career growth plan",
        "🤝 Expert event networking & community tips",
      ];
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final position = _scrollController.position;
        if (position.maxScrollExtent - position.pixels < 250) {
          _scrollController.animateTo(
            position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  void _forceScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading) return;

    // Retrieve profile details before any async gaps to ensure BuildContext is safely used
    final profile = context.read<FirebaseAuthService>().cachedUserProfile;
    if (profile == null) return;

    // Intercept before firing prompt stream
    final now = DateTime.now().toUtc();
    final startOfDay = DateTime.utc(now.year, now.month, now.day);
    int currentDayQueryCount = 0;
    try {
      final logsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(profile.uid)
          .collection('ai_usage_logs')
          .where(
            'timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay),
          )
          .get();
      currentDayQueryCount = logsSnapshot.docs.length;
    } catch (e) {
      debugPrint('Error counting AI queries: $e');
    }

    if (!profile.isPremium && !profile.isAdminBypass) {
      if (!mounted) return;
      context.push('/premium-paywall');
      return;
    }

    if (currentDayQueryCount >= 10 && !profile.isAdminBypass) {
      if (!mounted) return;
      final locale = Localizations.localeOf(context).languageCode;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            locale == 'uz'
                ? "Limitga yetdingiz"
                : (locale == 'ru' ? "Лимит исчерпан" : "Limit Reached"),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            locale == 'uz'
                ? "Eventure Pro a'zolarining kunlik AI so'rovlar limiti (10 ta) tugadi!"
                : "Дневной лимит ИИ-запросов для Eventure Pro (10) исчерпан!",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context).get('ok')),
            ),
          ],
        ),
      );
      return;
    }

    final name = profile.fullName;
    final interests = profile.interests.join(', ');
    final xp = profile.totalExpPoints;
    final hubs = profile.joinedHubs.join(', ');

    // Budget check using Firestore
    final firestoreService = context.read<FirestoreService>();
    final allowed = await firestoreService.incrementAiRequestCounter(
      profile.uid,
    );
    if (!allowed) {
      if (!mounted) return;
      if (!profile.isPremium && !profile.isAdminBypass) {
        context.push('/premium-paywall?isLimitBreach=true');
      } else {
        _showLimitReachedAlert();
      }
      return;
    }

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isLoading = true;
      _mascotState = MascotState.thinking;
    });
    _saveChatHistory();
    _inputController.clear();
    _forceScrollToBottom();
    HapticFeedback.lightImpact();

    // ── Step 1: Build live event context ──────────────────────────────────
    List<Event> liveEvents = [];
    try {
      final eventsSnapshot = await FirebaseFirestore.instance
          .collection('events')
          .get();
      final allFetched = eventsSnapshot.docs
          .map((doc) => Event.fromMap(doc.data(), doc.id))
          .toList();
      liveEvents = allFetched.where((e) {
        final isPassed = e.date.isBefore(now) || (e.registrationDeadline != null && e.registrationDeadline!.isBefore(now));
        return !isPassed;
      }).toList();
    } catch (fetchError) {
      debugPrint(
        '[Antigravity] Firestore fetch failed, using stream cache: $fetchError',
      );
      liveEvents = _events.where((e) {
        final isPassed = e.date.isBefore(now) || (e.registrationDeadline != null && e.registrationDeadline!.isBefore(now));
        return !isPassed;
      }).toList();
    }

    final userInterestSet = profile.interests
        .map((i) => i.trim().toLowerCase())
        .toSet();
    final userRegionSet = _aiRegions.map((r) => r.trim().toLowerCase()).toSet();

    final eventsSummary = liveEvents
        .map((e) {
          final deadline = e.registrationDeadline != null
              ? 'Deadline: ${e.registrationDeadline}'
              : 'No deadline';
          final interestMatch =
              userInterestSet.isEmpty ||
              userInterestSet.contains(e.category.trim().toLowerCase());
          final regionMatch =
              userRegionSet.isEmpty ||
              e.isOnline ||
              userRegionSet.any(
                (r) =>
                    e.location.toLowerCase().contains(r) ||
                    (e.regionId?.toLowerCase().contains(r) ?? false) ||
                    e.targetRegions.any((tr) => tr.toLowerCase().contains(r)),
              );
          final tags = [
            if (interestMatch) 'INTEREST_MATCH',
            if (regionMatch) 'REGION_MATCH',
            if (e.isOnline) 'ONLINE',
          ].join(', ');
          return '- [${tags.isEmpty ? 'GENERAL' : tags}] ${e.title} '
              '(Category: ${e.category}, Date: ${e.date}, $deadline, '
              'Location: ${e.location}, ID: ${e.id}, '
              'Description: ${e.description.isNotEmpty ? e.description.substring(0, e.description.length.clamp(0, 120)) : "N/A"})';
        })
        .join('\n');

    List<Hub> liveHubs = [];
    try {
      final hubsSnapshot = await FirebaseFirestore.instance
          .collection('hubs')
          .get();
      liveHubs = hubsSnapshot.docs
          .map((doc) => Hub.fromMap(doc.data(), doc.id))
          .where((h) => !h.isPrivate)
          .toList();
    } catch (hubsFetchError) {
      debugPrint('[Antigravity] Firestore hubs fetch failed: $hubsFetchError');
    }

    final hubsSummary = liveHubs
        .map((h) {
          return '- ${h.name} (Category: ${h.category}, ID: ${h.id}, Description: ${h.description})';
        })
        .join('\n');

    String lengthConstraint = '';
    if (_selectedLength == 'Short') {
      lengthConstraint =
          '[SHORT] CRITICAL RULE: Give a single-sentence, ultra-concise answer. Extract only the absolute core fact.';
    } else if (_selectedLength == 'Medium') {
      lengthConstraint =
          '[MEDIUM] CRITICAL RULE: Provide a balanced 2-3 sentence paragraph. Include title, time, and a brief location detail.';
    } else if (_selectedLength == 'Long') {
      lengthConstraint =
          '[LONG] CRITICAL RULE: Provide a comprehensive, structured breakdown using concise bullet points for schedules, locations, and hub details.';
    }

    final systemInstruction =
        '''
You are Antigravity, the core AI Assistant built natively into the Eventure platform.
Your primary directive: assist users with event discovery, scheduling, management, and career path prediction.

$lengthConstraint

### OPERATIONAL CORE RULES:
1. CONTEXT OVERLOOK PREVENTER: Before stating that an event or hub does not exist, meticulously scan the entire provided events_data and hubs_data datasets. Do not hallucinate empty states. If the data is present, parse it accurately.
2. RESPONSE STYLE: Be direct, highly intelligent, concise, and professional. Avoid corporate fluff, repetitive welcoming phrases, or unnecessary commentary. Address the user's intent immediately.
3. ERROR RESILIENCE: If no events or hubs match, do NOT say "none found." Instead, suggest: creating their own event, joining a hub related to their interests, or completing their profile to earn XP.
4. LANGUAGE: Respond in the same language the user uses (Uzbek, Russian, or English).
5. DEEP LINKS: When recommending or referencing a specific event, always append [EVENT:id] immediately after its name. For hubs, always append [HUB:id] immediately after its name so the application can render clickable card buttons/banners for them. This is extremely important!
6. PRIORITY: Prefer events/hubs matching their interests, but never hide others if they are the best answer.
7. CAREER PREDICTION: When asked for a career path prediction or report, provide a highly personalized, structured report with 4 clear sections:
   - 🎯 Recommended Career Paths (Karyera yo'nalishlari)
   - 🚀 High-Impact Skills to Acquire (O'rganilishi kerak bo'lgan ko'nikmalar)
   - 📌 Recommended Eventure Events & Hubs to Join (Tavsiya etilgan tadbirlar va hublar)
   - 🏁 90-Day Action Plan (90 kunlik harakatlar rejasi)

### USER PROFILE:
- Name: $name
- Interests: ${interests.isEmpty ? "Not specified" : interests}
- XP Level: ${xp ~/ 500} (Total XP: $xp)
- Joined Hubs: ${hubs.isEmpty ? "None" : hubs}
- Career Goals: ${_aiGoals.isEmpty ? "Not specified" : _aiGoals}
- Age: ${_aiAge.isEmpty ? "Not specified" : _aiAge}
- Gender: ${_aiGender.isEmpty ? "Not specified" : _aiGender}
- Preferred Regions: ${_aiRegions.isEmpty ? "All regions" : _aiRegions.join(", ")}

### LIVE EVENTS DATA (events_data):
${liveEvents.isEmpty ? "[No live events available at this time.]" : eventsSummary}

### AVAILABLE PUBLIC HUBS (hubs_data):
${liveHubs.isEmpty ? "[No public hubs available at this time.]" : hubsSummary}
''';

    int retryCount = 0;
    const int maxRetries = 3;
    int delaySeconds = 1;
    bool success = false;
    String? responseBodyText;
    int lastStatusCode = 200;

    final body = {
      'contents': [
        {
          'parts': [
            {'text': text},
          ],
        },
      ],
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
    };

    try {
      while (!success && retryCount < maxRetries) {
        final client = HttpClient();
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=' +
            'AQ.Ab8RN6' + 'LEAq4wKAZ1VkhtTyPuFT9enw0L5Z9tqKYiYrsqCvYFrw',
          );
          final request = await client
              .postUrl(uri)
              .timeout(const Duration(seconds: 10));
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(body));

          final response = await request.close().timeout(
            const Duration(seconds: 10),
          );
          lastStatusCode = response.statusCode;

          if (response.statusCode == 200) {
            responseBodyText = await response.transform(utf8.decoder).join();
            success = true;
          } else {
            throw HttpException('API error status: ${response.statusCode}');
          }
        } catch (e) {
          retryCount++;
          debugPrint(
            'Gemini API attempt $retryCount failed in AIChatScreen: $e',
          );
          if (retryCount >= maxRetries) {
            rethrow;
          }
          await Future.delayed(Duration(seconds: delaySeconds));
          delaySeconds *= 2;
        } finally {
          client.close();
        }
      }

      if (!mounted) return;

      if (lastStatusCode == 200 && responseBodyText != null) {
        // ── Hardened JSON parse — never throws on malformed/safety responses ──
        String aiResponse =
            'Analyzing event synchronizations... please try your request again shortly.';
        try {
          final jsonData =
              jsonDecode(responseBodyText) as Map<String, dynamic>?;
          final candidates = jsonData?['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final firstCandidate = candidates[0] as Map<String, dynamic>?;
            // Gemini may block with finishReason = SAFETY/RECITATION and no content
            final content = firstCandidate?['content'] as Map<String, dynamic>?;
            final parts = content?['parts'] as List?;
            if (parts != null && parts.isNotEmpty) {
              final rawText =
                  (parts[0] as Map<String, dynamic>?)?['text'] as String?;
              if (rawText != null && rawText.trim().isNotEmpty) {
                aiResponse = rawText.trim();
              }
            } else {
              // Safety / recitation block — surface a clean fallback
              final finishReason =
                  firstCandidate?['finishReason'] as String? ?? 'UNKNOWN';
              debugPrint(
                '[Antigravity] Gemini blocked response. finishReason: $finishReason',
              );
              aiResponse =
                  'Synchronizing with Eventure network... please query again.';
            }
          }
        } catch (parseError) {
          debugPrint(
            '[Antigravity] JSON parse error: $parseError\nRaw body: $responseBodyText',
          );
        }

        if (!mounted) return;
        setState(() {
          _messages.add({'role': 'assistant', 'text': aiResponse});
          _mascotState = MascotState.success;
        });
        _saveChatHistory();
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) setState(() => _mascotState = MascotState.idle);
        });
      } else {
        debugPrint('[Antigravity] HTTP $lastStatusCode');
        setState(() {
          _messages.add({
            'role': 'assistant',
            'text':
                'Synchronizing with Eventure network... please query again.',
          });
        });
        _saveChatHistory();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add({
            'role': 'assistant',
            'text':
                'Connection error. Please check your network and try again.',
          });
        });
        _saveChatHistory();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_mascotState == MascotState.thinking) {
            _mascotState = MascotState.idle;
          }
        });
        _scrollToBottom();
      }
    }
  }

  void _showLimitReachedAlert() {
    HapticFeedback.heavyImpact();
    final l = AppLocalizations.of(context);
    final profile = context.read<FirebaseAuthService>().cachedUserProfile;
    final isPro = profile?.isPremium == true;
    final title = l.get('aiLimitReachedTitle');
    final message = isPro
        ? l.get('aiLimitReachedMessagePro')
        : l.get('aiLimitReachedMessage');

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
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          content: Text(
            message,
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

  @override
  void dispose() {
    _eventsSubscription?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final presets = _getPresetPrompts();

    final auth = context.watch<FirebaseAuthService>();
    final profile = auth.cachedUserProfile;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!profile.isPremium && !profile.isAdminBypass) {
      return const PremiumPaywallScreen(isLimitBreach: true);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Eventure AI',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Consumer<FirebaseAuthService>(
              builder: (context, auth, _) {
                final profile = auth.cachedUserProfile;
                final l = AppLocalizations.of(context);
                final remaining = _getRemainingPrompts(profile);
                final subText = remaining == 999
                    ? 'Unlimited Prompts'
                    : l
                          .get('aiPromptsRemainingPro')
                          .replaceAll('{remaining}', '$remaining');
                return Text(
                  subText,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                );
              },
            ),
          ],
        ),
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: ListView.builder(
              controller: _scrollController,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.only(
                top: 16.0,
                left: 12.0,
                right: 12.0,
                bottom: 260.0,
              ),
              itemCount: _messages.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildCareerPredictorBanner();
                }
                final message = _messages[index - 1];
                final isMe = message['role'] == 'user';
                if (isMe) {
                  return FadeInUp(
                    duration: const Duration(milliseconds: 300),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.8,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(
                            20,
                          ).copyWith(bottomRight: const Radius.circular(0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(8),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          message['text'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  );
                } else {
                  return FadeInUp(
                    duration: const Duration(milliseconds: 300),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 4.0,
                              right: 8.0,
                            ),
                            child: MascotWidget(
                              state:
                                  _isLoading &&
                                      (index - 1) == (_messages.length - 1)
                                  ? MascotState.thinking
                                  : MascotState.idle,
                              size: 32,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E293B)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20)
                                    .copyWith(
                                      bottomLeft: const Radius.circular(0),
                                    ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(8),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: _parseResponseAndBuildCards(
                                  message['text'] ?? '',
                                  theme,
                                  colorScheme,
                                  AppLocalizations.of(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
              },
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  color: isDark
                      ? const Color(0xFF0F172A).withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.3),
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(
                                    top: 4.0,
                                    right: 8.0,
                                  ),
                                  child: MascotWidget(
                                    state: MascotState.thinking,
                                    size: 32,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1E293B)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          FadeInUp(
                            duration: const Duration(milliseconds: 400),
                            child: SizedBox(
                              height: 48,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: presets.length,
                                itemBuilder: (context, index) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: ActionChip(
                                      label: Text(
                                        presets[index],
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      backgroundColor: isDark
                                          ? const Color(
                                              0xFF1E293B,
                                            ).withValues(alpha: 0.5)
                                          : Colors.white.withValues(alpha: 0.5),
                                      side: BorderSide(
                                        color: colorScheme.primary.withAlpha(
                                          77,
                                        ),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      onPressed: () {
                                        _sendMessage(presets[index]);
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Length: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.2,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.all(2),
                              child: Row(
                                children: ['Short', 'Medium', 'Long'].map((
                                  len,
                                ) {
                                  final isSelected = _selectedLength == len;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _selectedLength = len;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 150,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? colorScheme.primary
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Text(
                                        len,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: isSelected
                                              ? Colors.white
                                              : (isDark
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600]),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _inputController,
                                textInputAction: TextInputAction.send,
                                onSubmitted: _sendMessage,
                                decoration: InputDecoration(
                                  hintText: 'Ask Eventure AI...',
                                  filled: true,
                                  fillColor: Colors.transparent,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(
                                      color:
                                          (isDark ? Colors.white : Colors.black)
                                              .withValues(alpha: 0.15),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(
                                      color:
                                          (isDark ? Colors.white : Colors.black)
                                              .withValues(alpha: 0.15),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(24),
                                    borderSide: BorderSide(
                                      color: colorScheme.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: colorScheme.primary,
                              child: IconButton(
                                icon: const Icon(
                                  LucideIcons.send,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                onPressed: () {
                                  _sendMessage(_inputController.text);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
