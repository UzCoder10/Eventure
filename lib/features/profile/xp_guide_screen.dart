import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/firebase_auth_service.dart';

class XpGuideScreen extends StatelessWidget {
  const XpGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Reactively watch for cached user profile changes
    final authService = context.watch<FirebaseAuthService>();
    final user = authService.cachedUserProfile;

    final isProfileCompleted = user?.hasEarnedProfileXp == true;
    final isFirstHubFindCompleted = user?.hasEarnedFirstHubFindXp == true;
    final isJoinHubCompleted = user?.hasEarnedJoinHubXp == true;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(l.get('levelUpGuide'), style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
        iconTheme: IconThemeData(color: theme.colorScheme.primary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF12131C) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDark ? const Color(0xFF1E2030) : const Color(0xFFE2E8F0), width: 1.5),
            ),
            child: Column(
              children: [
                const Icon(LucideIcons.zap, size: 48, color: Color(0xFFD97706)),
                const SizedBox(height: 16),
                Text(
                  l.get('xpMotivationText'),
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Text(l.get('howToEarnXp'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: theme.textTheme.bodyLarge?.color)),
          const SizedBox(height: 16),
          
          _buildActionCard(
            context,
            icon: LucideIcons.userCheck,
            title: l.get('completeProfile'),
            xp: '+50 XP',
            isCompleted: isProfileCompleted,
            onTap: () {
              if (user != null) {
                context.push('/edit-profile', extra: user);
              }
            },
          ),
          _buildActionCard(
            context,
            icon: LucideIcons.compass,
            title: l.get('findFirstEvent'),
            xp: '+20 XP',
            isCompleted: isFirstHubFindCompleted,
            onTap: () => context.go('/search'), // Redirect to search as per re-indexing branch requirements
          ),
          _buildActionCard(
            context,
            icon: LucideIcons.users,
            title: l.get('joinAHub'),
            xp: '+10 XP',
            isCompleted: isJoinHubCompleted,
            onTap: () => context.go('/hubs'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String xp,
    required bool isCompleted,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? const Color(0xFF1E2030) : const Color(0xFFE2E8F0), width: 1.5),
      ),
      color: theme.cardColor,
      child: Material(color: Colors.transparent, child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(xp, style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.bold, fontSize: 14)),
        trailing: isCompleted
            ? OutlinedButton.icon(
                onPressed: null, // Disabled completed state
                icon: const Icon(Icons.check_circle, color: Colors.green),
                label: Text(
                  AppLocalizations.of(context).get('completed'),
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.green),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              )
            : ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(AppLocalizations.of(context).get('goBtn')),
              ),
      )),
    );
  }
}
