import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';

class InterestsOnboardingScreen extends StatefulWidget {
  const InterestsOnboardingScreen({super.key});

  @override
  State<InterestsOnboardingScreen> createState() => _InterestsOnboardingScreenState();
}

class _InterestsOnboardingScreenState extends State<InterestsOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;

  // Step 1: Status & Bio
  String _selectedStatus = '';
  final _bioController = TextEditingController();

  // Step 2: Interests
  final List<String> _universalInterests = [
    'IT & Technology',
    'Business & Startups',
    'Sport & Health',
    'Art & Culture',
    'Education & Science',
    'Volunteering & Community',
    'Entertainment & Media',
  ];
  final Set<String> _selectedInterests = {};

  // Step 3: Social Links
  final _linkedInController = TextEditingController();
  final _gitHubController = TextEditingController();
  final _telegramController = TextEditingController();
  final _telegramChannelController = TextEditingController();
  final _instagramController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _linkedInController.addListener(() => setState(() {}));
    _telegramController.addListener(() => setState(() {}));
    _telegramChannelController.addListener(() => setState(() {}));
    _instagramController.addListener(() => setState(() {}));
  }

  String _normalizeSocialUsername(String value) {
    String text = value.trim();
    if (text.isEmpty) return '';
    if (text.contains('?')) {
      text = text.split('?')[0];
    }
    text = text.replaceAll(RegExp(r'^(https?:\/\/)?(www\.)?(instagram\.com|t\.me|telegram\.dog)\/'), '');
    if (text.startsWith('@')) {
      text = text.substring(1);
    }
    while (text.endsWith('/')) {
      text = text.substring(0, text.length - 1);
    }
    return text;
  }


  @override
  void dispose() {
    _pageController.dispose();
    _bioController.dispose();
    _linkedInController.dispose();
    _gitHubController.dispose();
    _telegramController.dispose();
    _telegramChannelController.dispose();
    _instagramController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_selectedStatus.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('selectStatusPlease'))));
        return;
      }
    } else if (_currentStep == 1) {
      if (_selectedInterests.length < 3) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('select3InterestsPlease'))));
        return;
      }
    }

    if (_currentStep < 2) {
      HapticFeedback.lightImpact();
      setState(() => _currentStep++);
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    final linkedInVal = _linkedInController.text.trim();
    if (linkedInVal.isNotEmpty) {
      final regExp = RegExp(r'^https:\/\/(www\.)?linkedin\.com\/in\/[A-Za-z0-9_-]+\/?$');
      if (!regExp.hasMatch(linkedInVal)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('invalidLinkedIn'))));
        return;
      }
    }

    final gitHubVal = _gitHubController.text.trim();
    if (gitHubVal.isNotEmpty) {
      final regExp = RegExp(r'^https:\/\/(www\.)?github\.com\/[A-Za-z0-9_-]+\/?$');
      if (!regExp.hasMatch(gitHubVal)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('invalidGitHub'))));
        return;
      }
    }

    final telegramVal = _telegramController.text.trim();
    if (telegramVal.isNotEmpty) {
      final normalized = _normalizeSocialUsername(telegramVal);
      final regExp = RegExp(r'^[A-Za-z0-9_.]+$');
      if (!regExp.hasMatch(normalized)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('invalidTelegram'))));
        return;
      }
    }

    final instagramVal = _instagramController.text.trim();
    if (instagramVal.isNotEmpty) {
      final normalized = _normalizeSocialUsername(instagramVal);
      final regExp = RegExp(r'^[A-Za-z0-9_.]+$');
      if (!regExp.hasMatch(normalized)) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).get('invalidInstagram'))));
        return;
      }
    }

    setState(() => _isLoading = true);
    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    final uid = authService.currentUser?.uid;

    if (uid != null) {
      final cleanTelegram = _normalizeSocialUsername(_telegramController.text);
      final cleanTelegramChannel = _normalizeSocialUsername(_telegramChannelController.text);
      final cleanInstagram = _normalizeSocialUsername(_instagramController.text);
      final cleanLinkedIn = linkedInVal;

      int bonusXp = 20; // Mandatory +20 for completion
      if (_bioController.text.isNotEmpty) bonusXp += 10;
      if (cleanLinkedIn.isNotEmpty) bonusXp += 10;
      if (_gitHubController.text.isNotEmpty) bonusXp += 10;
      if (cleanTelegram.isNotEmpty) bonusXp += 10;
      if (cleanTelegramChannel.isNotEmpty) bonusXp += 10;
      if (cleanInstagram.isNotEmpty) bonusXp += 10;

      await authService.updateOnboardingData(
        uid: uid,
        interests: _selectedInterests.toList(),
        bonusXp: bonusXp,
        bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
        status: _selectedStatus,
        linkedIn: cleanLinkedIn.isEmpty ? null : cleanLinkedIn,
        gitHub: _gitHubController.text.trim().isEmpty ? null : _gitHubController.text.trim(),
        telegram: cleanTelegram.isEmpty ? null : cleanTelegram,
        telegramChannel: cleanTelegramChannel.isEmpty ? null : cleanTelegramChannel,
        instagram: cleanInstagram.isEmpty ? null : cleanInstagram,
      );
    }

    if (mounted) {
      setState(() => _isLoading = false);
      context.go('/explore');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    final bool isDark = theme.brightness == Brightness.dark;
    final navColor = isDark ? const Color(0xFF0A192F) : colorScheme.surface;
    final contentColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: navColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: FadeInUp(
                duration: const Duration(milliseconds: 300),
                child: Row(
                  children: [
                    Text(l.get('stepXof3').replaceAll('{0}', '${_currentStep + 1}'), style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Row(
                        children: List.generate(3, (index) => Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 4,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: index <= _currentStep ? colorScheme.secondary : colorScheme.secondary.withAlpha(40),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        )),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildBioStep(theme, l, contentColor),
                  _buildInterestsStep(theme, l, contentColor),
                  _buildSocialStep(theme, l, contentColor),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _nextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.secondary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentStep == 2 ? 'Finish Setup' : 'Continue',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            _currentStep == 2 ? LucideIcons.checkCircle : LucideIcons.arrowRight, 
                            color: Colors.white
                          ),
                        ],
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBioStep(ThemeData theme, AppLocalizations l, Color contentColor) {
    final statusOptions = [l.get('student'), l.get('designer'), l.get('developer'), l.get('other')];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: FadeInRight(
        duration: const Duration(milliseconds: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(l.get('whatDoYouDo'), style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: contentColor)),
            const SizedBox(height: 8),
            Text(l.get('tellUsAboutYourself'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
            const SizedBox(height: 32),

            Wrap(
              spacing: 12, runSpacing: 12,
              children: statusOptions.map((status) {
                final isSelected = _selectedStatus == status;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() => _selectedStatus = status);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.colorScheme.secondary : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? theme.colorScheme.secondary : Colors.grey.shade600),
                    ),
                    child: Text(
                      status, 
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        color: isSelected ? Colors.white : Colors.grey.shade400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),

            Text(AppLocalizations.of(context).get('shortBio'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _bioController,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: l.get('bioHint'),
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterestsStep(ThemeData theme, AppLocalizations l, Color contentColor) {
    // Map the string to its translation keys if they exist, or fallback
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: FadeInRight(
        duration: const Duration(milliseconds: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context).get('whatArePassions'), style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: contentColor)),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context).get('select3ToPersonalize'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
            const SizedBox(height: 32),
            Wrap(
              spacing: 12, runSpacing: 12,
              children: _universalInterests.map((interest) {
                final displayInterest = l.getCategoryName(interest);
                final isSelected = _selectedInterests.contains(interest); // Store original key
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      isSelected ? _selectedInterests.remove(interest) : _selectedInterests.add(interest);
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.colorScheme.secondary : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? theme.colorScheme.secondary : Colors.grey.shade600),
                    ),
                    child: Text(
                      displayInterest, 
                      style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16,
                        color: isSelected ? Colors.white : Colors.grey.shade400,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialStep(ThemeData theme, AppLocalizations l, Color contentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: FadeInRight(
        duration: const Duration(milliseconds: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
             Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(AppLocalizations.of(context).get('socialLinksTitle'), style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: contentColor))),
                TextButton(onPressed: _completeOnboarding, child: Text(l.get('skip'), style: TextStyle(color: Colors.grey.shade500))),
              ],
            ),
            const SizedBox(height: 8),
            Text(AppLocalizations.of(context).get('socialLinksDesc'), style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
            const SizedBox(height: 32),

            Text(l.get('linkedInField'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _linkedInController,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: 'https://www.linkedin.com/in/username',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                prefixIcon: Icon(LucideIcons.linkedin, color: Colors.blue.shade400),
                helperText: 'Iltimos, to‘liq LinkedIn havolasini kiriting',
                helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                suffixText: l.get('optional'),
                suffixStyle: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            Text(l.get('gitHubField'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _gitHubController,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: 'https://github.com/username',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                prefixIcon: const Icon(LucideIcons.github, color: Colors.purple),
                helperText: 'Iltimos, to‘liq GitHub havolasini kiriting',
                helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                suffixText: l.get('optional'),
                suffixStyle: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            Text(l.get('telegramField'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _telegramController,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: '@username yoki https://t.me/username',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                prefixIcon: Icon(LucideIcons.send, color: Colors.blue.shade300),
                helperText: _telegramController.text.trim().isEmpty
                    ? 'Telegram havolasi yoki username'
                    : 'Saqlanadi: @${_normalizeSocialUsername(_telegramController.text)}',
                helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                suffixText: l.get('optional'),
                suffixStyle: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            Text(l.get('telegramChannelField'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _telegramChannelController,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: '@channelname yoki https://t.me/channelname',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                prefixIcon: Icon(LucideIcons.megaphone, color: Colors.blue.shade400),
                helperText: _telegramChannelController.text.trim().isEmpty
                    ? 'Telegram kanalingiz havolasi yoki taxallusi'
                    : 'Saqlanadi: @${_normalizeSocialUsername(_telegramChannelController.text)}',
                helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                suffixText: l.get('optional'),
                suffixStyle: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),

            Text(l.get('instagramField'), style: TextStyle(color: contentColor, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _instagramController,
              style: TextStyle(color: contentColor),
              decoration: InputDecoration(
                hintText: '@username yoki https://instagram.com/username',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                filled: true, fillColor: theme.colorScheme.primary.withAlpha(15),
                prefixIcon: Icon(LucideIcons.instagram, color: Colors.pink.shade400),
                helperText: _instagramController.text.trim().isEmpty
                    ? 'Instagram havolasi yoki username'
                    : 'Saqlanadi: @${_normalizeSocialUsername(_instagramController.text)}',
                helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                suffixText: l.get('optional'),
                suffixStyle: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
