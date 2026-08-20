import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/services/revenuecat_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';

class PremiumPaywallScreen extends StatefulWidget {
  final bool isLimitBreach;
  const PremiumPaywallScreen({super.key, this.isLimitBreach = false});

  @override
  State<PremiumPaywallScreen> createState() => _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends State<PremiumPaywallScreen> {
  List<Package> _packages = [];
  bool _isLoadingOfferings = true;
  bool _isPurchasing = false;
  bool _isRestoring = false;
  Package? _selectedPackage;
  bool _isMockMonthlySelected = true;

  @override
  void initState() {
    super.initState();
    _loadOfferings();
  }

  Future<void> _loadOfferings() async {
    final packages = await RevenueCatService.getOfferingPackages();
    if (mounted) {
      setState(() {
        _packages = packages;
        _isLoadingOfferings = false;
        // Default select monthly or first package
        if (packages.isNotEmpty) {
          _selectedPackage = packages.firstWhere(
            (p) => p.packageType == PackageType.monthly,
            orElse: () => packages.first,
          );
        }
      });
    }
  }

  Future<void> _handlePurchase() async {
    if (_isPurchasing) return;
    if (_packages.isNotEmpty && _selectedPackage == null) return;
    
    setState(() => _isPurchasing = true);
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    final authService = context.read<FirebaseAuthService>();
    final uid = authService.currentUser?.uid;

    bool success = false;
    if (_packages.isEmpty) {
      // Mock mode purchase simulation
      success = true;
      if (uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).update({'isPro': true});
        } catch (e) {
          debugPrint("Failed to update isPro in Firestore: $e");
          success = false;
        }
      }
    } else {
      try {
        success = await RevenueCatService.purchasePackage(_selectedPackage!);
        if (success && uid != null) {
          try {
            await FirebaseFirestore.instance.collection('users').doc(uid).update({'isPro': true});
          } catch (e) {
            debugPrint("Failed to update isPro in Firestore: $e");
          }
        }
      } catch (e) {
        debugPrint("RevenueCat purchase exception caught: $e");
        success = false;
        if (mounted) {
          _showBillingErrorBottomSheet(e);
        }
      }
    }
    
    if (mounted) {
      setState(() => _isPurchasing = false);
      if (success) {
        HapticFeedback.heavyImpact();
        // Trigger cache refresh
        if (uid != null) {
          await authService.getCurrentUserProfile();
        }
        _showSuccessDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.get('upgradeFailed')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _handleRestore() async {
    if (_isRestoring) return;
    setState(() => _isRestoring = true);
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    final authService = context.read<FirebaseAuthService>();
    final uid = authService.currentUser?.uid;

    bool success;
    if (_packages.isEmpty) {
      // Mock mode restore simulation
      success = true;
      if (uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).update({'isPro': true});
        } catch (e) {
          debugPrint("Failed to update isPro in Firestore: $e");
          success = false;
        }
      }
    } else {
      success = await RevenueCatService.restorePurchases();
      if (success && uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).update({'isPro': true});
        } catch (e) {
          debugPrint("Failed to update isPro in Firestore: $e");
        }
      }
    }

    if (mounted) {
      setState(() => _isRestoring = false);
      if (success) {
        HapticFeedback.heavyImpact();
        // Trigger cache refresh
        if (uid != null) {
          await authService.getCurrentUserProfile();
        }
        _showSuccessDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.get('upgradeFailed')),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    final l = AppLocalizations.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(LucideIcons.sparkles, color: Colors.amber, size: 28),
            const SizedBox(width: 12),
            Text(l.get('success'), style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(l.get('upgradeSuccess')),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context, true); // Return to settings/previous screen
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(l.get('ok')),
          ),
        ],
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
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.x, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isRestoring ? null : _handleRestore,
            child: _isRestoring
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber),
                  )
                : Text(
                    l.get('restorePurchases'),
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 1. Limit Breach Alert Banner
            if (widget.isLimitBreach)
              FadeInDown(
                duration: const Duration(milliseconds: 300),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  decoration: BoxDecoration(
                    color: Colors.red.withAlpha(25),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.redAccent.withAlpha(80), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.shieldAlert, color: Colors.redAccent, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.get('featureRequiresPro'),
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SizedBox(height: 10),

                  // ── Hero Crown Header Badge ────────────────────────────
                  Center(
                    child: FadeInDown(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF8C00).withAlpha(120),
                              blurRadius: 28,
                              spreadRadius: 4,
                            )
                          ],
                        ),
                        child: const Icon(LucideIcons.crown, color: Colors.white, size: 42),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Title & Urgency Badge ──────────────────────────────
                  Center(
                    child: FadeInUp(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF8C00).withAlpha(30),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFFF8C00).withAlpha(100)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.zap, color: Color(0xFFFF8C00), size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  l.locale.languageCode == 'uz'
                                      ? "🔥 Maxsus Taklif: Atigi \$2.99 / oy"
                                      : (l.locale.languageCode == 'ru'
                                          ? "🔥 Спец-предложение: Всего \$2.99 / мес"
                                          : "🔥 Launch Special: Only \$2.99 / mo"),
                                  style: const TextStyle(
                                    color: Color(0xFFFF8C00),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Eventure Pro",
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l.locale.languageCode == 'uz'
                                ? "Tadbirlarni boshqarish, AI imkoniyatlari va profilni yoritish uchun barcha cheklovlarni olib tashlang"
                                : (l.locale.languageCode == 'ru'
                                    ? "Снимите все ограничения для управления событиями, ИИ и уникального профиля"
                                    : "Unlock unlimited AI advice, 7 monthly events, VIP badges, and custom themes"),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Premium Benefits Feature Cards ─────────────────────
                  FadeInUp(
                    delay: const Duration(milliseconds: 100),
                    child: Column(
                      children: [
                        _buildFeatureCard(
                          icon: LucideIcons.bot,
                          iconColor: const Color(0xFF6366F1),
                          title: l.locale.languageCode == 'uz'
                              ? "Kuniga 10 ta AI Chat So'rovlari"
                              : (l.locale.languageCode == 'ru'
                                  ? "10 ИИ-запросов ежедневно"
                                  : "10 Daily AI Chat Queries"),
                          subtitle: l.locale.languageCode == 'uz'
                              ? "Shaxsiy event tavsiyalari, karyera va XP oshirish taktikalari"
                              : (l.locale.languageCode == 'ru'
                                  ? "Персональные рекомендации, рост XP и советы по карьере"
                                  : "Personalized event matches, XP speed-ups & career guidance"),
                        ),
                        _buildFeatureCard(
                          icon: LucideIcons.calendarPlus,
                          iconColor: const Color(0xFF10B981),
                          title: l.locale.languageCode == 'uz'
                              ? "Oyiga 7 ta Event Yaratish"
                              : (l.locale.languageCode == 'ru'
                                  ? "7 событий в месяц"
                                  : "Create up to 7 Events / Month"),
                          subtitle: l.locale.languageCode == 'uz'
                              ? "O'z jamiyatingizni va tadbirlaringizni barcha foydalanuvchilarga taqdim eting"
                              : (l.locale.languageCode == 'ru'
                                  ? "Организуйте мероприятия и привлекайте сотни участников"
                                  : "Organize events, collect responses, and reach thousands"),
                        ),
                        _buildFeatureCard(
                          icon: LucideIcons.sparkles,
                          iconColor: const Color(0xFFF59E0B),
                          title: l.locale.languageCode == 'uz'
                              ? "Eksklyuziv Oltin Stiker Badgelari"
                              : (l.locale.languageCode == 'ru'
                                  ? "Эксклюзивные стикер-значки"
                                  : "Exclusive VIP Sticker Badges"),
                          subtitle: l.locale.languageCode == 'uz'
                              ? "Ismingiz yonida turuvchi premium stikerlar bilan hab chatida va reytingda ajraling"
                              : (l.locale.languageCode == 'ru'
                                  ? "Выделяйтесь в чатах хабов и лидебордах премиум-значками"
                                  : "Stand out in leaderboards & hub chats with VIP name badges"),
                        ),
                        _buildFeatureCard(
                          icon: LucideIcons.palette,
                          iconColor: const Color(0xFFEC4899),
                          title: l.locale.languageCode == 'uz'
                              ? "8 xil Maxsus Rangli Mavzular"
                              : (l.locale.languageCode == 'ru'
                                  ? "8 уникальных цветовых тем"
                                  : "8 Custom App Color Palettes"),
                          subtitle: l.locale.languageCode == 'uz'
                              ? "Cyberpunk, Emerald, Violet, Gold va boshqa premium rang rejimlaridan foydalaning"
                              : (l.locale.languageCode == 'ru'
                                  ? "Cyberpunk, Emerald, Violet, Gold и другие дизайнерские темы"
                                  : "Cyberpunk, Emerald, Violet, Gold, and luxury color modes"),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Social Proof & Customer Reviews ──────────────────
                  FadeInUp(
                    delay: const Duration(milliseconds: 150),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.amber.withAlpha(50)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.star, color: Colors.amber, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                l.locale.languageCode == 'uz'
                                    ? "4.9/5 ⭐ 10,000+ A'zolar Baholashi"
                                    : (l.locale.languageCode == 'ru'
                                        ? "4.9/5 ⭐ Отзывы 10,000+ участников"
                                        : "4.9/5 ⭐ Trusted by 10,000+ Members"),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l.locale.languageCode == 'uz'
                                ? "💬 \"Eventure Pro bilan 2 haftada 150+ qatnashchi yig'dim va IT sohasi bo'yicha eng zo'r hab va eventlarni topdim!\""
                                : (l.locale.languageCode == 'ru'
                                    ? "💬 \"С Eventure Pro я собрал 150+ участников за 2 недели! ИИ-ассистент дает отличные советы.\""
                                    : "💬 \"With Eventure Pro, I hosted 3 tech events and grew my community by 150+ members! AI Chat is incredible.\""),
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "— Diyorbek K., Event Organizer & Pro Member",
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Pricing Plan Selector ──────────────────────────────
                  if (_isLoadingOfferings)
                    const Center(child: CircularProgressIndicator())
                  else if (_packages.isEmpty)
                    FadeInUp(
                      child: Column(
                        children: [
                          _buildMockPackageTile(
                            title: l.get('monthlyPlan'),
                            price: "\$2.99",
                            period: l.get('perMonth'),
                            isMonthly: true,
                          ),
                          const SizedBox(height: 12),
                          _buildMockPackageTile(
                            title: l.get('yearlyPlan'),
                            price: "\$29.99",
                            period: l.get('perYear'),
                            isMonthly: false,
                          ),
                        ],
                      ),
                    )
                  else
                    FadeInUp(
                      child: Column(
                        children: _packages.map((package) {
                          final isSelected = _selectedPackage == package;
                          final isMonthly = package.packageType == PackageType.monthly;
                          final title = isMonthly ? l.get('monthlyPlan') : l.get('yearlyPlan');
                          final price = package.storeProduct.priceString;
                          final period = isMonthly ? l.get('perMonth') : l.get('perYear');
                          
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                _selectedPackage = package;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? (isDark ? const Color(0xFF1E293B) : Colors.white)
                                    : (isDark ? const Color(0xFF1E293B).withAlpha(120) : Colors.white.withAlpha(180)),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFFFFB300) : Colors.grey.withAlpha(40),
                                  width: isSelected ? 2.0 : 1.0,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFFFB300).withAlpha(40),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        )
                                      ]
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected ? LucideIcons.checkCircle : LucideIcons.circle,
                                    color: isSelected ? const Color(0xFFFFB300) : Colors.grey,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: isSelected ? colorScheme.primary : null,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isMonthly ? l.get('billedMonthly') : l.get('billedYearly'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    price,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 20,
                                    ),
                                  ),
                                  Text(
                                    period,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 16),

                  // ── Trust & Security Badges ───────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.shieldCheck, color: Colors.grey.shade500, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        l.locale.languageCode == 'uz'
                            ? "Google Play orqali xavfsiz to'lov • Istalgan vaqtda bekor qilish"
                            : (l.locale.languageCode == 'ru'
                                ? "Безопасная оплата • Отмена в любой момент"
                                : "Secure Google Play Billing • Cancel Anytime"),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),

            // Purchase Button Area
            Padding(
              padding: const EdgeInsets.all(24),
              child: FadeInUp(
                duration: const Duration(milliseconds: 500),
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF8C00), Color(0xFFFFB300)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF8C00).withAlpha(100),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      )
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isPurchasing ? null : _handlePurchase,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    ),
                    child: _isPurchasing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            l.get('continueBtn'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withAlpha(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 30 : 10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(30),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.check, color: Colors.white, size: 12),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMockPackageTile({
    required String title,
    required String price,
    required String period,
    required bool isMonthly,
  }) {
    final isSelected = _isMockMonthlySelected == isMonthly;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l = AppLocalizations.of(context);
    
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          _isMockMonthlySelected = isMonthly;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFFFB300) : Colors.grey.withAlpha(40),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                     color: const Color(0xFFFFB300).withAlpha(40),
                     blurRadius: 12,
                     offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? LucideIcons.checkCircle : LucideIcons.circle,
              color: isSelected ? const Color(0xFFFFB300) : Colors.grey,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isMonthly ? l.get('billedMonthly') : l.get('billedYearly'),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            Text(
              period,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBillingErrorBottomSheet(dynamic error) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(50),
                blurRadius: 20,
                spreadRadius: 5,
              )
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withAlpha(80),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(LucideIcons.alertTriangle, color: Colors.redAccent, size: 28),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        "Billing Configuration Error",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  "Google Play Billing is not configured for this version of the application or account.",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "Error Details: ${error.toString()}",
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.redAccent.withAlpha(180),
                  ),
                ),
                const Divider(height: 32),
                const Text(
                  "Testing Release Track Requirements:",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                _buildChecklistItem(
                  "Internal or Closed Testing Track",
                  "Ensure your tester email account is explicitly added to the Tester List for the active track in Google Play Console."
                ),
                _buildChecklistItem(
                  "Package Signature Match",
                  "Verify that your app package matches com.oqimholding.eventure and is signed with the upload/release key registered in Google Play Console."
                ),
                _buildChecklistItem(
                  "Active Google Sandbox",
                  "Ensure you are logged into a Google account registered as a Licensed Tester on this specific testing device."
                ),
                _buildChecklistItem(
                  "Google Play Services",
                  "Google Play Store must be enabled, signed in, and running active payment profiles in the background."
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      "Understood",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChecklistItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.checkCircle, color: Colors.amber, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
