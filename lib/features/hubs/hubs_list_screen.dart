import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../../core/models/hub.dart';
import '../../core/models/event.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/widgets/premium_widgets.dart';
import 'package:cached_network_image/cached_network_image.dart';

class HubsListScreen extends StatefulWidget {
  const HubsListScreen({super.key});

  @override
  State<HubsListScreen> createState() => _HubsListScreenState();
}

class _HubsListScreenState extends State<HubsListScreen> {
  String _selectedFilter = 'All'; // 'All', 'Active This Week', 'My Interests', or specific categories

  static final Map<String, IconData> hubIconsMap = {
    'layout': LucideIcons.layout,
    'rocket': LucideIcons.rocket,
    'atom': LucideIcons.atom,
    'wrench': LucideIcons.wrench,
    'briefcase': LucideIcons.briefcase,
    'palette': LucideIcons.palette,
    'languages': LucideIcons.languages,
    'activity': LucideIcons.activity,
    'cpu': LucideIcons.cpu,
    'code': LucideIcons.code2,
    'terminal': LucideIcons.terminal,
    'laptop': LucideIcons.laptop,
    'database': LucideIcons.database,
    'bot': LucideIcons.bot,
    'zap': LucideIcons.zap,
    'microscope': LucideIcons.microscope,
    'flask': LucideIcons.flaskConical,
    'globe': LucideIcons.globe2,
    'book': LucideIcons.bookOpen,
    'graduation': LucideIcons.graduationCap,
    'brain': LucideIcons.brain,
    'hammer': LucideIcons.hammer,
    'cog': LucideIcons.cog,
    'layers': LucideIcons.layers,
    'compass': LucideIcons.compass,
    'trending': LucideIcons.trendingUp,
    'target': LucideIcons.target,
    'coins': LucideIcons.coins,
    'lightbulb': LucideIcons.lightbulb,
    'award': LucideIcons.award,
    'music': LucideIcons.music,
    'camera': LucideIcons.camera,
    'film': LucideIcons.film,
    'gamepad': LucideIcons.gamepad2,
    'brush': LucideIcons.paintbrush,
    'message': LucideIcons.messageSquare,
    'users': LucideIcons.users,
    'heart': LucideIcons.heart,
    'shield': LucideIcons.shieldCheck,
    'trophy': LucideIcons.trophy,
    'dumbbell': LucideIcons.dumbbell,
    'flame': LucideIcons.flame,
    'bike': LucideIcons.bike,
    'star': LucideIcons.star,
    'sparkles': LucideIcons.sparkles,
    'sun': LucideIcons.sun,
    'moon': LucideIcons.moon,
  };

  IconData _getIconData(String iconName) {
    return hubIconsMap[iconName] ?? LucideIcons.layout;
  }

  bool _isThisWeek(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 7));
    return (date.isAfter(now) || date.isAtSameMomentAs(now)) &&
           (date.isBefore(limit) || date.isAtSameMomentAs(limit));
  }

  void _showAddHubSheet() {
    final l = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    
    String selectedCategory = 'IT & Technology';
    String selectedIcon = 'layout';
    bool isVIP = false;
    final xpCtrl = TextEditingController(text: '5000');

    final categories = [
      'IT & Technology',
      'Business & Startups',
      'Sport & Health',
      'Art & Culture',
      'Education & Science',
      'Volunteering & Community',
      'Entertainment & Media',
      'Others',
    ];

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          return FractionallySizedBox(
            heightFactor: 0.88,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                top: 16,
                left: 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withAlpha(100),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(LucideIcons.plusCircle, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.get('addNewHub'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.x),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).padding.bottom + 40,
                      ),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: nameCtrl,
                            decoration: InputDecoration(
                              labelText: l.get('hubName'),
                              prefixIcon: const Icon(LucideIcons.layout, size: 20),
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: descCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: l.get('hubDesc'),
                              prefixIcon: const Icon(LucideIcons.alignLeft, size: 20),
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          Text(
                            l.get('hubCat'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: selectedCategory,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: categories.map((cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(l.getCategoryName(cat)),
                            )).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedCategory = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(LucideIcons.crown, color: Colors.amber, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'VIP Hub (Exclusive)',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Switch(
                                value: isVIP,
                                activeThumbColor: colorScheme.primary,
                                onChanged: (val) {
                                  setModalState(() {
                                    isVIP = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (isVIP) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: xpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Required XP to Join',
                                prefixIcon: const Icon(LucideIcons.award, size: 20),
                                filled: true,
                                fillColor: theme.colorScheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${l.get('selectedSticker')}: $selectedIcon',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withAlpha(30),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  hubIconsMap[selectedIcon] ?? LucideIcons.layout,
                                  color: colorScheme.primary,
                                  size: 24,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          Container(
                            height: 220,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.withAlpha(40)),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: GridView.builder(
                              physics: const BouncingScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                              itemCount: hubIconsMap.length,
                              itemBuilder: (context, index) {
                                final iconKey = hubIconsMap.keys.elementAt(index);
                                final iconData = hubIconsMap[iconKey]!;
                                final isSelected = selectedIcon == iconKey;

                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    setModalState(() {
                                      selectedIcon = iconKey;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? colorScheme.primary.withAlpha(35)
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: isSelected
                                            ? colorScheme.primary
                                            : Colors.grey.withAlpha(40),
                                        width: isSelected ? 2 : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      iconData,
                                      color: isSelected
                                          ? colorScheme.primary
                                          : Colors.grey.shade500,
                                      size: 22,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              icon: const Icon(LucideIcons.plus),
                              label: Text(
                                l.get('add'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: () async {
                                if (nameCtrl.text.trim().isEmpty) return;
                                HapticFeedback.heavyImpact();
                                final authService = context.read<FirebaseAuthService>();
                                final hub = Hub(
                                  id: nameCtrl.text.toLowerCase().replaceAll(' ', '-'),
                                  name: nameCtrl.text.trim(),
                                  description: descCtrl.text.trim(),
                                  iconName: selectedIcon,
                                  category: selectedCategory,
                                  createdAt: DateTime.now(),
                                  isVIP: isVIP,
                                  requiredXP: isVIP ? int.tryParse(xpCtrl.text.trim()) ?? 0 : 0,
                                  ownerId: authService.currentUser?.uid ?? '',
                                );
                                await context.read<FirestoreService>().createHub(hub);
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showEditHubSheet(BuildContext context, Hub hub) {
    final l = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: hub.name);
    final descCtrl = TextEditingController(text: hub.description);
    
    String selectedCategory = hub.category.isNotEmpty ? hub.category : 'IT & Technology';
    String selectedIcon = hub.iconName.isNotEmpty ? hub.iconName : 'layout';
    bool isVIP = hub.isVIP;
    final xpCtrl = TextEditingController(text: hub.requiredXP.toString());

    final categories = [
      'IT & Technology',
      'Business & Startups',
      'Sport & Health',
      'Art & Culture',
      'Education & Science',
      'Volunteering & Community',
      'Entertainment & Media',
      'Others',
    ];

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          return FractionallySizedBox(
            heightFactor: 0.88,
            child: Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                top: 16,
                left: 20,
                right: 20,
              ),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withAlpha(100),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(LucideIcons.edit2, color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.locale.languageCode == 'uz' ? 'Hubni Tahrirlash' : 'Edit Hub',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.x),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).padding.bottom + 40,
                      ),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: nameCtrl,
                            decoration: InputDecoration(
                              labelText: l.get('hubName'),
                              prefixIcon: const Icon(LucideIcons.layout, size: 20),
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: descCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: l.get('hubDesc'),
                              prefixIcon: const Icon(LucideIcons.alignLeft, size: 20),
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          Text(
                            l.get('hubCat'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: categories.contains(selectedCategory) ? selectedCategory : 'IT & Technology',
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: theme.colorScheme.surface,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: categories.map((cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(l.getCategoryName(cat)),
                            )).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() {
                                  selectedCategory = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(LucideIcons.crown, color: Colors.amber, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'VIP Hub (Exclusive)',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Switch(
                                value: isVIP,
                                activeThumbColor: colorScheme.primary,
                                onChanged: (val) {
                                  setModalState(() {
                                    isVIP = val;
                                  });
                                },
                              ),
                            ],
                          ),
                          if (isVIP) ...[
                            const SizedBox(height: 8),
                            TextField(
                              controller: xpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Required XP to Join',
                                prefixIcon: const Icon(LucideIcons.award, size: 20),
                                filled: true,
                                fillColor: theme.colorScheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${l.get('selectedSticker')}: $selectedIcon',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withAlpha(30),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  hubIconsMap[selectedIcon] ?? LucideIcons.layout,
                                  color: colorScheme.primary,
                                  size: 24,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          Container(
                            height: 220,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.withAlpha(40)),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: GridView.builder(
                              physics: const BouncingScrollPhysics(),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 6,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                              ),
                              itemCount: hubIconsMap.length,
                              itemBuilder: (context, index) {
                                final iconKey = hubIconsMap.keys.elementAt(index);
                                final iconData = hubIconsMap[iconKey]!;
                                final isSelected = selectedIcon == iconKey;

                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    setModalState(() {
                                      selectedIcon = iconKey;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 150),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? colorScheme.primary.withAlpha(35)
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: isSelected
                                            ? colorScheme.primary
                                            : Colors.grey.withAlpha(40),
                                        width: isSelected ? 2 : 1,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      iconData,
                                      color: isSelected
                                          ? colorScheme.primary
                                          : Colors.grey.shade500,
                                      size: 22,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              icon: const Icon(LucideIcons.check),
                              label: Text(
                                l.get('save'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colorScheme.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: () async {
                                if (nameCtrl.text.trim().isEmpty) return;
                                HapticFeedback.heavyImpact();
                                await context.read<FirestoreService>().updateHub(hub.id, {
                                  'name': nameCtrl.text.trim(),
                                  'description': descCtrl.text.trim(),
                                  'category': selectedCategory,
                                  'iconName': selectedIcon,
                                  'isVIP': isVIP,
                                  'requiredXP': isVIP ? int.tryParse(xpCtrl.text.trim()) ?? 0 : 0,
                                });
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeleteHubDialog(BuildContext context, Hub hub) {
    final l = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(LucideIcons.trash2, color: Colors.red),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.locale.languageCode == 'uz'
                    ? 'Hub\'ni o\'chirish'
                    : (l.locale.languageCode == 'ru'
                        ? 'Удалить хаб'
                        : 'Delete Hub'),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
              ),
            ),
          ],
        ),
        content: Text(
          l.locale.languageCode == 'uz'
              ? 'Haqiqatdan ham "${hub.name}" Hub\'ini va uning barcha ma\'lumotlarini bazadan o\'chirmoqchimisiz? Ushbu amalni ortga qaytarib bo\'lmaydi.'
              : (l.locale.languageCode == 'ru'
                  ? 'Вы действительно хотите удалить хаб "${hub.name}" из базы данных? Это действие нельзя отменить.'
                  : 'Are you sure you want to permanently delete hub "${hub.name}"? This action cannot be undone.'),
          style: TextStyle(color: Colors.grey.shade700, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.get('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              HapticFeedback.heavyImpact();
              await context.read<FirestoreService>().deleteHub(hub.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(l.get('delete')),
          ),
        ],
      ),
    );
  }

  List<Hub> _latestHubs = [];

  void _handleCreateHubTap({
    required BuildContext context,
    required UserModel? userProfile,
    required List<Hub> allHubs,
    required AppLocalizations l,
  }) {
    if (userProfile == null) return;
    final userId = userProfile.uid;
    final isBypass = userProfile.isAdminBypass;

    // 1. Check Organizer Status
    final isApprovedOrganizer = userProfile.isOrganizerApproved || isBypass;
    if (!isApprovedOrganizer) {
      _showOrganizerGuardDialog(context, userProfile, l);
      return;
    }

    // 2. Check Premium (Eventure Pro) Status
    final isPremium = userProfile.isUserPremiumOrUnlocked;
    if (!isPremium) {
      _showPremiumGuardDialog(context, l);
      return;
    }

    // 3. Check Hub Limit (Max 1 Hub per Premium Organizer)
    final ownedHubsCount = allHubs.where((h) => h.ownerId == userId).length;
    if (ownedHubsCount >= 1 && !isBypass) {
      _showLimitReachedDialog(context, l);
      return;
    }

    // All checks passed! Open Hub Creation Sheet
    _showAddHubSheet();
  }

  void _showPremiumGuardDialog(BuildContext context, AppLocalizations l) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(LucideIcons.crown, color: Colors.amber),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.locale.languageCode == 'uz'
                    ? 'Eventure Pro Talab Etiladi'
                    : (l.locale.languageCode == 'ru'
                        ? 'Требуется Eventure Pro'
                        : 'Eventure Pro Required'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.locale.languageCode == 'uz'
                  ? 'Hub yaratish faqat Eventure Pro obunasiga ega bo\'lgan Tashkilotchilar uchun mavjud. Pro obunasiga o\'tib, o\'z Hub\'ingizni yarating!'
                  : (l.locale.languageCode == 'ru'
                      ? 'Создание хабов доступно только Организаторам с подпиской Eventure Pro. Перейдите на Pro для создания хаба!'
                      : 'Creating hubs is available exclusively to Organizers with Eventure Pro. Upgrade to Pro to create your hub!'),
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.get('cancel')),
          ),
          ElevatedButton.icon(
            icon: const Icon(LucideIcons.zap, size: 16),
            label: Text(
              l.locale.languageCode == 'uz'
                  ? 'Pro-ga O\'tish'
                  : (l.locale.languageCode == 'ru'
                      ? 'Перейти на Pro'
                      : 'Upgrade to Pro'),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.push('/premium-paywall');
            },
          ),
        ],
      ),
    );
  }

  void _showLimitReachedDialog(BuildContext context, AppLocalizations l) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(LucideIcons.alertTriangle, color: Colors.orange),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.locale.languageCode == 'uz'
                    ? 'Hub Limiti Yetildi'
                    : (l.locale.languageCode == 'ru'
                        ? 'Лимит хабов достигнут'
                        : 'Hub Limit Reached'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.locale.languageCode == 'uz'
                  ? 'Siz allaqachon 1 ta Hub yaratgansiz. Eventure Pro obunasi bo\'yicha har bir tashkilotchi maksimal 1 ta Hub yarata oladi.'
                  : (l.locale.languageCode == 'ru'
                      ? 'Вы уже создали 1 хаб. По подписке Eventure Pro каждый организатор может создать максимум 1 хаб.'
                      : 'You have already created 1 hub. Eventure Pro allows a maximum of 1 hub per organizer.'),
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.locale.languageCode == 'uz' ? 'Tushunarli' : 'Got It'),
          ),
        ],
      ),
    );
  }

  void _showOrganizerGuardDialog(BuildContext context, UserModel? user, AppLocalizations l) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPending = user?.status == 'pending_organizer';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(LucideIcons.award, color: colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l.locale.languageCode == 'uz'
                    ? 'Tashkilotchi Statusi'
                    : (l.locale.languageCode == 'ru'
                        ? 'Статус Организатора'
                        : 'Organizer Status'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isPending
                  ? (l.locale.languageCode == 'uz'
                      ? 'Tashkilotchilik arizangiz hozirda adminlar tomonidan ko\'rib chiqilmoqda. Tasdiqlanishi va Eventure Pro bo\'lishi bilan Hub yaratishingiz mumkin!'
                      : (l.locale.languageCode == 'ru'
                          ? 'Ваша заявка находится на рассмотрении. Вы сможете создавать хабы после одобрения и получения Pro!'
                          : 'Your application is under review. You can create hubs once approved and on Pro!'))
                  : (l.locale.languageCode == 'uz'
                      ? 'Yangi Hub yaratish uchun Tashkilotchi (Organizer) statusi hamda Eventure Pro obunasi talab etiladi.'
                      : (l.locale.languageCode == 'ru'
                          ? 'Для создания хабов требуется статус Организатора и подписка Eventure Pro.'
                          : 'Organizer status and Eventure Pro are required to create hubs.')),
              style: TextStyle(color: Colors.grey.shade700, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.get('close')),
          ),
          if (!isPending)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/profile');
              },
              child: Text(
                l.locale.languageCode == 'uz'
                    ? 'Ariza Topshirish'
                    : (l.locale.languageCode == 'ru'
                        ? 'Подать заявку'
                        : 'Apply Now'),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firestore = context.read<FirestoreService>();
    final user = context.read<FirebaseAuthService>().currentUser;
    final userProfile = context.watch<FirebaseAuthService>().cachedUserProfile;
    final bool isAdmin = userProfile?.isAdminBypass == true ||
        userProfile?.role == 'admin' ||
        user?.email == 'eventure_uz@gmail.com';

    final userInterests = userProfile?.interests ?? [];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(l.get('hubs'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0),
        child: FloatingActionButton(
          onPressed: () => _handleCreateHubTap(
            context: context,
            userProfile: userProfile,
            allHubs: _latestHubs,
            l: l,
          ),
          backgroundColor: colorScheme.primary,
          child: const Icon(LucideIcons.plus, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          // Dynamic Filtering Header Chips Row
          _buildFilterChips(userInterests, colorScheme, theme),

          Expanded(
            child: StreamBuilder<List<Hub>>(
              stream: firestore.getHubsStream(),
              builder: (context, hubsSnapshot) {
                if (hubsSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (hubsSnapshot.hasError) return Center(child: Text(l.get('errorLoadingHubs'), style: TextStyle(color: Colors.grey.shade500)));
                if (!hubsSnapshot.hasData || hubsSnapshot.data!.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l.get('dataMavjudEmas'), style: TextStyle(color: Colors.grey.shade500)),
                        if (isAdmin) TextButton(
                          onPressed: () => firestore.seedHubs(),
                          child: Text(l.get('seedDefaults')),
                        ),
                      ],
                    ),
                  );
                }

                final allHubs = hubsSnapshot.data!;
                _latestHubs = allHubs;

                return StreamBuilder<List<Event>>(
                  stream: firestore.getEventsStream(),
                  builder: (context, eventsSnapshot) {
                    final events = eventsSnapshot.data ?? [];
                    
                    // Filter logic
                    List<Hub> filteredHubs = allHubs;
                    if (_selectedFilter == 'Active This Week') {
                      filteredHubs = allHubs.where((hub) {
                        return events.any((e) => e.category == hub.category && _isThisWeek(e.date));
                      }).toList();
                    } else if (_selectedFilter == 'My Interests') {
                      filteredHubs = allHubs.where((hub) {
                        return userInterests.any((interest) => interest.toLowerCase() == hub.category.toLowerCase());
                      }).toList();
                    } else if (_selectedFilter != 'All') {
                      filteredHubs = allHubs.where((hub) => hub.category.toLowerCase() == _selectedFilter.toLowerCase()).toList();
                    }

                    if (filteredHubs.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.layout, size: 48, color: Colors.grey.shade400),
                              const SizedBox(height: 16),
                              Text(
                                l.get('noHubsFound'),
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return AnimationLimiter(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: filteredHubs.length,
                        itemBuilder: (context, index) {
                          final hub = filteredHubs[index];
                          
                          // Check if active this week
                          final isActiveThisWeek = events.any((e) => e.category == hub.category && _isThisWeek(e.date));

                          return AnimationConfiguration.staggeredList(
                            position: index,
                            duration: const Duration(milliseconds: 375),
                            child: SlideAnimation(
                              verticalOffset: 50.0,
                              child: FadeInAnimation(
                                child: ElasticScaleFeedback(
                                  onTap: () {
                                    if (hub.isVIP && !isAdmin) {
                                      final userXp = userProfile?.totalExpPoints ?? 0;
                                      if (userXp < hub.requiredXP) {
                                        showDialog(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                            title: Row(
                                              children: [
                                                const Icon(LucideIcons.lock, color: Colors.orange),
                                                const SizedBox(width: 8),
                                                const Text('VIP Hub'),
                                              ],
                                            ),
                                            content: Text('Ushbu yopiq klubga kirish uchun sizga kamida ${hub.requiredXP} XP kerak. Hozirda sizda $userXp XP mavjud.\n\nTadbirlarda faol qatnashib XP yig\'ing!'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(ctx),
                                                child: Text(l.get('close')),
                                              ),
                                            ],
                                          ),
                                        );
                                        return;
                                      }
                                    }
                                    context.push('/hub-detail/${hub.id}', extra: hub);
                                  },
                                  child: Card(
                                    elevation: 0,
                                    margin: const EdgeInsets.only(bottom: 16),
                                    color: theme.colorScheme.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: hub.isVIP ? Colors.orange.withAlpha(100) : Colors.grey.withAlpha(50),
                                        width: hub.isVIP ? 2 : 1,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Row(
                                        children: [
                                          Stack(
                                            alignment: Alignment.bottomRight,
                                            children: [
                                              Hero(
                                                tag: 'hub_logo_${hub.id}',
                                                child: Material(
                                                  color: Colors.transparent,
                                                  child: Container(
                                                    width: 64, height: 64,
                                                    decoration: BoxDecoration(
                                                      color: colorScheme.primary.withAlpha(20),
                                                      borderRadius: BorderRadius.circular(16),
                                                      image: hub.avatarUrl.isNotEmpty
                                                          ? DecorationImage(
                                                              image: CachedNetworkImageProvider(hub.avatarUrl),
                                                              fit: BoxFit.cover,
                                                            )
                                                          : null,
                                                    ),
                                                    child: hub.avatarUrl.isEmpty
                                                        ? Icon(_getIconData(hub.iconName), size: 32, color: colorScheme.primary)
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                              if (isActiveThisWeek)
                                                Positioned(
                                                  right: -2, bottom: -2,
                                                  child: Container(
                                                    width: 16, height: 16,
                                                    decoration: BoxDecoration(
                                                      color: Colors.green,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(color: theme.colorScheme.surface, width: 2),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 4,
                                                  crossAxisAlignment: WrapCrossAlignment.center,
                                                  children: [
                                                    Text(l.getHubName(hub.id, hub.name), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                                    Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        if (hub.isVIP) ...[
                                                          Icon(LucideIcons.crown, color: Colors.orange, size: 14),
                                                          const SizedBox(width: 4),
                                                        ],
                                                        Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          decoration: BoxDecoration(color: colorScheme.primary.withAlpha(20), borderRadius: BorderRadius.circular(8)),
                                                          child: Text(l.getCategoryName(hub.category), style: TextStyle(color: colorScheme.primary, fontSize: 12, fontWeight: FontWeight.bold)),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(l.getHubDescription(hub.id, hub.description), style: TextStyle(color: Colors.grey.shade500, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                                              ],
                                            ),
                                          ),
                                           const SizedBox(width: 8),
                                           Builder(
                                             builder: (context) {
                                               final canManageThisHub = isAdmin || (user != null && hub.ownerId == user.uid);
                                               if (!canManageThisHub) {
                                                 return Icon(LucideIcons.chevronRight, color: Colors.grey.shade400);
                                               }
                                               return PopupMenuButton<String>(
                                                 icon: Icon(LucideIcons.moreVertical, color: Colors.grey.shade600, size: 20),
                                                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                                 onSelected: (val) {
                                                   if (val == 'edit') {
                                                     _showEditHubSheet(context, hub);
                                                   } else if (val == 'delete') {
                                                     _showDeleteHubDialog(context, hub);
                                                   }
                                                 },
                                                 itemBuilder: (ctx) => [
                                                   PopupMenuItem(
                                                     value: 'edit',
                                                     child: Row(
                                                       children: [
                                                         Icon(LucideIcons.edit2, size: 16, color: colorScheme.primary),
                                                         const SizedBox(width: 8),
                                                         Text(l.locale.languageCode == 'uz' ? 'Tahrirlash' : 'Edit'),
                                                       ],
                                                     ),
                                                   ),
                                                   PopupMenuItem(
                                                     value: 'delete',
                                                     child: Row(
                                                       children: [
                                                         const Icon(LucideIcons.trash2, size: 16, color: Colors.red),
                                                         const SizedBox(width: 8),
                                                         Text(l.locale.languageCode == 'uz' ? 'O\'chirish' : 'Delete', style: const TextStyle(color: Colors.red)),
                                                       ],
                                                     ),
                                                   ),
                                                 ],
                                               );
                                             },
                                           ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(List<String> userInterests, ColorScheme colorScheme, ThemeData theme) {
    final l = AppLocalizations.of(context);
    final filters = [
      {'name': 'All', 'icon': LucideIcons.listFilter, 'label': l.get('all')},
      {'name': 'Active This Week', 'icon': LucideIcons.calendar, 'label': l.get('activeThisWeek')},
      if (userInterests.isNotEmpty) {'name': 'My Interests', 'icon': LucideIcons.heart, 'label': l.get('myInterests')},
      {'name': 'IT & Technology', 'icon': LucideIcons.cpu, 'label': l.getCategoryName('IT & Technology')},
      {'name': 'Business & Startups', 'icon': LucideIcons.briefcase, 'label': l.getCategoryName('Business & Startups')},
      {'name': 'Sport & Health', 'icon': LucideIcons.activity, 'label': l.getCategoryName('Sport & Health')},
      {'name': 'Art & Culture', 'icon': LucideIcons.palette, 'label': l.getCategoryName('Art & Culture')},
      {'name': 'Education & Science', 'icon': LucideIcons.graduationCap, 'label': l.getCategoryName('Education & Science')},
      {'name': 'Volunteering & Community', 'icon': LucideIcons.users, 'label': l.getCategoryName('Volunteering & Community')},
      {'name': 'Entertainment & Media', 'icon': LucideIcons.gamepad2, 'label': l.getCategoryName('Entertainment & Media')},
    ];

    return Container(
      height: 48,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final name = filter['name'] as String;
          final icon = filter['icon'] as IconData;
          final isSelected = _selectedFilter == name;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              avatar: Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : colorScheme.primary,
              ),
              label: Text(filter['label'] as String? ?? name),
              selected: isSelected,
              selectedColor: colorScheme.primary,
              backgroundColor: theme.cardColor.withValues(alpha: 0.5),
              side: BorderSide(
                color: isSelected ? Colors.transparent : Colors.grey.withAlpha(50),
              ),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                fontWeight: FontWeight.bold,
              ),
              onSelected: (selected) {
                if (selected) {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _selectedFilter = name;
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }
}
