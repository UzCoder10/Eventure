import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class CountdownTimerWidget extends StatefulWidget {
  final DateTime registrationDeadline;
  final bool isDarkBackground;

  const CountdownTimerWidget({
    super.key,
    required this.registrationDeadline,
    this.isDarkBackground = true,
  });

  @override
  State<CountdownTimerWidget> createState() => _CountdownTimerWidgetState();
}

class _CountdownTimerWidgetState extends State<CountdownTimerWidget> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _calculateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _calculateRemaining();
        });
      }
    });
  }

  void _calculateRemaining() {
    _remaining = widget.registrationDeadline.difference(DateTime.now());
    if (_remaining.isNegative && _timer != null) {
      _timer!.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final isExpired = _remaining.isNegative;

    if (isExpired) {
      final expiredText = locale == 'uz'
          ? 'Ro\'yxatdan o\'tish muddati yakunlandi'
          : (locale == 'ru' ? 'Срок регистрации истек' : 'Registration deadline expired');

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.calendarX, color: Colors.red, size: 12),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                expiredText,
                style: const TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final minutes = _remaining.inMinutes % 60;
    final seconds = _remaining.inSeconds % 60;

    String timeText = '';
    if (days > 0) {
      timeText += '${days}d ';
    }
    timeText += '${hours.toString().padLeft(2, '0')}h ${minutes.toString().padLeft(2, '0')}m ${seconds.toString().padLeft(2, '0')}s';

    final containerBg = widget.isDarkBackground
        ? Colors.black.withValues(alpha: 0.6)
        : theme.colorScheme.primary.withValues(alpha: 0.1);
    final textColor = widget.isDarkBackground
        ? Colors.white
        : theme.colorScheme.primary;
    final iconColor = widget.isDarkBackground
        ? Colors.amber
        : theme.colorScheme.secondary;
    final borderColor = widget.isDarkBackground
        ? Colors.white.withValues(alpha: 0.15)
        : theme.colorScheme.primary.withValues(alpha: 0.2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.hourglass, color: iconColor, size: 12),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              timeText,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 10,
                fontFamily: 'monospace',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
