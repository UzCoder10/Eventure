import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:animate_do/animate_do.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/services/revenuecat_service.dart';
import '../../core/theme_controller.dart';
import '../../core/locale_controller.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/glass_avatar.dart';
import '../../core/widgets/premium_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme_palette_selector.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = false;
  CustomerInfo? _customerInfo;
  bool _loadingCustomerInfo = false;

  @override
  void initState() {
    super.initState();
    _fetchCustomerInfo();
  }

  Future<void> _fetchCustomerInfo() async {
    if (mounted) setState(() => _loadingCustomerInfo = true);
    try {
      final info = await Purchases.getCustomerInfo();
      if (mounted) {
        setState(() {
          _customerInfo = info;
          _loadingCustomerInfo = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('Error fetching customer info: $e');
      if (mounted) setState(() => _loadingCustomerInfo = false);
    }
  }

  void _showLogoutDialog() {
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.get('logOut'), style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(l.get('logOutConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.get('cancel'))),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx);
              context.read<ThemeController>().clearPalette();
              context.read<FirebaseAuthService>().signOut();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade500),
            child: Text(l.get('logOut')),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    final targetUsername = authService.cachedUserProfile?.username ?? '';
    
    String enteredText = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final isMatch = enteredText.trim().toLowerCase() == targetUsername.trim().toLowerCase();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(
              l.get('deleteAccount'),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.get('deleteAccountConfirm'), style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(
                  l.locale.languageCode == 'uz'
                      ? 'Diqqat: Ushbu amaldan so\'ng profilingiz butunlay o\'chib ketadi va qaytarib bo\'lmaydi! O\'chirishni tasdiqlash uchun profilingiz foydalanuvchi nomini kiriting:'
                      : (l.locale.languageCode == 'ru'
                          ? 'Внимание: Это действие необратимо! Для подтверждения введите имя пользователя:'
                          : 'Warning: This action is irreversible! To confirm deletion, type your username below:'),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  'Target: $targetUsername',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.red),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (val) {
                    setModalState(() {
                      enteredText = val;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Username',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.get('cancel'))),
              ElevatedButton(
                onPressed: isMatch
                    ? () async {
                        final auth = context.read<FirebaseAuthService>();
                        final router = GoRouter.of(context);
                        HapticFeedback.heavyImpact();
                        Navigator.pop(ctx);
                        setState(() => _isLoading = true);
                        await auth.deleteAccount();
                        router.go('/auth');
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade500,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  l.get('yesDelete'),
                  style: TextStyle(color: isMatch ? Colors.white : Colors.grey.shade600, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLanguageDialog() {
    final l = AppLocalizations.of(context);
    final localeController = context.read<LocaleController>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.get('selectLanguage'), style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _languageTile(ctx, 'English', const Locale('en'), localeController),
            _languageTile(ctx, 'O\'zbekcha', const Locale('uz'), localeController),
            _languageTile(ctx, 'Русский', const Locale('ru'), localeController),
          ],
        ),
      ),
    );
  }

  void _showNotificationSettingsDialog() async {
    final prefs = await SharedPreferences.getInstance();
    bool pushNotif = prefs.getBool('pref_push_notifications') ?? true;
    bool emailAlert = prefs.getBool('pref_email_alerts') ?? true;
    bool geofenceAlert = prefs.getBool('pref_geofence_alerts') ?? true;
    
    if (!mounted) return;
    final l = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final isDark = theme.brightness == Brightness.dark;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            title: Row(
              children: [
                Icon(LucideIcons.bell, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.locale.languageCode == 'uz' 
                        ? 'Bildirishnoma sozlamalari' 
                        : (l.locale.languageCode == 'ru' ? 'Настройки уведомлений' : 'Notification Settings'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: Text(
                    l.locale.languageCode == 'uz' ? 'Push bildirishnomalar' : (l.locale.languageCode == 'ru' ? 'Push-уведомления' : 'Push Notifications'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  value: pushNotif,
                  activeThumbColor: colorScheme.secondary,
                  onChanged: (val) async {
                    HapticFeedback.lightImpact();
                    setModalState(() => pushNotif = val);
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('pref_push_notifications', val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    l.locale.languageCode == 'uz' ? 'E-pochta xabarlari' : (l.locale.languageCode == 'ru' ? 'Email-оповещения' : 'Email Alerts'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  value: emailAlert,
                  activeThumbColor: colorScheme.secondary,
                  onChanged: (val) async {
                    HapticFeedback.lightImpact();
                    setModalState(() => emailAlert = val);
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('pref_email_alerts', val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    l.locale.languageCode == 'uz' ? 'Hududiy e\'lonlar' : (l.locale.languageCode == 'ru' ? 'Hududiy e\'lonlar' : 'Geofenced Announcements'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  value: geofenceAlert,
                  activeThumbColor: colorScheme.secondary,
                  onChanged: (val) async {
                    HapticFeedback.lightImpact();
                    setModalState(() => geofenceAlert = val);
                    final p = await SharedPreferences.getInstance();
                    await p.setBool('pref_geofence_alerts', val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.get('close')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _languageTile(BuildContext ctx, String name, Locale locale, LocaleController controller) {
    final isSelected = controller.locale.languageCode == locale.languageCode;
    return ListTile(
      title: Text(name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
      trailing: isSelected ? Icon(LucideIcons.check, color: Theme.of(ctx).colorScheme.primary) : null,
      onTap: () {
        HapticFeedback.lightImpact();
        controller.setLocale(locale);
        Navigator.pop(ctx);
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  String _getLanguageName(BuildContext context) {
    switch (context.read<LocaleController>().locale.languageCode) {
      case 'uz':
        return 'O\'zbekcha';
      case 'ru':
        return 'Русский';
      default:
        return 'English';
    }
  }

  Future<void> _showAboutDialog() async {
    HapticFeedback.lightImpact();
    final l = AppLocalizations.of(context);
    final packageInfo = await PackageInfo.fromPlatform();
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (ctx) {
        final dialogTheme = Theme.of(ctx);
        final isDark = dialogTheme.brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Row(
            children: [
              Image.asset('assets/images/app_logo.png', width: 40, height: 40, errorBuilder: (c, o, s) {
                return Icon(LucideIcons.sparkles, color: dialogTheme.colorScheme.primary, size: 36);
              }),
              const SizedBox(width: 12),
              const Text('Eventure', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${AppLocalizations.of(context).get('versionPrefix')} ${packageInfo.version}+${packageInfo.buildNumber}', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
              const SizedBox(height: 12),
              Text(l.get('aboutAppDesc'), style: const TextStyle(height: 1.4)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.get('close')),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeController = Provider.of<ThemeController>(context);
    final authService = Provider.of<FirebaseAuthService>(context);
    final user = authService.cachedUserProfile;
    final l = AppLocalizations.of(context);

    final double bottomNavbarHeight = kBottomNavigationBarHeight;
    final double systemSafeAreaBottom = MediaQuery.of(context).padding.bottom;
    final double secureBottomPadding = bottomNavbarHeight + systemSafeAreaBottom + 32.0;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final initials = (user?.fullName ?? 'U')
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('settings'), style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: PremiumBackground(
        child: ListView(
          padding: EdgeInsets.only(left: 20, right: 20, top: 10, bottom: secureBottomPadding),
        children: [
          // 1. Top Row (User Header)
          if (user != null)
            FadeInDown(
              duration: const Duration(milliseconds: 300),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  context.push('/profile');
                },
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colorScheme.primary, colorScheme.primary.withAlpha(200)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withAlpha(50),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      GlassAvatar(
                        imageUrl: user.profileImageUrl,
                        initials: initials,
                        radius: 32,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '@${user.username}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withAlpha(200),
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(LucideIcons.chevronRight, color: Colors.white, size: 24),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),

          // 2. Premium Upgrade/Management Tile
          if (user != null)
            if (!user.isPro)
              FadeInUp(
                duration: const Duration(milliseconds: 350),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFF7E6), Color(0xFFFFE6B3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFD700).withAlpha(120), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withAlpha(40),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        context.push('/premium-paywall');
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF8C00),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(LucideIcons.zap, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.get('upgradeToPro'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF8B5A00),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    "Unlock AI Coach & Higher Limits",
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFFB57C1E),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(LucideIcons.chevronRight, color: Color(0xFF8B5A00), size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
            FadeInUp(
              duration: const Duration(milliseconds: 350),
              child: Builder(
                builder: (context) {
                  if (_customerInfo == null && _loadingCustomerInfo) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.grey.withAlpha(30)),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  DateTime? expirationDate;
                  bool willRenew = false;
                  String subName = "Premium Pro";
                  bool isCancelled = false;

                  if (_customerInfo != null) {
                    final entitlement = _customerInfo!.entitlements.all['Eventure Pro'];
                    if (entitlement != null) {
                      if (entitlement.expirationDate != null) {
                        expirationDate = DateTime.tryParse(entitlement.expirationDate!);
                      }
                      willRenew = entitlement.willRenew;
                      isCancelled = entitlement.unsubscribeDetectedAt != null;
                      subName = entitlement.productIdentifier.contains('yearly') 
                          ? l.get('yearlyPlan') 
                          : l.get('monthlyPlan');
                    } else {
                      // Fallback check subscriptions
                      for (final sub in _customerInfo!.activeSubscriptions) {
                        if (sub == 'eventure_premium_monthly' || sub == 'eventure_premium_yearly') {
                          subName = sub == 'eventure_premium_yearly' 
                              ? l.get('yearlyPlan') 
                              : l.get('monthlyPlan');
                          final expStr = _customerInfo!.allExpirationDates[sub];
                          if (expStr != null) {
                            expirationDate = DateTime.tryParse(expStr);
                          }
                          willRenew = expirationDate?.isAfter(DateTime.now()) ?? false;
                          break;
                        }
                      }
                    }
                  }

                  final daysRemaining = expirationDate?.difference(DateTime.now()).inDays;

                  final String expiryText;
                  if (expirationDate == null) {
                    expiryText = "Lifetime Access";
                  } else {
                    final formattedDate = "${expirationDate.day.toString().padLeft(2, '0')}.${expirationDate.month.toString().padLeft(2, '0')}.${expirationDate.year}";
                    final daysText = daysRemaining != null && daysRemaining >= 0
                        ? " ($daysRemaining ${l.get('daysRemaining')})"
                        : "";
                    expiryText = "${l.get('activeUntil')}: $formattedDate$daysText";
                  }

                  final renewText = willRenew 
                      ? l.get('autoRenewOn') 
                      : l.get('autoRenewOff');

                  final cardTheme = Theme.of(context).brightness == Brightness.dark;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: cardTheme 
                            ? [const Color(0xFF2C1F03), const Color(0xFF1F1601)]
                            : [const Color(0xFFFFFDF5), const Color(0xFFFFF9E6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFFFD700).withAlpha(160), 
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD700).withAlpha(30),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFFD700).withAlpha(100),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    )
                                  ],
                                ),
                                child: const Icon(LucideIcons.crown, color: Colors.white, size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.get('premiumMembership'),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: cardTheme ? const Color(0xFFFFD700) : const Color(0xFF8B5A00),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: cardTheme ? Colors.grey.shade400 : Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFFFD700), thickness: 0.5),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    LucideIcons.calendar, 
                                    size: 16, 
                                    color: cardTheme ? const Color(0xFFFFD700) : const Color(0xFF8B5A00),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      expiryText,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: cardTheme ? Colors.grey.shade300 : Colors.grey.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    willRenew ? LucideIcons.refreshCw : LucideIcons.xCircle, 
                                    size: 16, 
                                    color: willRenew ? Colors.green : Colors.red,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    renewText,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: willRenew ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              if (isCancelled) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(LucideIcons.alertTriangle, size: 16, color: Colors.orange),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Cancelled - Expires soon",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFFFD700), thickness: 0.5),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () async {
                                    HapticFeedback.mediumImpact();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(AppLocalizations.of(context).get('restoringPurchases'))),
                                    );
                                    final restored = await RevenueCatService.restorePurchases();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            restored 
                                                ? l.get('success') 
                                                : l.get('upgradeFailed'),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(LucideIcons.refreshCw, size: 16),
                                  label: Text(
                                    l.get('restorePurchases'),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: cardTheme ? const Color(0xFFFFD700) : const Color(0xFF8B5A00),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    context.push('/premium-paywall');
                                  },
                                  icon: const Icon(LucideIcons.zap, size: 16, color: Colors.white),
                                  label: Text(
                                    l.get('renewSubscription'),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFF8C00),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }
              ),
            ),

          // 3. Core Utility Components (Settings Body)
          FadeInUp(
            duration: const Duration(milliseconds: 400),
            child: Text(
              l.get('appearance'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 12),
          FadeInUp(
            duration: const Duration(milliseconds: 400),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.withAlpha(40)),
              ),
              child: Material(color: Colors.transparent, child: SwitchListTile(
                title: Text(l.get('darkMode'), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(themeController.isDarkMode ? l.get('midnightNavy') : l.get('lightMode')),
                secondary: Icon(
                  themeController.isDarkMode ? LucideIcons.moon : LucideIcons.sun,
                  color: colorScheme.secondary,
                ),
                value: themeController.isDarkMode,
                onChanged: (v) {
                  HapticFeedback.lightImpact();
                  themeController.toggleTheme();
                },
                activeTrackColor: colorScheme.secondary,
                contentPadding: EdgeInsets.zero,
              )),
            ),
          ),
          const SizedBox(height: 10),
          // ── Theme Palette Tile ─────────────────────────────────────────
          FadeInUp(
            duration: const Duration(milliseconds: 415),
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                ThemePaletteSelectorSheet.show(context);
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.palette_rounded,
                          color: colorScheme.primary, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.locale.languageCode == 'uz'
                                ? 'Mavzu rangi'
                                : (l.locale.languageCode == 'ru'
                                    ? 'Тема оформления'
                                    : 'Theme Palette'),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          Text(
                            themeController.palette,
                            style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Icon(LucideIcons.chevronRight,
                        color: Colors.grey.shade400, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FadeInUp(
            duration: const Duration(milliseconds: 420),
            child: Text(
              l.locale.languageCode == 'uz' ? 'Bildirishnomalar' : (l.locale.languageCode == 'ru' ? 'Уведомления' : 'Notifications'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 12),
          FadeInUp(
            duration: const Duration(milliseconds: 420),
            child: InkWell(
              onTap: _showNotificationSettingsDialog,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.bell, color: colorScheme.secondary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        l.locale.languageCode == 'uz' 
                            ? 'Bildirishnoma sozlamalari' 
                            : (l.locale.languageCode == 'ru' ? 'Настройки уведомлений' : 'Notification Settings'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(LucideIcons.chevronRight, color: Colors.grey.shade400, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          FadeInUp(
            duration: const Duration(milliseconds: 450),
            child: Text(
              l.get('language'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 12),
          FadeInUp(
            duration: const Duration(milliseconds: 450),
            child: InkWell(
              onTap: _showLanguageDialog,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.globe, color: colorScheme.primary),
                    const SizedBox(width: 16),
                    Text(
                      l.get('language'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Spacer(),
                    Text(_getLanguageName(context), style: TextStyle(color: Colors.grey.shade500)),
                    const SizedBox(width: 8),
                    Icon(LucideIcons.chevronRight, color: Colors.grey.shade400, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // About App
          FadeInUp(
            duration: const Duration(milliseconds: 500),
            child: InkWell(
              onTap: _showAboutDialog,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.info, color: Colors.blue.shade500),
                    const SizedBox(width: 16),
                    Text(
                      l.get('aboutApp'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Spacer(),
                    Icon(LucideIcons.chevronRight, color: Colors.grey.shade400, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Log Out
          FadeInUp(
            duration: const Duration(milliseconds: 550),
            child: InkWell(
              onTap: _showLogoutDialog,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.logOut, color: Colors.orange.shade600),
                    const SizedBox(width: 16),
                    Text(
                      l.get('logOut'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Spacer(),
                    Icon(LucideIcons.chevronRight, color: Colors.grey.shade400, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Delete Account
          FadeInUp(
            duration: const Duration(milliseconds: 600),
            child: InkWell(
              onTap: _showDeleteAccountDialog,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.red.withAlpha(40)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.userX, color: Colors.red.shade500),
                    const SizedBox(width: 16),
                    Text(
                      l.get('deleteAccount'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.red.shade500,
                      ),
                    ),
                    const Spacer(),
                    Icon(LucideIcons.chevronRight, color: Colors.red.withAlpha(100), size: 20),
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
}
