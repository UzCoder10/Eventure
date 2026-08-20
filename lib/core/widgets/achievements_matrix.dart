import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../core/models/user_model.dart';
import '../../core/l10n/app_localizations.dart';

class AchievementsMatrixWidget extends StatefulWidget {
  final UserModel user;
  final bool isMe;
  final VoidCallback? onEdit;

  const AchievementsMatrixWidget({
    super.key,
    required this.user,
    required this.isMe,
    this.onEdit,
  });

  @override
  State<AchievementsMatrixWidget> createState() =>
      _AchievementsMatrixWidgetState();
}

class _AchievementsMatrixWidgetState extends State<AchievementsMatrixWidget> {
  int _currentPage = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final images = widget.user.achievementImages;
    final description = widget.user.achievementDescription;
    final hasImages = images.isNotEmpty;
    final hasDescription = description.trim().isNotEmpty;
    final l = AppLocalizations.of(context);

    if (!hasImages && !hasDescription && !widget.isMe) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    LucideIcons.trophy,
                    color: Colors.amber.shade600,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l.get('achievements'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              if (widget.isMe)
                IconButton(
                  icon: const Icon(
                    LucideIcons.edit3,
                    size: 18,
                    color: Colors.grey,
                  ),
                  onPressed: widget.onEdit,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!hasImages && !hasDescription) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Column(
                  children: [
                    Text(
                      'No achievements showcase yet.',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: widget.onEdit,
                      icon: const Icon(LucideIcons.plusCircle, size: 16),
                      label: const Text(
                        'Setup Achievements Portfolio',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            if (hasImages) ...[
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (page) {
                        setState(() => _currentPage = page);
                      },
                      itemBuilder: (context, index) {
                        final imgUrl = images[index];
                        return GestureDetector(
                          onTap: () {
                            _openFullScreenImage(
                              context,
                              imgUrl,
                              index,
                              images,
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              image: DecorationImage(
                                image: CachedNetworkImageProvider(imgUrl),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (images.length > 1)
                      Positioned(
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(150),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(images.length, (index) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                width: _currentPage == index ? 10 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: _currentPage == index
                                      ? colorScheme.primary
                                      : Colors.white60,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (hasDescription) ...[
              MarkdownBody(
                data: description,
                styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                  p: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  blockquoteDecoration: BoxDecoration(
                    color: colorScheme.primary.withAlpha(10),
                    border: Border(
                      left: BorderSide(color: colorScheme.primary, width: 4),
                    ),
                  ),
                  blockquotePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _openFullScreenImage(
    BuildContext context,
    String imageUrl,
    int initialIndex,
    List<String> allImages,
  ) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.9),
        pageBuilder: (context, _, _) {
          int modalPage = initialIndex;
          return StatefulBuilder(
            builder: (context, setModalState) {
              return Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leading: const CloseButton(color: Colors.white),
                  title: Text(
                    '${modalPage + 1} / ${allImages.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                body: Center(
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: PageView.builder(
                      controller: PageController(initialPage: initialIndex),
                      itemCount: allImages.length,
                      onPageChanged: (page) {
                        setModalState(() => modalPage = page);
                      },
                      itemBuilder: (context, index) {
                        return InteractiveViewer(
                          minScale: 0.5,
                          maxScale: 3.0,
                          child: CachedNetworkImage(
                            imageUrl: allImages[index],
                            fit: BoxFit.contain,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.error, color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
