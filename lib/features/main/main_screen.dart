import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/app_localizations.dart';

class MainScreen extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainScreen({super.key, required this.navigationShell});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() {
    super.initState();
    _checkVersionControl();
  }

  Future<void> _checkVersionControl() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('config').doc('version_control').get();
      if (!doc.exists || doc.data() == null) return;
      
      final data = doc.data()!;
      final latestVersion = data['latestVersion'] as String? ?? '';
      final isMandatory = data['isMandatory'] as bool? ?? false;
      final updateUrl = data['updateUrl'] as String? ?? 'https://play.google.com/store/apps/details?id=uz.eventure.app';
      
      if (latestVersion.isEmpty) return;

      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      if (latestVersion != currentVersion) {
        if (!mounted) return;
        _showUpdateDialog(latestVersion, isMandatory, updateUrl);
      }
    } catch (e) {
      debugPrint('Error checking version control: $e');
    }
  }

  void _showUpdateDialog(String latestVersion, bool isMandatory, String updateUrl) {
    showDialog(
      context: context,
      barrierDismissible: !isMandatory,
      builder: (ctx) {
        final l = AppLocalizations.of(context);
        return PopScope(
          canPop: !isMandatory,
          child: AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.system_update, color: Colors.blueAccent),
                const SizedBox(width: 12),
                Text(l.get('updateAvailable'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            content: Text(
              isMandatory
                  ? l.get('mandatoryUpdateDesc').replaceAll('{version}', latestVersion)
                  : l.get('optionalUpdateDesc').replaceAll('{version}', latestVersion),
              style: const TextStyle(fontSize: 15),
            ),
            actions: [
              if (!isMandatory)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l.get('laterBtn'), style: const TextStyle(color: Colors.grey)),
                ),
              ElevatedButton(
                onPressed: () async {
                  final uri = Uri.parse(updateUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    debugPrint('Could not launch update URL: $updateUrl');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(l.get('updateNowBtn')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required int index,
    required bool isSelected,
    required ColorScheme colorScheme,
    required bool isDark,
    required AppLocalizations l,
  }) {
    IconData iconData;
    String labelKey;
    switch (index) {
      case 0:
        iconData = LucideIcons.compass;
        labelKey = 'explore';
        break;
      case 1:
        iconData = LucideIcons.layoutGrid;
        labelKey = 'hubs';
        break;
      case 2:
        iconData = LucideIcons.calendarCheck;
        labelKey = 'myEvents';
        break;
      case 3:
        iconData = LucideIcons.settings;
        labelKey = 'settings';
        break;
      case 4:
      default:
        iconData = LucideIcons.search;
        labelKey = 'search';
        break;
    }

    final label = l.get(labelKey);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.navigationShell.goBranch(
          index,
          initialLocation: index == widget.navigationShell.currentIndex,
        );
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white.withValues(alpha: 0.15) : colorScheme.primary.withValues(alpha: 0.12))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              iconData,
              color: isSelected
                  ? (isDark ? Colors.white : colorScheme.primary)
                  : (isDark ? Colors.grey.shade500 : Colors.grey.shade600),
              size: 22,
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? (isDark ? Colors.white : colorScheme.primary)
                      : Colors.transparent,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final l = AppLocalizations.of(context);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          RepaintBoundary(child: widget.navigationShell),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    // Floating Navigation Capsule
                    Expanded(
                      child: Container(
                        height: 64,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            if (!isDark)
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.black.withValues(alpha: 0.25)
                                    : Colors.white.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(32),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  width: 1.5,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [0, 1, 2, 3].map((index) {
                                  final isSelected = widget.navigationShell.currentIndex == index;
                                  return _buildNavItem(
                                    context,
                                    index: index,
                                    isSelected: isSelected,
                                    colorScheme: colorScheme,
                                    isDark: isDark,
                                    l: l,
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Symmetrical Glassmorphic Explore Button
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          if (!isDark)
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                        ],
                      ),
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? Colors.black.withValues(alpha: 0.25)
                                  : Colors.white.withValues(alpha: 0.45),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  width: 1.5,
                              ),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  widget.navigationShell.goBranch(
                                    4,
                                    initialLocation: 4 == widget.navigationShell.currentIndex,
                                  );
                                },
                                child: Icon(
                                  LucideIcons.search,
                                  color: widget.navigationShell.currentIndex == 4
                                      ? (isDark ? Colors.white : colorScheme.primary)
                                      : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                                  size: 28,
                                ),
                              ),
                            ),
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
      ),
    );
  }
}
