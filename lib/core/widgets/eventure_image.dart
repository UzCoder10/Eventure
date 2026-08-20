import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:lucide_icons/lucide_icons.dart';

String parseStorageUrl(String url) {
  if (url.trim().isEmpty) return url;
  // If legacy image links fetch from the old US pool, fallback parse it to Europe/UZ bucket eventure-uz
  if (url.contains('firebasestorage.googleapis.com') && !url.contains('eventure-uz')) {
    // Replace the legacy bucket (e.g. eventure-7788.appspot.com) with eventure-uz
    return url.replaceFirst(RegExp(r'/v0/b/[^/]+/'), '/v0/b/eventure-uz/');
  }
  return url;
}

Widget buildEventureImage({
  required String imageUrl,
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  Widget? errorWidget,
}) {
  final cleanUrl = parseStorageUrl(imageUrl);
  if (cleanUrl.isEmpty) {
    return errorWidget ?? Container(
      width: width,
      height: height,
      color: Colors.grey.withAlpha(20),
      child: const Icon(LucideIcons.image, color: Colors.grey),
    );
  }
  final calcMemWidth = (width != null && width > 0 && width.isFinite) ? (width * 2.5).toInt() : 800;
  return CachedNetworkImage(
    imageUrl: cleanUrl,
    fit: fit,
    width: width,
    height: height,
    memCacheWidth: calcMemWidth,
    maxWidthDiskCache: 800,
    placeholder: (context, url) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return Shimmer.fromColors(
        baseColor: isDark ? Colors.white.withAlpha(10) : Colors.black.withAlpha(10),
        highlightColor: isDark ? Colors.white.withAlpha(25) : Colors.black.withAlpha(20),
        child: Container(
          width: width,
          height: height,
          color: Colors.white,
        ),
      );
    },
    errorWidget: (context, url, error) => errorWidget ?? Container(
      width: width,
      height: height,
      color: Colors.grey.withAlpha(20),
      child: const Icon(LucideIcons.image, color: Colors.grey),
    ),
  );
}
