import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class GlassAvatar extends StatelessWidget {
  final String imageUrl;
  final String initials;
  final double radius;
  final VoidCallback? onTap;
  final Color? fallbackColor;

  const GlassAvatar({
    super.key,
    required this.imageUrl,
    required this.initials,
    this.radius = 24,
    this.onTap,
    this.fallbackColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final hasImage = imageUrl.startsWith('http');
    final avatarColor = fallbackColor ??
        (hasImage
            ? (isDark ? Colors.white.withValues(alpha: 0.1) : colorScheme.primary.withValues(alpha: 0.1))
            : (isDark ? colorScheme.primaryContainer : colorScheme.primary));

    Widget child;
    if (imageUrl.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: imageUrl,
        imageBuilder: (context, imageProvider) => Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            image: DecorationImage(
              image: imageProvider,
              fit: BoxFit.cover,
            ),
          ),
        ),
        placeholder: (context, url) => Container(
          decoration: const BoxDecoration(shape: BoxShape.circle),
          child: Center(
            child: SizedBox(
              width: radius * 0.5,
              height: radius * 0.5,
              child: const CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (context, url, error) => _buildInitials(colorScheme, isDark),
      );
    } else {
      child = _buildInitials(colorScheme, isDark);
    }

    Widget avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            color: avatarColor,
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: avatar,
      );
    }
    return avatar;
  }

  Widget _buildInitials(ColorScheme colorScheme, bool isDark) {
    final hasImage = imageUrl.startsWith('http');
    return Center(
      child: Text(
        initials.isNotEmpty ? initials : '?',
        style: TextStyle(
          color: hasImage 
            ? (isDark ? Colors.white : colorScheme.primary)
            : (isDark ? colorScheme.onPrimaryContainer : colorScheme.onPrimary),
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}
