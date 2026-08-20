import 'dart:io';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../services/firebase_auth_service.dart';

class CertificatePreviewDialog {
  static void show(
    BuildContext context, {
    required String eventTitle,
    required String attendeeName,
    required String signatureHash,
    required String dateStr,
  }) {
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final certificateKey = GlobalKey();

    final userModel = context.read<FirebaseAuthService>().cachedUserProfile;
    final finalAttendeeName = (userModel?.fullName != null && userModel!.fullName.isNotEmpty)
        ? userModel.fullName
        : attendeeName;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final dialogTheme = Theme.of(ctx);
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(16),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              RepaintBoundary(
                key: certificateKey,
                child: Container(
                  width: 320,
                  height: 420,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E2C) : const Color(0xFFFCFBF7),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: CertificatePainter(
                      title: l.get('certificateOfAttendance'),
                      name: finalAttendeeName,
                      eventTitle: eventTitle,
                      dateStr: dateStr,
                      securityHash: signatureHash,
                      certifiedLabel: l.get('certifyThat'),
                      hasAttendedLabel: l.get('hasAttendedEvent'),
                      isDark: isDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _triggerSaveToGallery(context, certificateKey);
                      },
                      icon: const Icon(LucideIcons.download, size: 16),
                      label: const Text('Download'),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: dialogTheme.colorScheme.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await _shareCertificate(context, certificateKey, attendeeName, eventTitle);
                      },
                      icon: const Icon(LucideIcons.share2, size: 16),
                      label: const Text('Share'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: dialogTheme.colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    l.get('close'),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.grey[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static Future<void> _triggerSaveToGallery(BuildContext context, GlobalKey key) async {
    HapticFeedback.mediumImpact();
    final l = AppLocalizations.of(context);
    try {
      // Request gallery access via Gal on mobile
      if (Platform.isAndroid || Platform.isIOS) {
        final hasAccess = await Gal.hasAccess();
        if (!hasAccess) {
          final granted = await Gal.requestAccess();
          if (!context.mounted) return;
          if (!granted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Gallery permission denied.')),
            );
            return;
          }
        }
      }

      final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();
      if (pngBytes == null) return;

      final fileName = 'Eventure_Certificate_${DateTime.now().millisecondsSinceEpoch}.png';
      String savePath = '';

      if (Platform.isAndroid || Platform.isIOS) {
        // Write to temp file, then save to gallery via Gal
        final tempDir = Directory.systemTemp;
        final tempFile = File('${tempDir.path}/$fileName');
        await tempFile.writeAsBytes(pngBytes);
        await Gal.putImage(tempFile.path);
        savePath = 'Gallery';
        // Clean up temp file
        try { await tempFile.delete(); } catch (_) {}
      } else {
        final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '';
        final downloadsPath = '$home\\Downloads';
        final downloadsDir = Directory(downloadsPath);
        if (await downloadsDir.exists()) {
          final file = File('$downloadsPath\\$fileName');
          await file.writeAsBytes(pngBytes);
          savePath = file.path;
        } else {
          final tempDir = Directory.systemTemp;
          final file = File('${tempDir.path}\\$fileName');
          await file.writeAsBytes(pngBytes);
          savePath = file.path;
        }
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(LucideIcons.checkCircle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.get('certificateSaved'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${l.get('certificateSavedDesc')} (${savePath.length > 30 ? "...${savePath.substring(savePath.length - 27)}" : savePath})', style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      debugPrint('Error generating certificate image: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save certificate: $e'),
          backgroundColor: Colors.red.shade600,
        ),
      );
    }
  }

  static Future<void> _shareCertificate(BuildContext context, GlobalKey key, String attendeeName, String eventTitle) async {
    HapticFeedback.mediumImpact();
    try {
      final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData?.buffer.asUint8List();
      if (pngBytes == null) return;

      final tempDir = Directory.systemTemp;
      final fileName = 'Eventure_Certificate_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(pngBytes);

      final xFile = XFile(file.path, mimeType: 'image/png');
      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: 'I just completed "$eventTitle" on Eventure! Check out my certificate of attendance.',
          subject: 'Eventure Certificate of Attendance',
        ),
      );

      Future.delayed(const Duration(seconds: 5), () async {
        try { if (await file.exists()) await file.delete(); } catch (_) {}
      });
    } catch (e) {
      debugPrint('Error sharing certificate: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share certificate: $e'), backgroundColor: Colors.red.shade600),
      );
    }
  }
}

class CertificatePainter extends CustomPainter {
  final String title;
  final String name;
  final String eventTitle;
  final String dateStr;
  final String securityHash;
  final String certifiedLabel;
  final String hasAttendedLabel;
  final bool isDark;

  CertificatePainter({
    required this.title,
    required this.name,
    required this.eventTitle,
    required this.dateStr,
    required this.securityHash,
    required this.certifiedLabel,
    required this.hasAttendedLabel,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw rich gradient background
    final bgRect = Offset.zero & size;
    final bgPaint = Paint();
    if (isDark) {
      bgPaint.shader = ui.Gradient.linear(
        Offset(0, 0),
        Offset(size.width, size.height),
        [
          const Color(0xFF0F0F12),
          const Color(0xFF1B1B22),
          const Color(0xFF121215),
        ],
      );
    } else {
      bgPaint.shader = ui.Gradient.linear(
        Offset(0, 0),
        Offset(size.width, size.height),
        [
          const Color(0xFFFCFAF2),
          const Color(0xFFF4EFE0),
          const Color(0xFFECE7D5),
        ],
      );
    }
    canvas.drawRect(bgRect, bgPaint);

    // 2. Subtle Concentric Geometric Watermarks (Diamond / Security line grid)
    final watermarkPaint = Paint()
      ..color = isDark ? const Color(0xFFD4AF37).withAlpha(8) : const Color(0xFFC59B27).withAlpha(5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (int i = 1; i <= 6; i++) {
      canvas.save();
      canvas.rotate(i * 15 * 3.14159 / 180);
      final side = 80.0 + (i * 25.0);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: side, height: side), watermarkPaint);
      canvas.restore();
    }
    canvas.restore();

    // 3. Gold Metallic Gradient for Borders
    final goldGradientShader = ui.Gradient.linear(
      Offset(0, 0),
      Offset(size.width, size.height),
      [
        const Color(0xFFD4AF37), // Metallic Gold
        const Color(0xFFF3E5AB), // Light Gold
        const Color(0xFFAA7C11), // Dark Gold
        const Color(0xFFD4AF37),
      ],
    );

    final borderPaint = Paint()
      ..shader = goldGradientShader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    // Outer nested border
    canvas.drawRect(Rect.fromLTWH(15, 15, size.width - 30, size.height - 30), borderPaint);

    // Inner thin nested border
    final innerBorderPaint = Paint()
      ..shader = goldGradientShader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRect(Rect.fromLTWH(22, 22, size.width - 44, size.height - 44), innerBorderPaint);

    // 4. Elegant Corner Brackets / Ornaments
    final cornerPaint = Paint()
      ..shader = goldGradientShader
      ..style = PaintingStyle.fill;
    
    void drawLCorner(double cx, double cy, double rx, double ry) {
      final path = Path();
      path.moveTo(cx, cy);
      path.lineTo(cx + rx, cy);
      path.lineTo(cx + rx, cy + ry * 0.2);
      path.lineTo(cx + rx * 0.2, cy + ry * 0.2);
      path.lineTo(cx + rx * 0.2, cy + ry);
      path.lineTo(cx, cy + ry);
      path.close();
      canvas.drawPath(path, cornerPaint);
    }

    const cornerSize = 18.0;
    // Top-Left
    drawLCorner(18, 18, cornerSize, cornerSize);
    // Top-Right
    drawLCorner(size.width - 18, 18, -cornerSize, cornerSize);
    // Bottom-Left
    drawLCorner(18, size.height - 18, cornerSize, -cornerSize);
    // Bottom-Right
    drawLCorner(size.width - 18, size.height - 18, -cornerSize, -cornerSize);

    // 5. Luxury Gold Seal / Emblem
    final sealCenter = Offset(size.width * 0.80, size.height * 0.80);
    
    // Draw seal ribbons (two hanging ribbons)
    final ribbonPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(sealCenter.dx - 15, sealCenter.dy),
        Offset(sealCenter.dx + 15, sealCenter.dy + 40),
        [
          const Color(0xFF9A7B1C),
          const Color(0xFFD4AF37),
        ],
      )
      ..style = PaintingStyle.fill;
    
    final ribbon1 = Path();
    ribbon1.moveTo(sealCenter.dx - 12, sealCenter.dy + 10);
    ribbon1.lineTo(sealCenter.dx - 22, sealCenter.dy + 40);
    ribbon1.lineTo(sealCenter.dx - 12, sealCenter.dy + 35);
    ribbon1.lineTo(sealCenter.dx - 2, sealCenter.dy + 40);
    ribbon1.lineTo(sealCenter.dx - 2, sealCenter.dy + 10);
    ribbon1.close();
    canvas.drawPath(ribbon1, ribbonPaint);

    final ribbon2 = Path();
    ribbon2.moveTo(sealCenter.dx + 2, sealCenter.dy + 10);
    ribbon2.lineTo(sealCenter.dx + 2, sealCenter.dy + 40);
    ribbon2.lineTo(sealCenter.dx + 12, sealCenter.dy + 35);
    ribbon2.lineTo(sealCenter.dx + 22, sealCenter.dy + 40);
    ribbon2.lineTo(sealCenter.dx + 12, sealCenter.dy + 10);
    ribbon2.close();
    canvas.drawPath(ribbon2, ribbonPaint);

    // Draw main seal circle (scalloped edge)
    final sealBackPaint = Paint()
      ..shader = goldGradientShader
      ..style = PaintingStyle.fill;
    
    final sealPath = Path();
    const int pointsCount = 24;
    for (int i = 0; i < pointsCount; i++) {
      final double angle = (i * 2 * 3.14159) / pointsCount;
      final double radius = (i % 2 == 0) ? 22.0 : 18.0;
      final double x = sealCenter.dx + radius * math.cos(angle);
      final double y = sealCenter.dy + radius * math.sin(angle);
      if (i == 0) {
        sealPath.moveTo(x, y);
      } else {
        sealPath.lineTo(x, y);
      }
    }
    sealPath.close();
    canvas.drawPath(sealPath, sealBackPaint);

    // Inner gold circle
    final sealInnerPaint = Paint()
      ..color = isDark ? const Color(0xFF1B1B22) : const Color(0xFFFCFAF2)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(sealCenter, 14.0, sealInnerPaint);

    // Gold monogram star in center of seal
    final starPaint = Paint()
      ..shader = goldGradientShader
      ..style = PaintingStyle.fill;
    final starPath = Path();
    for (int i = 0; i < 5; i++) {
      final double angle = -3.14159 / 2 + (i * 4 * 3.14159) / 5;
      final double x = sealCenter.dx + 8.0 * math.cos(angle);
      final double y = sealCenter.dy + 8.0 * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();
    canvas.drawPath(starPath, starPaint);

    // 6. Typography & Text Drawing
    final textStyleColor = isDark ? Colors.white : const Color(0xFF232323);
    final subtextColor = isDark ? const Color(0xFFA0A0AB) : const Color(0xFF5F5F6A);
    final goldColor = isDark ? const Color(0xFFE5A93B) : const Color(0xFFB58A17);

    // Header Title
    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.15,
      title.toUpperCase(),
      TextStyle(
        color: goldColor,
        fontSize: 15,
        fontWeight: FontWeight.w900,
        fontFamily: 'Georgia',
        letterSpacing: 2.0,
        shadows: [
          Shadow(
            color: Colors.black.withAlpha(isDark ? 120 : 30),
            offset: const Offset(0, 1),
            blurRadius: 2,
          )
        ],
      ),
      size.width - 80,
    );

    // Certified statement label
    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.24,
      certifiedLabel,
      TextStyle(
        color: subtextColor,
        fontSize: 12,
        fontStyle: FontStyle.italic,
        fontFamily: 'Georgia',
      ),
      size.width - 80,
    );

    // Recipient Name (Beautiful luxury styling with serif font & gold shadow)
    final nameBoxPaint = Paint()
      ..color = isDark ? Colors.white.withAlpha(5) : Colors.black.withAlpha(3)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.38), width: size.width - 70, height: 44),
        const Radius.circular(8),
      ),
      nameBoxPaint,
    );

    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.38,
      name,
      TextStyle(
        color: textStyleColor,
        fontSize: 22,
        fontWeight: FontWeight.bold,
        fontFamily: 'Georgia',
        letterSpacing: 0.5,
        shadows: [
          Shadow(
            color: goldColor.withAlpha(80),
            offset: const Offset(0, 2),
            blurRadius: 4,
          )
        ],
      ),
      size.width - 80,
    );

    // "has actively attended the event"
    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.49,
      hasAttendedLabel,
      TextStyle(
        color: subtextColor,
        fontSize: 12,
        fontFamily: 'Georgia',
      ),
      size.width - 80,
    );

    // Event Title (Stately Serif Header)
    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.59,
      eventTitle,
      TextStyle(
        color: goldColor,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        fontFamily: 'Georgia',
        fontStyle: FontStyle.italic,
      ),
      size.width - 80,
    );

    // Date
    _drawText(
      canvas,
      size.width / 2,
      size.height * 0.69,
      dateStr,
      TextStyle(
        color: textStyleColor,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        fontFamily: 'Georgia',
        letterSpacing: 0.5,
      ),
      size.width - 80,
    );

    // Divider Line
    final linePaint = Paint()
      ..shader = goldGradientShader
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(60, size.height * 0.75), Offset(size.width - 60, size.height * 0.75), linePaint);

    // Monospace Security Hash Code at the bottom
    _drawText(
      canvas,
      size.width * 0.42, // Offset to the left of the seal
      size.height * 0.82,
      "VERIFIED CERTIFICATE HASH",
      TextStyle(
        color: subtextColor.withAlpha(200),
        fontSize: 7,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.0,
      ),
      size.width - 150,
    );

    _drawText(
      canvas,
      size.width * 0.42,
      size.height * 0.86,
      securityHash,
      TextStyle(
        color: textStyleColor.withAlpha(150),
        fontSize: 8,
        fontFamily: 'monospace',
        letterSpacing: 0.5,
      ),
      size.width - 150,
    );
  }

  void _drawText(Canvas canvas, double cx, double cy, String text, TextStyle style, double maxWidth) {
    final textSpan = TextSpan(text: text, style: style);
    final textPainter = TextPainter(
      text: textSpan,
      textAlign: TextAlign.center,
      textDirection: ui.TextDirection.ltr,
    );
    textPainter.layout(maxWidth: maxWidth);
    final offset = Offset(cx - textPainter.width / 2, cy - textPainter.height / 2);
    textPainter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
