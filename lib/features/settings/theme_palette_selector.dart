import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../core/theme_controller.dart';
import '../../core/services/firebase_auth_service.dart';

class ThemePaletteSelectorSheet extends StatelessWidget {
  const ThemePaletteSelectorSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ThemePaletteSelectorSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme         = Theme.of(context);
    final colorScheme   = theme.colorScheme;
    final controller    = context.watch<ThemeController>();
    final authService   = context.read<FirebaseAuthService>();
    final user          = authService.cachedUserProfile;
    final isUnlocked    = user?.isUserPremiumOrUnlocked == true;
    final isDark        = theme.brightness == Brightness.dark;
    final locale        = Localizations.localeOf(context).languageCode;

    String label(String key) {
      if (key == 'title') {
        if (locale == 'uz') return 'Mavzu rangi';
        if (locale == 'ru') return 'Тема оформления';
        return 'Theme Palette';
      }
      if (key == 'subtitle') {
        if (locale == 'uz') return 'Ilovani o\'z rangingizda sozlang';
        if (locale == 'ru') return 'Персонализируйте интерфейс';
        return 'Personalize your experience';
      }
      if (key == 'free') {
        if (locale == 'uz') return 'Bepul';
        if (locale == 'ru') return 'Бесплатно';
        return 'Free';
      }
      if (key == 'premiumOnly') {
        if (locale == 'uz') return 'Premium';
        if (locale == 'ru') return 'Только Premium';
        return 'Premium Only';
      }
      return key;
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      builder: (_, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF12131C) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(60),
                blurRadius: 32,
                offset: const Offset(0, -8),
              )
            ],
          ),
          child: Column(
            children: [
              // ── Handle ──────────────────────────────────────────────────
              const SizedBox(height: 12),
              Container(
                width: 42, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withAlpha(80),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withAlpha(20),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.palette_rounded,
                          color: colorScheme.primary, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label('title'),
                            style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w900)),
                        Text(label('subtitle'),
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Divider(color: Colors.grey.withAlpha(40)),
              // ── Palette Grid ────────────────────────────────────────────
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: AppPalette.all.map((paletteName) {
                    final isFree     = paletteName == AppPalette.midnightNavy;
                    final canSelect  = isFree || isUnlocked;
                    final isSelected = controller.palette == paletteName;
                    final accent     = AppTheme.getPaletteAccent(paletteName);
                    final base       = AppTheme.getPaletteBase(paletteName);
                    final structure  = AppTheme.getPaletteStructure(paletteName);

                    return GestureDetector(
                      onTap: canSelect
                          ? () {
                              HapticFeedback.lightImpact();
                              controller.setPalette(paletteName);
                            }
                          : () {
                              HapticFeedback.heavyImpact();
                              Navigator.pop(context);
                              context.push('/premium-paywall');
                            },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withAlpha(isSelected ? 12 : 6)
                              : Colors.black.withAlpha(isSelected ? 8 : 3),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? accent
                                : Colors.grey.withAlpha(40),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Swatch preview
                            _PaletteSwatchPreview(
                              base: base,
                              structure: structure,
                              accent: accent,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        paletteName,
                                        style: TextStyle(
                                          fontWeight: isSelected
                                              ? FontWeight.w900
                                              : FontWeight.bold,
                                          fontSize: 16,
                                          color: isSelected
                                              ? accent
                                              : theme.textTheme.bodyLarge
                                                  ?.color,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (!canSelect)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withAlpha(30),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color:
                                                    Colors.amber.withAlpha(80)),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.lock_rounded,
                                                  size: 11,
                                                  color: Colors.amber),
                                              const SizedBox(width: 3),
                                              Text(label('premiumOnly'),
                                                  style: const TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.amber,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                            ],
                                          ),
                                        )
                                      else if (isFree)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.green.withAlpha(25),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(label('free'),
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.green.shade600,
                                                  fontWeight:
                                                      FontWeight.bold)),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  _paletteDescription(paletteName, locale),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle_rounded,
                                  color: accent, size: 24)
                            else
                              Icon(Icons.radio_button_unchecked_rounded,
                                  color: Colors.grey.shade400, size: 24),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _paletteDescription(String palette, String locale) {
    final Map<String, Map<String, String>> descriptions = {
      AppPalette.midnightNavy: {
        'uz': 'Premium qorong\'u ko\'k rejim — ijtimoiy tarmoq uchun ideal',
        'ru': 'Темно-синий премиум режим для социальных сетей',
        'en': 'Deep midnight blue — ultimate social dark mode',
      },
      AppPalette.duolingo: {
        'uz': 'Yorqin yashil va oq — Duolingo uslubida jonli interfeys',
        'ru': 'Яркий зелёный с белым — живой интерфейс в стиле Duolingo',
        'en': 'Vibrant green & white — gamified social style',
      },
      AppPalette.nordicMinimal: {
        'uz': 'Flagman telefonlar uslubida monoxrom minimalizm',
        'ru': 'Монохромный минимализм флагманских смартфонов',
        'en': 'Monochrome flagship smartphone minimal aesthetic',
      },
      AppPalette.sakura: {
        'uz': 'Muloyim pushti ohanglar — zamonaviy moda interfeysi',
        'ru': 'Нежные розовые тона — изящный fashion-интерфейс',
        'en': 'Soft rose tones — elegant feminine layout optimized',
      },
    };
    final desc = descriptions[palette]?[locale] ??
        descriptions[palette]?['en'] ??
        '';
    return Text(desc,
        style: TextStyle(color: Colors.grey.shade500, fontSize: 12));
  }
}

// ─── Swatch Preview (60-30-10) ───────────────────────────────────────────────
class _PaletteSwatchPreview extends StatelessWidget {
  final Color base;
  final Color structure;
  final Color accent;

  const _PaletteSwatchPreview({
    required this.base,
    required this.structure,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Column(
          children: [
            // 60% base
            Expanded(
              flex: 6,
              child: Row(
                children: [
                  Expanded(flex: 7, child: Container(color: base)),
                  // 30% structure strip
                  Expanded(flex: 3, child: Container(color: structure)),
                ],
              ),
            ),
            // 10% accent strip
            Container(height: 8, color: accent),
          ],
        ),
      ),
    );
  }
}
