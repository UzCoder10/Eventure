import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/firestore_service.dart';
import '../../core/models/user_model.dart';
import '../../core/widgets/glass_avatar.dart';
import '../../core/widgets/eventure_image.dart';

class AdminRequestsScreen extends StatelessWidget {
  const AdminRequestsScreen({super.key});

  Future<void> _openDocument(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    
    // Check if the URL is an image
    final lowerUrl = url.toLowerCase();
    final isImage = lowerUrl.contains('.jpg') || 
                    lowerUrl.contains('.jpeg') || 
                    lowerUrl.contains('.png') || 
                    (lowerUrl.contains('firebase') && lowerUrl.contains('alt=media'));
                    
    if (isImage) {
      // Show interactive image dialog
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: buildEventureImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                    errorWidget: Container(
                      padding: const EdgeInsets.all(24),
                      color: Theme.of(context).cardColor,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
                          SizedBox(height: 12),
                          Text(AppLocalizations.of(context).get('failedToLoadImage'), style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: CircleAvatar(
                  backgroundColor: Colors.black.withAlpha(120),
                  child: IconButton(
                    icon: const Icon(LucideIcons.x, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ),
              Positioned(
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(150),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: InkWell(
                    onTap: () async {
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(LucideIcons.externalLink, color: Colors.white, size: 16),
                        SizedBox(width: 8),
                        Text(AppLocalizations.of(context).get('openInBrowser'), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // Launch directly
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).get('couldNotOpenDoc'))),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final firestore = context.read<FirestoreService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('adminDashboard'), style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)),
        elevation: 0,
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: firestore.getPendingOrganizerRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return Center(child: Text('${AppLocalizations.of(context).get('anErrorOccurred')} ${snapshot.error}'));
          final requests = snapshot.data ?? [];
          
          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.checkCircle, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(l.get('allCaughtUp'), style: TextStyle(fontSize: 20, color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(const Duration(milliseconds: 600));
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final req = requests[index];
                final id = req['id'] as String;
                final userId = req['userId'] as String;
                final purpose = req['purpose'] as String? ?? l.get('noPurpose');
                final experience = req['experience'] as String? ?? '';
                final date = req['createdAt']?.toDate() ?? DateTime.now();

                // Extract attachments
                final List<String> attachments = [];
                final rawDoc = req['verificationDoc'];
                if (rawDoc is String && rawDoc.isNotEmpty) {
                  attachments.add(rawDoc);
                } else if (rawDoc is List) {
                  for (final item in rawDoc) {
                    if (item is String && item.isNotEmpty) {
                      attachments.add(item);
                    }
                  }
                }
                
                final portfolio = req['portfolioUrl'] as String? ?? req['portfolio'] as String? ?? '';
                if (portfolio.isNotEmpty) {
                  attachments.add(portfolio);
                }

                // Resolve matching user profile
                final userProfileMap = req['userProfile'] as Map<String, dynamic>?;
                UserModel? applicantProfile;
                if (userProfileMap != null) {
                  applicantProfile = UserModel.fromMap(userProfileMap, userId);
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l.get('organizerApplication'),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: colorScheme.primary,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(timeago.format(date), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // User Profile Card
                        if (applicantProfile != null) ...[
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.push('/public-profile/$userId');
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.scaffoldBackgroundColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.withAlpha(30)),
                              ),
                              child: Row(
                                children: [
                                  GlassAvatar(
                                    imageUrl: applicantProfile.profileImageUrl,
                                    initials: applicantProfile.fullName
                                        .split(' ')
                                        .map((e) => e.isNotEmpty ? e[0] : '')
                                        .take(2)
                                        .join()
                                        .toUpperCase(),
                                    radius: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          applicantProfile.fullName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          applicantProfile.email,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '@${applicantProfile.username}',
                                          style: TextStyle(
                                            color: colorScheme.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(LucideIcons.chevronRight, color: Colors.grey.shade400, size: 16),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ] else ...[
                          Text('${l.get('userIdLabel')} $userId', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 12),
                        ],

                        Text(l.get('purposeLabel'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(purpose, style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 14)),
                        
                        if (experience.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(l.get('experienceLabel'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(experience, style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 14)),
                        ],

                        // Document attachments list
                        const SizedBox(height: 16),
                        Text(l.get('attachedDocumentsLabel'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        if (attachments.isEmpty)
                          Text(
                            l.get('noDocumentsAttached'),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13, fontStyle: FontStyle.italic),
                          )
                        else
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: attachments.map((url) {
                              final isImg = url.toLowerCase().contains('.jpg') || 
                                            url.toLowerCase().contains('.jpeg') || 
                                            url.toLowerCase().contains('.png') || 
                                            (url.toLowerCase().contains('firebase') && url.toLowerCase().contains('alt=media'));
                              return GestureDetector(
                                onTap: () => _openDocument(context, url),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: theme.brightness == Brightness.dark
                                        ? Colors.white.withAlpha(10)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: theme.brightness == Brightness.dark
                                          ? Colors.white.withAlpha(20)
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isImg ? LucideIcons.image : LucideIcons.fileText,
                                        size: 16,
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'View Document',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        LucideIcons.externalLink,
                                        size: 12,
                                        color: Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  HapticFeedback.mediumImpact();
                                  await firestore.rejectOrganizerRequest(id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(l.get('requestRejected')), backgroundColor: Colors.red),
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(l.get('rejectBtn')),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  HapticFeedback.heavyImpact();
                                  await firestore.approveOrganizerRequest(id, userId);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(l.get('requestApproved')), backgroundColor: Colors.green),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(l.get('approveBtn')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
