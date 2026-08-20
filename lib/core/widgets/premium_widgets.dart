import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import '../models/user_model.dart';
import 'package:go_router/go_router.dart';
import 'glass_avatar.dart';

/// A gesture detector that provides a premium elastic/bounce scale animation
/// and native haptic feedback on tap.
class ElasticScaleFeedback extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleFactor;

  const ElasticScaleFeedback({
    super.key,
    required this.child,
    this.onTap,
    this.scaleFactor = 0.94,
  });

  @override
  State<ElasticScaleFeedback> createState() => _ElasticScaleFeedbackState();
}

class _ElasticScaleFeedbackState extends State<ElasticScaleFeedback>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      value: 1.0,
    );
    _scaleAnimation = Tween<double>(
      begin: widget.scaleFactor,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      _controller.reverse();
    }
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.onTap != null) {
      _controller.forward();
    }
  }

  void _onTapCancel() {
    if (widget.onTap != null) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: () {
        if (widget.onTap != null) {
          HapticFeedback.lightImpact();
          widget.onTap!();
        }
      },
      child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
    );
  }
}

/// A container that applies a luxury background gradient:
/// - Dark Mode: fluid Midnight Obsidian to Cyber Blue (`#0A0E1A` to `#121829`)
/// - Light Mode: smooth Ceramic finish (`#F8FAFC` to `#F1F5F9`)
class PremiumBackground extends StatelessWidget {
  final Widget child;

  const PremiumBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF090A0F), Color(0xFF0E0F17)]
              : const [Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: child,
    );
  }
}

/// A premium BackdropFilter glass container with customized border specularity
class GlassmorphicContainer extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final double borderRadius;
  final Color? borderColor;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;

  const GlassmorphicContainer({
    super.key,
    required this.child,
    this.blur = 12.0,
    this.opacity = 0.05,
    this.borderRadius = 24.0,
    this.borderColor,
    this.color,
    this.padding,
    this.margin,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final defaultColor =
        color ??
        (isDark
            ? const Color(0xFF090A0F).withValues(alpha: 0.65)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.7));

    final defaultBorderColor =
        borderColor ??
        (isDark ? const Color(0xFF1E2030) : const Color(0xFFE2E8F0));

    return Container(
      width: width,
      height: height,
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: defaultColor,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: defaultBorderColor, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Shimmering, animated glass podium card view for Leaderboard top 3
class ShimmerGlassPodiumCard extends StatelessWidget {
  final UserModel user;
  final int rank;
  final double height;
  final bool isMe;

  const ShimmerGlassPodiumCard({
    super.key,
    required this.user,
    required this.rank,
    required this.height,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    Color rankColor;
    IconData medalIcon;
    double avatarRadius;
    if (rank == 1) {
      rankColor = const Color(0xFFFFD700); // Gold
      medalIcon = LucideIcons.crown;
      avatarRadius = 28.0;
    } else if (rank == 2) {
      rankColor = const Color(0xFFC0C0C0); // Silver
      medalIcon = LucideIcons.award;
      avatarRadius = 24.0;
    } else {
      rankColor = const Color(0xFFCD7F32); // Bronze
      medalIcon = LucideIcons.award;
      avatarRadius = 22.0;
    }

    final initials = user.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return RepaintBoundary(
      child: ElasticScaleFeedback(
        onTap: () {
          context.push('/public-profile/${user.uid}');
        },
        child: Stack(
          children: [
            // Base Glass Card
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
                child: Container(
                  width: double.infinity,
                  height: height,
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? (isMe
                              ? colorScheme.primary.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.05))
                        : (isMe
                              ? colorScheme.primary.withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.55)),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isMe
                          ? colorScheme.primary
                          : rankColor.withValues(alpha: 0.6),
                      width: isMe ? 2.0 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: rankColor.withValues(
                          alpha: isDark ? 0.15 : 0.06,
                        ),
                        blurRadius: rank == 1 ? 16 : 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        medalIcon,
                        color: rankColor,
                        size: rank == 1 ? 26 : 20,
                      ),
                      const SizedBox(height: 6),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Hero(
                            tag: 'avatar_${user.uid}',
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: rankColor,
                                  width: rank == 1 ? 2.0 : 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: rankColor.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: GlassAvatar(
                                imageUrl: user.profileImageUrl,
                                initials: initials,
                                radius: avatarRadius,
                              ),
                            ),
                          ),
                          if (user.isUserPremiumOrUnlocked)
                            Positioned(
                              top: -4,
                              left: -4,
                              child: user.isAdminBypass
                                  ? Shimmer.fromColors(
                                      baseColor: const Color(0xFFFFD700),
                                      highlightColor: const Color(0xFFFFF9D0),
                                      child: const Icon(
                                        Icons.verified,
                                        color: Color(0xFFFFD700),
                                        size: 16,
                                      ),
                                    )
                                  : buildLeaderboardSticker(
                                      user.stickerBadgeToken.isNotEmpty
                                          ? user.stickerBadgeToken
                                          : 'verified',
                                    ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user.fullName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: rank == 1 ? 13 : 11,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.zap,
                              size: 10,
                              color: colorScheme.secondary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${user.totalExpPoints}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                                color: colorScheme.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Shimmer.fromColors(
                  baseColor: Colors.transparent,
                  highlightColor: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.28),
                  period: const Duration(seconds: 3),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(24),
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
}

/// Shimmering, animated glass list card view for Leaderboard and Superadmins
class ShimmerGlassListCard extends StatelessWidget {
  final UserModel user;
  final int rank;
  final bool isMe;

  const ShimmerGlassListCard({
    super.key,
    required this.user,
    required this.rank,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final initials = user.fullName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    Color? rankColor;
    if (rank == 1) rankColor = const Color(0xFFFFD700);
    if (rank == 2) rankColor = const Color(0xFFC0C0C0);
    if (rank == 3) rankColor = const Color(0xFFCD7F32);

    final isSuperadmin = user.isAdminBypass;
    final borderColor = isSuperadmin
        ? Colors.purpleAccent.withValues(alpha: 0.6)
        : (isMe
              ? colorScheme.primary
              : (rankColor != null
                    ? rankColor.withValues(alpha: 0.5)
                    : Colors.grey.withValues(alpha: 0.15)));

    Widget avatarWidget = GlassAvatar(
      imageUrl: user.profileImageUrl,
      initials: initials,
      radius: 22,
    );

    if (isSuperadmin) {
      avatarWidget = CosmicAuraWidget(child: avatarWidget);
    }

    final showBadge = user.isUserPremiumOrUnlocked;

    return RepaintBoundary(
      child: ElasticScaleFeedback(
        onTap: () {
          context.push('/public-profile/${user.uid}');
        },
        child: Stack(
          children: [
            // Base Glass Card
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? (isMe
                          ? colorScheme.primary.withValues(alpha: 0.2)
                          : colorScheme.surface.withValues(alpha: 0.85))
                    : (isMe
                          ? colorScheme.primary.withValues(alpha: 0.12)
                          : colorScheme.surface.withValues(alpha: 0.85)),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: borderColor,
                  width: isMe || isSuperadmin ? 2.0 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                  if (isSuperadmin)
                    BoxShadow(
                      color: Colors.purple.withValues(
                        alpha: isDark ? 0.2 : 0.08,
                      ),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    if (user.role == 'organizer')
                      Positioned(
                        top: 0,
                        right: 0,
                        child: ClipPath(
                          clipper: NotchClipper(),
                          child: Container(
                            width: 60,
                            height: 24,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorScheme.primary,
                                  colorScheme.primary.withValues(alpha: 0.8),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              child: Text(
                                '#$rank',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: isSuperadmin
                                      ? Colors.purpleAccent
                                      : (rankColor ??
                                            (isDark
                                                ? Colors.grey.shade400
                                                : const Color(0xFF0F172A))),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Hero(
                                  tag: 'avatar_${user.uid}',
                                  child: avatarWidget,
                                ),
                                if (showBadge)
                                  Positioned(
                                    top: -2,
                                    left: -2,
                                    child: isSuperadmin
                                        ? Shimmer.fromColors(
                                            baseColor: const Color(0xFFFFD700),
                                            highlightColor: const Color(
                                              0xFFFFF9D0,
                                            ),
                                            child: const Icon(
                                              Icons.verified,
                                              color: Color(0xFFFFD700),
                                              size: 16,
                                            ),
                                          )
                                        : buildLeaderboardSticker(
                                            user.stickerBadgeToken.isNotEmpty
                                                ? user.stickerBadgeToken
                                                : 'verified',
                                          ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.fullName,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (isSuperadmin)
                                    Text(
                                      'SUPERADMIN',
                                      style: TextStyle(
                                        color: Colors.purpleAccent.shade100,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.secondary.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.zap,
                                    size: 14,
                                    color: colorScheme.secondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${user.totalExpPoints}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Shimmer Effect Overlay
            Positioned.fill(
              child: IgnorePointer(
                child: Shimmer.fromColors(
                  baseColor: Colors.transparent,
                  highlightColor: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.24),
                  period: const Duration(seconds: 3),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(24),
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
}

Widget buildLeaderboardSticker(String token) {
  const stickerOptions = [
    {
      'token': 'verified',
      'icon': Icons.verified,
      'label': 'Verified',
      'color': 0xFF1D9BF0,
    },
    {
      'token': 'star',
      'icon': Icons.star_rounded,
      'label': 'Star',
      'color': 0xFFFFD700,
    },
    {
      'token': 'crown',
      'icon': Icons.workspace_premium,
      'label': 'Crown',
      'color': 0xFFFFA500,
    },
    {
      'token': 'fire',
      'icon': Icons.local_fire_department_rounded,
      'label': 'Fire',
      'color': 0xFFFF4500,
    },
    {
      'token': 'diamond',
      'icon': Icons.diamond_rounded,
      'label': 'Diamond',
      'color': 0xFF00C8FF,
    },
  ];
  if (token.isEmpty) return const SizedBox.shrink();
  final opt = stickerOptions.firstWhere(
    (o) => o['token'] == token,
    orElse: () => stickerOptions.first,
  );
  return Icon(
    opt['icon'] as IconData,
    color: Color(opt['color'] as int),
    size: 16,
  );
}

class NotchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.35, 0); // start at top, 35% from left
    path.lineTo(size.width, 0); // top right
    path.lineTo(size.width, size.height); // bottom right
    path.lineTo(0, size.height); // bottom left (sloped)
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Cosmic Aura Widget for active Superadmins
class CosmicAuraWidget extends StatefulWidget {
  final Widget child;
  const CosmicAuraWidget({super.key, required this.child});

  @override
  State<CosmicAuraWidget> createState() => _CosmicAuraWidgetState();
}

class _CosmicAuraWidgetState extends State<CosmicAuraWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: const [
                Colors.purple,
                Colors.blue,
                Colors.cyan,
                Colors.green,
                Colors.yellow,
                Colors.orange,
                Colors.red,
                Colors.purple,
              ],
              transform: GradientRotation(_controller.value * 2 * 3.14159),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withValues(alpha: 0.5),
                blurRadius: 8.0,
                spreadRadius: 1.0,
              ),
              BoxShadow(
                color: Colors.cyan.withValues(alpha: 0.4),
                blurRadius: 12.0,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
