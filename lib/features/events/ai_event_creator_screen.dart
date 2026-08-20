import 'package:eventure/core/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/services/ai_event_creator_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/services/firestore_service.dart';

class AIEventCreatorScreen extends StatefulWidget {
  const AIEventCreatorScreen({super.key});

  @override
  State<AIEventCreatorScreen> createState() => _AIEventCreatorScreenState();
}

class _AIEventCreatorScreenState extends State<AIEventCreatorScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _promptController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isListening = false;
  bool _isSpeechAvailable = false;
  bool _isGenerating = false;
  String _currentStepText = '';

  EventDraftData? _generatedDraft;
  bool _isPublishing = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.22).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _initSpeech();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      bool available = await _speech.initialize(
        onError: (error) {
          debugPrint('Speech error: ${error.errorMsg}');
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (status) {
          debugPrint('Speech status: $status');
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
      if (mounted) {
        setState(() {
          _isSpeechAvailable = available;
        });
      }
    } catch (e) {
      debugPrint('Speech init catch: $e');
      if (mounted) setState(() => _isSpeechAvailable = false);
    }
  }

  void _toggleListening() async {
    HapticFeedback.mediumImpact();
    
    // Get language code synchronously before any await
    final lang = Localizations.localeOf(context).languageCode;
    String localeId = lang == 'uz' ? 'uz-UZ' : (lang == 'ru' ? 'ru-RU' : 'en-US');

    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
    } else {
      if (!_isSpeechAvailable) {
        await _initSpeech();
      }
      if (_isSpeechAvailable) {
        if (mounted) setState(() => _isListening = true);
        
        await _speech.listen(
          listenOptions: stt.SpeechListenOptions(
            listenFor: const Duration(seconds: 30),
            pauseFor: const Duration(seconds: 5),
            partialResults: true,
            localeId: localeId,
          ),
          onResult: (result) {
            if (mounted) {
              setState(() {
                _promptController.text = result.recognizedWords;
              });
            }
          },
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Ovozli tanib olish qo'llab-quvvatlanmadi yoki ruxsat yo'q. Matn kiriting.")),
          );
        }
      }
    }
  }

  Future<void> _generateEvent() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).get('aiEventEmptyPrompt'))),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();

    setState(() {
      _isGenerating = true;
      _currentStepText = AppLocalizations.of(context).get('aiEventAnalyzing');
    });

    try {
      final lang = Localizations.localeOf(context).languageCode;
      
      await Future.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _currentStepText = AppLocalizations.of(context).get('aiEventStructuring'));

      final draft = await AIEventCreatorService.createEventFromPrompt(
        prompt: prompt,
        currentLanguageCode: lang,
      );

      if (mounted) {
        setState(() {
          _generatedDraft = draft;
          _isGenerating = false;
        });
        HapticFeedback.lightImpact();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _publishEventDirectly() async {
    if (_generatedDraft == null) return;
    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    final firestoreService = Provider.of<FirestoreService>(context, listen: false);
    final currentUser = authService.cachedUserProfile;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).get('loginToPublish'))),
      );
      return;
    }

    setState(() => _isPublishing = true);
    HapticFeedback.mediumImpact();

    try {
      final newEventId = DateTime.now().millisecondsSinceEpoch.toString();
      final event = _generatedDraft!.toEvent(
        id: newEventId,
        organizerId: currentUser.uid,
        organizerName: currentUser.fullName.isNotEmpty ? currentUser.fullName : 'Organizer',
      );

      await firestoreService.createEvent(event);

      if (mounted) {
        setState(() => _isPublishing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).get('eventPublishedAI'))),
        );
        context.go('/event-detail/$newEventId');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${AppLocalizations.of(context).get('publishError')}$e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.sparkles, color: Colors.amber, size: 22),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).get('aiEventCreator'),
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.helpCircle, size: 20),
            onPressed: () => _showAiTipsDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 1. AI Onboarding Speech Prompt Card ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF1E1B4B), const Color(0xFF311B92)]
                      : [const Color(0xFFEEF2FF), const Color(0xFFE0E7FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(LucideIcons.sparkles, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).get('aiEventAssistant'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppLocalizations.of(context).get('aiEventDesc'),
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white70 : const Color(0xFF4338CA),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 2. Voice Mic Orb / Input Area ──
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _toggleListening,
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _isListening ? _pulseAnimation.value : 1.0,
                          child: Container(
                            width: 86,
                            height: 86,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: _isListening
                                    ? [Colors.redAccent, Colors.orangeAccent]
                                    : [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (_isListening ? Colors.redAccent : const Color(0xFF6366F1)).withValues(alpha: 0.4),
                                  blurRadius: 20,
                                  spreadRadius: _isListening ? 6 : 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isListening ? LucideIcons.micOff : LucideIcons.mic,
                              color: Colors.white,
                              size: 38,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isListening
                        ? "Tinglanmoqda... (Gapiring)"
                        : "Ovoz bilan aytish uchun bosing",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _isListening ? Colors.redAccent : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── 3. Prompt TextField & Quick Presets ──
            TextField(
              controller: _promptController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Masalan: Kelasi juma soat 18:00 da Toshkentda bepul AI Startup Meetup o'tkazamiz...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                filled: true,
                fillColor: isDark ? const Color(0xFF1E2030) : Colors.white,
                suffixIcon: IconButton(
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => _promptController.clear(),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Quick Prompt Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPresetChip("AI & Tech Meetup", LucideIcons.rocket),
                  _buildPresetChip("Startup Pitch Night", LucideIcons.briefcase),
                  _buildPresetChip("Dizayn Vorkshop", LucideIcons.palette),
                  _buildPresetChip("Bepul Online Vebinar", LucideIcons.globe),
                  _buildPresetChip("Yoshlar Sport Turniri", LucideIcons.trophy),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Generate Button
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generateEvent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
                icon: _isGenerating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(LucideIcons.sparkles, size: 20),
                label: Text(
                  _isGenerating ? _currentStepText : AppLocalizations.of(context).get('createWithAI'),
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // ── 4. Generated Interactive Draft Card ──
            if (_generatedDraft != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context).get('generatedEventDraft'),
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _generatedDraft!.posterUrl = AIEventCreatorService.selectPosterUrl(_generatedDraft!.category, _generatedDraft!.eventType);
                      });
                    },
                    icon: const Icon(LucideIcons.refreshCw, size: 14),
                    label: Text(AppLocalizations.of(context).get('posterImage')),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _buildInteractiveDraftCard(isDark, primaryColor),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPresetChip(String label, IconData iconData) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: ActionChip(
        avatar: Icon(iconData, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        onPressed: () {
          _promptController.text = label;
          _generateEvent();
        },
      ),
    );
  }

  Widget _buildInteractiveDraftCard(bool isDark, Color primaryColor) {
    final draft = _generatedDraft!;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF12131C) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Poster Banner Preview
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: draft.posterUrl,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(color: Colors.grey.shade300),
                  errorWidget: (context, url, err) => Container(color: Colors.grey.shade400, child: const Icon(LucideIcons.image)),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      draft.category,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Title (Editable)
          TextFormField(
            initialValue: draft.title,
            style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).get('eventNameLabel'),
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (val) => draft.title = val,
          ),
          const SizedBox(height: 14),

          // Format & Price Badges
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: draft.isOnline ? Colors.blue.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(draft.isOnline ? LucideIcons.laptop : LucideIcons.mapPin, size: 16, color: draft.isOnline ? Colors.blue : Colors.green),
                      const SizedBox(width: 6),
                      Text(
                        draft.isOnline ? AppLocalizations.of(context).get('online') : AppLocalizations.of(context).get('offline'),
                        style: TextStyle(fontWeight: FontWeight.bold, color: draft.isOnline ? Colors.blue : Colors.green),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.ticket, size: 16, color: Colors.amber),
                      const SizedBox(width: 6),
                      Text(
                        draft.price == 0 ? AppLocalizations.of(context).get('free') : "${draft.price.toStringAsFixed(0)} so'm",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Location
          TextFormField(
            initialValue: draft.location,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).get('addressOrLink'),
              prefixIcon: const Icon(LucideIcons.mapPin, size: 18),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (val) => draft.location = val,
          ),
          const SizedBox(height: 14),

          // Date & Time
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E2030) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.calendar, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  DateFormat('dd MMMM yyyy, HH:mm').format(draft.startDate),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Description
          TextFormField(
            initialValue: draft.description,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).get('eventDetails'),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (val) => draft.description = val,
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.push('/create-event', extra: draft);
                  },
                  icon: const Icon(LucideIcons.edit3, size: 16),
                  label: Text(AppLocalizations.of(context).get('editInForm')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isPublishing ? null : _publishEventDirectly,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  icon: _isPublishing
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(LucideIcons.checkCircle2, size: 16),
                  label: Text(AppLocalizations.of(context).get('publishBtn')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAiTipsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(LucideIcons.bot, color: Colors.blueAccent, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(AppLocalizations.of(context).get('howToUseAIAssistant'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          ],
        ),
        content: const Text(
          "Eventure AI sizga tadbirni tez va oson yaratishda yordam beradi. "
          "Ovozli tugmani bosib yoki matn kiritib tadbir nomini, sanasini, "
          "manzilini yoki online ekanligini aytsangiz, tizim avtomatik barcha qatorlarni to'ldiradi.\n\n"
          "Maslahat:\n"
          "Batafsilroq gapirsangiz (masalan: 'Ertaga soat 14:00 da IT Parkda Dasturlash bo'yicha bepul meetup'), "
          "AI yanada aniq va chiroyli ma'lumotlarni shakllantirib beradi.",
          style: TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppLocalizations.of(context).get('gotItBtn'))),
        ],
      ),
    );
  }
}
