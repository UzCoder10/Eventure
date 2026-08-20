import 'package:flutter/material.dart';
import '../../../core/models/event.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/eventure_image.dart';
import 'countdown_timer_widget.dart';

class EventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;
  final bool isHosting;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.isHosting = false,
    this.onEdit,
    this.onDelete,
  });

  String _formatDate(DateTime date) {
    final List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    // Determine tag colors based on category
    Color tagColor = colorScheme.primary;
    final catLower = event.category.toLowerCase();
    if (catLower == 'debate' || catLower == 'education & science') {
      tagColor = Colors.teal.shade500;
    } else if (catLower == 'volunteering' ||
        catLower == 'volunteering & community') {
      tagColor = Colors.green.shade600;
    } else if (catLower == 'sport' || catLower == 'sport & health') {
      tagColor = Colors.red.shade500;
    } else if (catLower == 'arts' || catLower == 'art & culture') {
      tagColor = Colors.purple.shade500;
    } else if (catLower == 'business' || catLower == 'business & startups') {
      tagColor = colorScheme.secondary;
    } else if (catLower == 'entertainment & media') {
      tagColor = Colors.pink.shade500;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.cardColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        splashColor: tagColor.withAlpha(25),
        highlightColor: tagColor.withAlpha(15),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Placeholder / Image
              Hero(
                tag: 'event_image_${event.id}',
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: tagColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: event.imageUrl.startsWith('http')
                        ? CachedNetworkImage(
                            imageUrl: event.imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    tagColor,
                                  ),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Icon(
                                _getCategoryIcon(event.category),
                                color: tagColor,
                                size: 32,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              _getCategoryIcon(event.category),
                              color: tagColor,
                              size: 32,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((event.eventType == 'ExternalLink' ||
                            event.eventType == 'Announcement') &&
                        event.registrationDeadline != null) ...[
                      CountdownTimerWidget(
                        registrationDeadline: event.registrationDeadline!,
                        isDarkBackground: false,
                      ),
                      const SizedBox(height: 8),
                    ],
                    // Title
                    Text(
                      event.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    // Location Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            event.displayLocation,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey.shade700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Date Time Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.calendar,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _formatDate(event.date) +
                                (event.localStartTime != null
                                    ? ' • ${event.localStartTime}'
                                    : ''),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Footer Tags
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tagColor.withAlpha(20),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              l.getCategoryName(event.category).toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: tagColor,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (isHosting)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (onEdit != null || onDelete != null)
                                  PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') onEdit?.call();
                                      if (value == 'delete') onDelete?.call();
                                    },
                                    icon: const Icon(
                                      LucideIcons.moreVertical,
                                      size: 20,
                                      color: Colors.grey,
                                    ),
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(LucideIcons.edit3, size: 18),
                                            SizedBox(width: 8),
                                            Text(l.get('edit')),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              LucideIcons.trash2,
                                              color: Colors.red,
                                              size: 18,
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              l.get('delete'),
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                InkWell(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    context.push(
                                      '/scan-event/${event.id}',
                                      extra: event.title,
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondary,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          LucideIcons.scanLine,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          l.get('scanNext'),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else if (event.organizerName.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: theme.cardColor.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: tagColor.withAlpha(50),
                                    ),
                                    child: ClipOval(
                                      child:
                                          event.organizationLogoUrl.startsWith(
                                            'http',
                                          )
                                          ? buildEventureImage(
                                              imageUrl:
                                                  event.organizationLogoUrl,
                                              fit: BoxFit.cover,
                                              errorWidget: Icon(
                                                LucideIcons.building,
                                                size: 10,
                                                color: tagColor,
                                              ),
                                            )
                                          : Icon(
                                              LucideIcons.building,
                                              size: 10,
                                              color: tagColor,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${l.get("createdBy")} ${event.organizerName}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'it & technology':
      case 'stem':
        return LucideIcons.laptop;
      case 'business & startups':
      case 'business':
        return LucideIcons.briefcase;
      case 'sport & health':
      case 'sport':
        return LucideIcons.dribbble;
      case 'art & culture':
      case 'arts':
        return LucideIcons.palette;
      case 'education & science':
      case 'debate':
        return LucideIcons.graduationCap;
      case 'volunteering & community':
      case 'volunteering':
        return LucideIcons.heartHandshake;
      case 'entertainment & media':
        return LucideIcons.gamepad2;
      default:
        return LucideIcons.calendarDays;
    }
  }
}
