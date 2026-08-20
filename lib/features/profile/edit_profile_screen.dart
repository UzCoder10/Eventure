import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/services.dart';
import '../../core/models/user_model.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _bioController;
  late TextEditingController _nameController;
  late TextEditingController _linkedInController;
  late TextEditingController _gitHubController;
  late TextEditingController _telegramController;
  late TextEditingController _telegramChannelController;
  late TextEditingController _instagramController;
  final List<String> _availableSkills = ['C++', 'Python', 'Flutter', 'Public Speaking', 'Marketing', 'UI/UX Design', 'Project Management'];
  late List<String> _selectedSkills;
  
  File? _imageFile;
  bool _isUploading = false;

  // Premium Achievements Portfolio
  late TextEditingController _activeStatusController;
  late TextEditingController _achievementDescriptionController;
  List<dynamic> _achievementImages = [];

  String? validateLinkedIn(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final regExp = RegExp(r'^https:\/\/(www\.)?linkedin\.com\/in\/[A-Za-z0-9_-]+\/?$');
    if (!regExp.hasMatch(value)) {
      return 'Iltimos, to‘liq LinkedIn havolasini kiriting (Masalan: https://www.linkedin.com/in/username)';
    }
    return null;
  }

  String? validateGitHub(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final regExp = RegExp(r'^https:\/\/(www\.)?github\.com\/[A-Za-z0-9_-]+\/?$');
    if (!regExp.hasMatch(value)) {
      return 'Iltimos, to‘liq GitHub havolasini kiriting (Masalan: https://github.com/username)';
    }
    return null;
  }

  String? validateSocial(String? value, String platform) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = _normalizeSocialUsername(value);
    final regExp = RegExp(r'^[A-Za-z0-9_.]+$');
    if (!regExp.hasMatch(normalized)) {
      return 'Noto‘g‘ri format. (Masalan: @username yoki https://$platform/username)';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _bioController = TextEditingController(text: widget.user.bio);
    _nameController = TextEditingController(text: widget.user.fullName);
    _linkedInController = TextEditingController(text: widget.user.linkedIn);
    _gitHubController = TextEditingController(text: widget.user.gitHub);
    _telegramController = TextEditingController(text: widget.user.telegram);
    _telegramChannelController = TextEditingController(text: widget.user.telegramChannel);
    _instagramController = TextEditingController(text: widget.user.instagram);
    _selectedSkills = List.from(widget.user.topSkills);
    _activeStatusController = TextEditingController(text: widget.user.activeStatus);
    _achievementDescriptionController = TextEditingController(text: widget.user.achievementDescription);
    _achievementImages = List.from(widget.user.achievementImages);

    _linkedInController.addListener(() => setState(() {}));
    _telegramController.addListener(() => setState(() {}));
    _telegramChannelController.addListener(() => setState(() {}));
    _instagramController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _bioController.dispose();
    _nameController.dispose();
    _linkedInController.dispose();
    _gitHubController.dispose();
    _telegramController.dispose();
    _telegramChannelController.dispose();
    _instagramController.dispose();
    _activeStatusController.dispose();
    _achievementDescriptionController.dispose();
    super.dispose();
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


  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _imageFile = File(pickedFile.path));
    }
  }

  Future<String?> _uploadImage() async {
    if (_imageFile == null) return null;
    final fileName = '${widget.user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = FirebaseStorage.instance.refFromURL('gs://eventure-uz').child('profile_images').child(fileName);
    await ref.putFile(_imageFile!);
    return await ref.getDownloadURL();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<FirebaseAuthService>();
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    setState(() => _isUploading = true);
    try {
      String? imageUrl = widget.user.profileImageUrl;
      if (_imageFile != null) {
        if (widget.user.profileImageUrl.isNotEmpty && widget.user.profileImageUrl.contains('firebasestorage.googleapis.com')) {
          try {
            String oldCleanUrl = widget.user.profileImageUrl;
            if (oldCleanUrl.contains('?t=')) {
              oldCleanUrl = oldCleanUrl.split('?t=')[0];
            }
            if (oldCleanUrl.contains('&t=')) {
              oldCleanUrl = oldCleanUrl.split('&t=')[0];
            }
            await FirebaseStorage.instance.refFromURL(oldCleanUrl).delete();
            debugPrint('Successfully deleted old profile image from storage.');
          } catch (e) {
            debugPrint('Failed to delete old profile image: $e');
          }
        }
        final uploadedUrl = await _uploadImage();
        if (uploadedUrl != null) {
          final separator = uploadedUrl.contains('?') ? '&' : '?';
          imageUrl = "$uploadedUrl${separator}t=${DateTime.now().millisecondsSinceEpoch}";
        }
      }

      final cleanTelegram = _normalizeSocialUsername(_telegramController.text);
      final cleanTelegramChannel = _normalizeSocialUsername(_telegramChannelController.text);
      final cleanInstagram = _normalizeSocialUsername(_instagramController.text);
      final cleanLinkedIn = _linkedInController.text.trim();

      // Upload newly picked achievement images
      final List<String> finalAchievementUrls = [];
      for (final asset in _achievementImages) {
        if (asset is File) {
          final fileName = '${widget.user.uid}_achievement_${DateTime.now().millisecondsSinceEpoch}_${_achievementImages.indexOf(asset)}.jpg';
          final ref = FirebaseStorage.instance.refFromURL('gs://eventure-uz').child('achievement_images').child(fileName);
          await ref.putFile(asset);
          final downloadUrl = await ref.getDownloadURL();
          finalAchievementUrls.add(downloadUrl);
        } else if (asset is String) {
          finalAchievementUrls.add(asset);
        }
      }

      final name = _nameController.text.trim();
      final bio = _bioController.text.trim();
      final hasImg = imageUrl.isNotEmpty;
      final hasSkills = _selectedSkills.isNotEmpty;
      final hasLinkedIn = cleanLinkedIn.isNotEmpty;
      final hasGitHub = _gitHubController.text.trim().isNotEmpty;
      final hasTelegram = cleanTelegram.isNotEmpty;
      final hasInstagram = cleanInstagram.isNotEmpty;
      
      final isProfileComplete = name.isNotEmpty && bio.isNotEmpty && hasImg && (hasSkills || hasLinkedIn || hasGitHub || hasTelegram || hasInstagram);
      final userMap = widget.user.toMap();

      final Map<String, dynamic> updatedData = {
        'fullName': name,
        'bio': bio,
        'linkedIn': cleanLinkedIn,
        'gitHub': _gitHubController.text.trim(),
        'telegram': cleanTelegram,
        'telegramChannel': cleanTelegramChannel,
        'instagram': cleanInstagram,
        'topSkills': _selectedSkills,
        'profileImageUrl': imageUrl,
        'activeStatus': _activeStatusController.text.trim(),
        'achievementDescription': _achievementDescriptionController.text.trim(),
        'achievementImages': finalAchievementUrls,
      };

      await firestoreService.updateProfile(widget.user.uid, updatedData);

      int expBonus = 0;
      if (isProfileComplete) {
        expBonus = await firestoreService.awardProfileCompleteXp(widget.user.uid);
      }

      // Fetch fresh profile to ensure local cache is fully in sync
      final freshProfile = await firestoreService.getUserProfile(widget.user.uid);
      
      if (!mounted) return;
      if (freshProfile != null) {
        authService.updateCachedUserProfile(freshProfile);
      } else {
        // Fallback local update if fresh fetch fails
        final Map<String, dynamic> localUserData = {
          ...userMap,
          ...updatedData,
        };
        if (expBonus > 0) {
          localUserData['profileCompletedXP'] = true;
          localUserData['hasEarnedProfileXp'] = true;
          localUserData['totalExpPoints'] = (userMap['totalExpPoints'] ?? 0) + expBonus;
        }
        final updatedUser = UserModel.fromMap(localUserData, widget.user.uid);
        authService.updateCachedUserProfile(updatedUser);
      }

      setState(() => _isUploading = false);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        HapticFeedback.lightImpact();
        navigator.pop(true);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploading = false);
      scaffoldMessenger.showSnackBar(SnackBar(content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l = AppLocalizations.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).get('editProfile')), elevation: 0),
      body: _isUploading 
        ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context).get('savingProfile'), style: TextStyle(color: Colors.grey.shade500)),
          ]))
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
              FadeInDown(
                child: Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: theme.colorScheme.primary.withAlpha(30),
                        backgroundImage: _imageFile != null 
                          ? FileImage(_imageFile!) as ImageProvider 
                          : (widget.user.profileImageUrl.isNotEmpty ? CachedNetworkImageProvider(parseStorageUrl(widget.user.profileImageUrl)) : null),
                        child: _imageFile == null && widget.user.profileImageUrl.isEmpty
                          ? Icon(LucideIcons.user, size: 40, color: theme.colorScheme.primary)
                          : null,
                      ),
                      Positioned(
                        bottom: 0, right: 0,
                        child: InkWell(
                          onTap: _pickImage,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: theme.colorScheme.secondary,
                            child: const Icon(LucideIcons.camera, size: 16, color: Colors.white),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              FadeInUp(
                delay: const Duration(milliseconds: 100),
                child: _buildTextField('Full Name', _nameController, theme),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                delay: const Duration(milliseconds: 200),
                child: _buildTextField('Bio (e.g. Informatics Olympiad Participant)', _bioController, theme, maxLines: 3),
              ),
              const SizedBox(height: 16),
              FadeInUp(
                delay: const Duration(milliseconds: 300),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).get('socialProfiles'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('linkedInField'),
                      _linkedInController,
                      theme,
                      icon: LucideIcons.linkedin,
                      hintText: 'https://www.linkedin.com/in/username',
                      helperText: 'Iltimos, to‘liq LinkedIn havolasini kiriting',
                      validator: validateLinkedIn,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('gitHubField'),
                      _gitHubController,
                      theme,
                      icon: LucideIcons.github,
                      hintText: 'https://github.com/username',
                      helperText: 'Iltimos, to‘liq GitHub havolasini kiriting',
                      validator: validateGitHub,
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('telegramField'),
                      _telegramController,
                      theme,
                      icon: LucideIcons.send,
                      hintText: '@username yoki https://t.me/username',
                      helperText: _telegramController.text.trim().isEmpty
                          ? 'Telegram havolasi yoki username'
                          : 'Saqlanadi: @${_normalizeSocialUsername(_telegramController.text)}',
                      validator: (val) => validateSocial(val, 't.me'),
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('telegramChannelField'),
                      _telegramChannelController,
                      theme,
                      icon: LucideIcons.megaphone,
                      hintText: '@channelname yoki https://t.me/channelname',
                      helperText: _telegramChannelController.text.trim().isEmpty
                          ? 'Telegram kanalingiz havolasi yoki taxallusi'
                          : 'Saqlanadi: @${_normalizeSocialUsername(_telegramChannelController.text)}',
                      validator: (val) => validateSocial(val, 't.me'),
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('instagramField'),
                      _instagramController,
                      theme,
                      icon: LucideIcons.instagram,
                      hintText: '@username yoki https://instagram.com/username',
                      helperText: _instagramController.text.trim().isEmpty
                          ? 'Instagram havolasi yoki username'
                          : 'Saqlanadi: @${_normalizeSocialUsername(_instagramController.text)}',
                      validator: (val) => validateSocial(val, 'instagram.com'),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              FadeInUp(
                delay: const Duration(milliseconds: 350),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Achievements & Operations Showcase (Premium)',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('whatImWorkingOn'),
                      _activeStatusController,
                      theme,
                      icon: LucideIcons.activity,
                      hintText: 'e.g., Building an innovative automation system',
                      helperText: 'Active Operations Status',
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      l.get('achievements'),
                      _achievementDescriptionController,
                      theme,
                      maxLines: 4,
                      icon: LucideIcons.trophy,
                      hintText: 'Describe your achievements. Markdown is supported (**bold**, *italic*, > quotes).',
                      helperText: 'Rich-Text Achievements Documentation',
                    ),
                    const SizedBox(height: 16),
                    _buildAchievementImagesSection(theme, colorScheme),
                  ],
                ),
              ),
              
              const SizedBox(height: 32),
              FadeInUp(
                delay: const Duration(milliseconds: 400),
                child: Text(AppLocalizations.of(context).get('topSkills'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              FadeInUp(
                delay: const Duration(milliseconds: 500),
                child: Wrap(
                  spacing: 8, runSpacing: 8,
                  children: _availableSkills.map((skill) {
                    final isSelected = _selectedSkills.contains(skill);
                    return ChoiceChip(
                      label: Text(skill),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedSkills.add(skill);
                          } else {
                            _selectedSkills.remove(skill);
                          }
                        });
                      },
                      selectedColor: theme.colorScheme.primary,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white : Colors.black), fontWeight: FontWeight.bold),
                    );
                  }).toList(),
                ),
              ),
              
              const SizedBox(height: 48),
              FadeInUp(
                delay: const Duration(milliseconds: 600),
                child: SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                    ),
                    child: Text(AppLocalizations.of(context).get('saveChanges'), style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildTextField(
    String label, 
    TextEditingController controller, 
    ThemeData theme, {
    int maxLines = 1, 
    IconData? icon,
    String? prefixText,
    String? helperText,
    String? hintText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: theme.colorScheme.primary) : null,
        prefixText: prefixText,
        prefixStyle: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
        helperText: helperText,
        helperStyle: TextStyle(color: Colors.grey.shade500, fontSize: 11),
        hintText: hintText,
        filled: true, 
        fillColor: theme.colorScheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Future<void> _pickAchievementImage() async {
    if (_achievementImages.length >= 6) return;
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (pickedFile != null) {
      setState(() {
        _achievementImages.add(File(pickedFile.path));
      });
    }
  }

  Widget _buildAchievementImagesSection(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Achievements Media Portfolio (Max 6)',
          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 90,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 6,
            itemBuilder: (context, index) {
              final isFilled = index < _achievementImages.length;
              final asset = isFilled ? _achievementImages[index] : null;

              return Container(
                width: 90,
                height: 90,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.withAlpha(50)),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!isFilled)
                      IconButton(
                        icon: Icon(LucideIcons.plus, color: colorScheme.primary),
                        onPressed: _pickAchievementImage,
                      )
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: asset is File
                            ? Image.file(asset, width: 90, height: 90, fit: BoxFit.cover)
                            : Image(
                                image: CachedNetworkImageProvider(asset as String),
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _achievementImages.removeAt(index);
                            });
                          },
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Colors.red,
                            child: Icon(Icons.close, size: 12, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
