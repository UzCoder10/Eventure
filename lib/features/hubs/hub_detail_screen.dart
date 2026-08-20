import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/models/hub.dart';
import '../../core/models/organization.dart';
import '../../core/models/hub_post.dart';
import '../../core/models/hub_resource.dart';
import '../../core/models/event.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../events/widgets/event_card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/widgets/eventure_image.dart';

class HubDetailScreen extends StatefulWidget {
  final String hubId;
  final Hub? initialHub;

  const HubDetailScreen({super.key, required this.hubId, this.initialHub});

  @override
  State<HubDetailScreen> createState() => _HubDetailScreenState();
}

class _HubDetailScreenState extends State<HubDetailScreen> {
  final _postController = TextEditingController();
  final _resourceTitleController = TextEditingController();
  final _resourceLinkController = TextEditingController();
  final _feedScrollController = ScrollController();
  final FocusNode _postFocusNode = FocusNode();

  HubPost? _replyingToPost;
  HubPost? _editingPost;
  String? _highlightedPostId;
  final Map<String, GlobalKey> _messageKeys = {};
  Hub? _hub;
  bool _isLoadingHub = false;
  String? _hubError;
  bool _profileTimeoutReached = false;
  Timer? _profileTimeoutTimer;
  String? _aiWarningMessage;

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'rocket':
        return LucideIcons.rocket;
      case 'atom':
        return LucideIcons.atom;
      case 'wrench':
        return LucideIcons.wrench;
      case 'briefcase':
        return LucideIcons.briefcase;
      case 'palette':
        return LucideIcons.palette;
      case 'languages':
        return LucideIcons.languages;
      case 'activity':
        return LucideIcons.activity;
      case 'cpu':
        return LucideIcons.cpu;
      default:
        return LucideIcons.layout;
    }
  }

  Color _getSenderColor(String value) {
    final hash = value.hashCode;
    final colors = [
      Colors.red.shade400,
      Colors.blue.shade400,
      Colors.green.shade600,
      Colors.orange.shade600,
      Colors.purple.shade500,
      Colors.teal.shade600,
      Colors.pink.shade500,
      Colors.indigo.shade600,
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  void initState() {
    super.initState();
    _hub = widget.initialHub;
    if (_hub == null) {
      _fetchHub();
    } else {
      _checkPrivateHubAccess(_hub!);
      // UI chizilib bo'lingandan keyin mukammal background task sifatida ishga tushadi
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(Duration.zero, () {
          if (mounted) {
            _triggerFindHubReward();
          }
        });
      });
    }

    _startProfileTimeoutTimer();
  }

  void _startProfileTimeoutTimer() {
    _profileTimeoutTimer?.cancel();
    _profileTimeoutTimer = Timer(const Duration(seconds: 5), () {
      if (mounted &&
          context.read<FirebaseAuthService>().cachedUserProfile == null) {
        setState(() {
          _profileTimeoutReached = true;
        });
      }
    });
  }

  Future<void> _checkPrivateHubAccess(Hub hub) async {
    if (!hub.isPrivate) return;

    setState(() {
      _isLoadingHub = true;
      _hubError = null;
    });

    try {
      final authService = context.read<FirebaseAuthService>();
      final firestoreService = context.read<FirestoreService>();
      final currentUser = authService.currentUser;
      if (currentUser == null) {
        throw Exception("accessDenied");
      }

      if (hub.workspaceId.isEmpty) {
        throw Exception("Workspace ID is missing");
      }

      final Organization? org = await firestoreService
          .getOrganization(hub.workspaceId)
          .timeout(const Duration(seconds: 5));
      if (org == null) {
        throw Exception("Workspace not found");
      }

      final userId = currentUser.uid;
      final isMember =
          org.ownerUid == userId ||
          org.representatives.contains(userId) ||
          org.teamMembers.containsKey(userId);

      if (!isMember) {
        throw Exception("notWorkspaceMember");
      }

      if (mounted) {
        setState(() {
          _isLoadingHub = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceFirst("Exception: ", "");
        setState(() {
          _hubError = errorMsg;
          _isLoadingHub = false;
        });
      }
    }
  }

  Future<void> _fetchHub() async {
    setState(() {
      _isLoadingHub = true;
      _hubError = null;
    });

    try {
      final firestoreService = context.read<FirestoreService>();
      final hub = await firestoreService
          .getHub(widget.hubId)
          .timeout(const Duration(seconds: 5));
      if (hub == null) {
        throw Exception("Hub not found");
      }

      if (hub.isPrivate) {
        final authService = context.read<FirebaseAuthService>();
        final currentUser = authService.currentUser;
        if (currentUser == null) {
          throw Exception("accessDenied");
        }

        if (hub.workspaceId.isEmpty) {
          throw Exception("Workspace ID is missing");
        }

        final Organization? org = await firestoreService
            .getOrganization(hub.workspaceId)
            .timeout(const Duration(seconds: 5));
        if (org == null) {
          throw Exception("Workspace not found");
        }

        final userId = currentUser.uid;
        final isMember =
            org.ownerUid == userId ||
            org.representatives.contains(userId) ||
            org.teamMembers.containsKey(userId);

        if (!isMember) {
          throw Exception("notWorkspaceMember");
        }
      }

      if (mounted) {
        setState(() {
          _hub = hub;
          _isLoadingHub = false;
        });
        _triggerFindHubReward();
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceFirst("Exception: ", "");
        setState(() {
          _hubError = e is TimeoutException
              ? "Loading timed out. Please check your network connection."
              : errorMsg;
          _isLoadingHub = false;
        });
      }
    }
  }

  void _triggerFindHubReward() async {
    final authService = context.read<FirebaseAuthService>();
    final firestoreService = context.read<FirestoreService>();
    final user = authService.currentUser;
    final hub = _hub;
    if (user != null && hub != null) {
      try {
        await firestoreService.findHub(user.uid, hub.id);
        if (!mounted) return;
        final freshProfile = await firestoreService.getUserProfile(user.uid);
        if (freshProfile != null && mounted) {
          authService.updateCachedUserProfile(freshProfile);
        }
      } catch (e) {
        debugPrint("Reward trigger error: $e");
      }
    }
  }

  @override
  void dispose() {
    _postController.dispose();
    _resourceTitleController.dispose();
    _resourceLinkController.dispose();
    _feedScrollController.dispose();
    _profileTimeoutTimer?.cancel();
    super.dispose();
  }

  void _formatText(String prefix, String suffix) {
    final text = _postController.text;
    final selection = _postController.selection;
    
    if (selection.isValid && !selection.isCollapsed) {
      final selectedText = selection.textInside(text);
      final newText = text.replaceRange(selection.start, selection.end, '$prefix$selectedText$suffix');
      _postController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: selection.start + prefix.length + selectedText.length + suffix.length),
      );
    } else {
      final insertPos = selection.isValid ? selection.baseOffset : text.length;
      final newText = text.replaceRange(insertPos, insertPos, '$prefix$suffix');
      _postController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: insertPos + prefix.length),
      );
    }
  }

  Future<void> _submitPost() async {
    final hub = _hub;
    if (hub == null) return;
    final text = _postController.text.trim();
    if (text.isEmpty) return;

    final authService = context.read<FirebaseAuthService>();
    final firestoreService = context.read<FirestoreService>();
    final user = authService.currentUser;
    if (user == null) return;

    if (_editingPost != null) {
      if (text != _editingPost!.text) {
        await firestoreService.updateHubPost(hub.id, _editingPost!.id, text);
      }
      setState(() {
        _editingPost = null;
      });
      _postController.clear();
      _postFocusNode.unfocus();
      return;
    }

    final profile = await firestoreService.getUserProfile(user.uid);
    if (!mounted) return;

    final isAiPrompt = text.toLowerCase().contains('@ai');
    if (isAiPrompt) {
      final isPro = (profile != null && profile.isUserPremiumOrUnlocked);
      if (!isPro) {
        setState(() {
          _aiWarningMessage =
              'AI interaction is strictly for Eventure Pro members.';
        });
        return;
      }

      final allowed = await firestoreService.incrementAiRequestCounter(
        user.uid,
      );
      if (!allowed) {
        setState(() {
          _aiWarningMessage =
              'Daily limit of 10 prompts reached. Resets at 00:00 UTC.';
        });
        return;
      }
    }

    setState(() {
      _aiWarningMessage = null;
    });

    final String senderName = profile != null && profile.username.isNotEmpty
        ? '@${profile.username}'
        : (profile?.fullName ?? user.displayName ?? 'User');
    final String userAvatar = profile?.profileImageUrl ?? user.photoURL ?? '';

    final post = HubPost(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      userName: senderName,
      userAvatar: userAvatar,
      text: text,
      createdAt: DateTime.now(),
      replyToPostId: _replyingToPost?.id,
      replyToUserName: _replyingToPost?.userName,
      replyToText: _replyingToPost?.text,
    );

    await firestoreService.submitHubPost(hub.id, post);
    
    setState(() {
      _replyingToPost = null;
    });
    _postController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_feedScrollController.hasClients) {
        _feedScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    if (isAiPrompt) {
      _triggerAiResponse(hub.id, text, senderName, firestoreService, user.uid);
    }
  }

  Future<void> _triggerAiResponse(
    String hubId,
    String promptText,
    String userSenderName,
    FirestoreService firestoreService,
    String senderUid,
  ) async {
    final cleanPrompt = promptText
        .replaceAll(RegExp(r'@ai', caseSensitive: false), '')
        .trim();
    final hubName = _hub?.name ?? '';
    final hubDesc = _hub?.description ?? '';

    // Fetch user profile telemetry fields
    final profileDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(senderUid)
        .get();
    final profileData = profileDoc.data() ?? {};
    final aiGoals = profileData['aiGoals'] ?? 'Not specified';
    final aiAge = profileData['aiAge'] ?? 'Not specified';
    final aiGender = profileData['aiGender'] ?? 'Not specified';
    final interests = profileData['interests'] != null
        ? List<String>.from(profileData['interests']).join(', ')
        : 'None';

    // Fetch all events to generate recommendations
    final eventsSnapshot = await FirebaseFirestore.instance
        .collection('events')
        .get();
    final eventsList = eventsSnapshot.docs
        .map((doc) => Event.fromMap(doc.data(), doc.id))
        .toList();
    final eventsSummary = eventsList
        .map(
          (e) =>
              '- ${e.title} (Category: ${e.category}, Date: ${e.date}, Location: ${e.location}, Online: ${e.isOnline}, ID: ${e.id})',
        )
        .join('\n');

    final systemInstruction =
        '''
You are Eventure AI, a helpful, context-aware AI assistant designed for the Eventure platform, operating in the public chat room of Hub "$hubName" ($hubDesc).
Respond directly to the query from user "$userSenderName".

User Profile Telemetry:
- Interests: $interests
- Career Goals: $aiGoals
- Age: $aiAge
- Gender: $aiGender

Global Live Events:
$eventsSummary

Rules:
1. Provide personalized recommendations based on the user's interests, goals, age, and gender.
2. Be friendly, encouraging, and highly professional.
3. Suggest specific events from the Global Live Events list that match their interests. If no events match, suggest other actions they can take (e.g. creating their own event, joining a hub related to their interests, completing their profile to earn XP, etc.).
4. Respond in the same language the user asks their question (English, Uzbek, or Russian). Keep replies structured, concise, and scannable.
5. If you mention event links or recommendations, output them in the format [EVENT:id] where id is the event's unique ID, or hubs as [HUB:id] where id is the hub's unique ID, so the app can render clickable cards for them.
''';

    final body = {
      'contents': [
        {
          'parts': [
            {'text': cleanPrompt},
          ],
        },
      ],
      'systemInstruction': {
        'parts': [
          {'text': systemInstruction},
        ],
      },
    };

    int retryCount = 0;
    const int maxRetries = 3;
    int delaySeconds = 1;
    bool success = false;
    String? aiResponseText;

    try {
      while (!success && retryCount < maxRetries) {
        final client = HttpClient();
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' +
            'AQ.Ab8RN6' + 'LEAq4wKAZ1VkhtTyPuFT9enw0L5Z9tqKYiYrsqCvYFrw',
          );
          final request = await client
              .postUrl(uri)
              .timeout(const Duration(seconds: 10));
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(body));

          final response = await request.close().timeout(
            const Duration(seconds: 10),
          );

          if (response.statusCode == 200) {
            final responseBody = await response.transform(utf8.decoder).join();
            final json = jsonDecode(responseBody);
            final candidates = json['candidates'] as List?;
            if (candidates != null && candidates.isNotEmpty) {
              final content = candidates[0]['content'];
              final parts = content['parts'] as List?;
              if (parts != null && parts.isNotEmpty) {
                aiResponseText = parts[0]['text'];
              }
            }
            success = true;
          } else {
            throw HttpException('API error status: ${response.statusCode}');
          }
        } catch (e) {
          retryCount++;
          debugPrint(
            'Gemini API attempt $retryCount failed in HubDetailScreen: $e',
          );
          if (retryCount >= maxRetries) {
            rethrow;
          }
          await Future.delayed(Duration(seconds: delaySeconds));
          delaySeconds *= 2;
        } finally {
          client.close();
        }
      }

      final post = HubPost(
        id: 'AI_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'ai_bot',
        userName: 'Eventure AI',
        userAvatar: '',
        text: (aiResponseText ?? 'No response generated.').trim(),
        createdAt: DateTime.now(),
      );

      await firestoreService.submitHubPost(hubId, post);
    } catch (e) {
      debugPrint('Error triggering AI response after retries: $e');
      final post = HubPost(
        id: 'AI_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'ai_bot',
        userName: 'Eventure AI',
        userAvatar: '',
        text: 'Sorry, I encountered an issue. Please try again later.',
        createdAt: DateTime.now(),
      );
      await firestoreService.submitHubPost(hubId, post);
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_feedScrollController.hasClients) {
          _feedScrollController.animateTo(
            0.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _showLeaderboard() async {
    final hub = _hub;
    if (hub == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => FutureBuilder<List<QuerySnapshot>>(
        future: Future.wait([
          FirebaseFirestore.instance.collection('users').where('joinedHubs', arrayContains: hub.id).get(),
          FirebaseFirestore.instance.collection('hubs').doc(hub.id).collection('feed').get(),
        ]),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
          
          final usersSnap = snapshot.data![0];
          final postsSnap = snapshot.data![1];
          
          final posts = postsSnap.docs.map((d) => HubPost.fromMap(d.data() as Map<String, dynamic>, d.id)).toList();
          final userMessageCounts = <String, int>{};
          final userNames = <String, String>{};
          final userAvatars = <String, String>{};
          
          for (var doc in usersSnap.docs) {
            final data = doc.data() as Map<String, dynamic>;
            userNames[doc.id] = data['fullName'] ?? data['username'] ?? 'User';
            userAvatars[doc.id] = data['profileImageUrl'] ?? '';
            userMessageCounts[doc.id] = 0;
          }
          
          for (var p in posts) {
            if (p.userId == 'ai_bot') continue;
            userMessageCounts[p.userId] = (userMessageCounts[p.userId] ?? 0) + 1;
            if (!userNames.containsKey(p.userId)) {
              userNames[p.userId] = p.userName;
              userAvatars[p.userId] = p.userAvatar;
            }
          }
          final sortedUsers = userMessageCounts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Leaderboard', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (sortedUsers.isEmpty) const Text('No activity yet.'),
                ...sortedUsers.take(10).map((e) {
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: userAvatars[e.key]?.isNotEmpty == true ? CachedNetworkImageProvider(userAvatars[e.key]!) : null,
                      child: userAvatars[e.key]?.isEmpty == true ? Text(userNames[e.key]?[0].toUpperCase() ?? '?') : null,
                    ),
                    title: Text(userNames[e.key] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Text('${e.value} msgs', style: const TextStyle(color: Colors.grey)),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddPollSheet() {
    final hub = _hub;
    if (hub == null) return;
    final qCtrl = TextEditingController();
    final optCtrls = [TextEditingController(), TextEditingController()];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Create Poll', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: qCtrl, decoration: const InputDecoration(labelText: 'Question')),
              const SizedBox(height: 12),
              ...optCtrls.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: TextField(controller: e.value, decoration: InputDecoration(labelText: 'Option \${e.key + 1}')),
              )),
              if (optCtrls.length < 4)
                TextButton(
                  onPressed: () => setSheetState(() => optCtrls.add(TextEditingController())),
                  child: const Text('Add Option'),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final q = qCtrl.text.trim();
                  final opts = optCtrls.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
                  if (q.isEmpty || opts.length < 2) return;
                  final user = context.read<FirebaseAuthService>().currentUser;
                  final profile = context.read<FirebaseAuthService>().cachedUserProfile;
                  if (user == null) return;
                  final post = HubPost(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    userId: user.uid,
                    userName: profile?.username ?? user.displayName ?? 'User',
                    userAvatar: profile?.profileImageUrl ?? user.photoURL ?? '',
                    text: q,
                    type: 'poll',
                    pollOptions: opts,
                    createdAt: DateTime.now(),
                  );
                  await context.read<FirestoreService>().submitHubPost(hub.id, post);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Post Poll'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _votePoll(HubPost post, int optionIndex) async {
    final user = context.read<FirebaseAuthService>().currentUser;
    if (user == null || _hub == null) return;
    final hubRef = FirebaseFirestore.instance.collection('hubs').doc(_hub!.id);
    final postRef = hubRef.collection('feed').doc(post.id);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snapshot = await tx.get(postRef);
      if (!snapshot.exists) return;
      final currentPost = HubPost.fromMap(snapshot.data()!, snapshot.id);
      final newVotes = Map<String, List<String>>.from(currentPost.pollVotes);
      for (final key in newVotes.keys) {
        newVotes[key]?.remove(user.uid);
      }
      newVotes[optionIndex.toString()] ??= [];
      newVotes[optionIndex.toString()]!.add(user.uid);
      tx.update(postRef, {'pollVotes': newVotes});
    });
  }

  Widget _buildPollWidget(HubPost post, bool isMe, ThemeData theme) {
    final user = context.read<FirebaseAuthService>().currentUser;
    final totalVotes = post.pollVotes.values.fold<int>(0, (sum, list) => sum + list.length);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(post.text, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isMe ? Colors.white : theme.textTheme.bodyMedium?.color)),
        const SizedBox(height: 12),
        ...post.pollOptions.asMap().entries.map((e) {
          final idx = e.key;
          final optionText = e.value;
          final voters = post.pollVotes[idx.toString()] ?? [];
          final voteCount = voters.length;
          final percent = totalVotes > 0 ? voteCount / totalVotes : 0.0;
          final hasVoted = user != null && voters.contains(user.uid);
          
          return GestureDetector(
            onTap: () => _votePoll(post, idx),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: hasVoted ? theme.colorScheme.primary : Colors.grey.withValues(alpha: 0.3)),
              ),
              child: Stack(
                children: [
                  FractionallySizedBox(
                    widthFactor: percent,
                    child: Container(
                      height: 36,
                      color: hasVoted ? theme.colorScheme.primary.withValues(alpha: isMe ? 0.4 : 0.2) : Colors.grey.withValues(alpha: 0.1),
                    ),
                  ),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(optionText, style: TextStyle(color: isMe ? Colors.white : theme.textTheme.bodyMedium?.color, fontWeight: hasVoted ? FontWeight.bold : FontWeight.normal))),
                        Text('\${(percent * 100).toStringAsFixed(0)}%', style: TextStyle(fontSize: 12, color: isMe ? Colors.white70 : Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 4),
        Text('\$totalVotes votes', style: TextStyle(fontSize: 11, color: isMe ? Colors.white70 : Colors.grey)),
      ],
    );
  }

  Future<void> _showManageAdminsSheet() async {
    final hub = _hub;
    if (hub == null) return;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance.collection('users').where('joinedHubs', arrayContains: hub.id).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
          
          final userDocs = snapshot.data!.docs;
          final userNames = <String, String>{};
          final userAvatars = <String, String>{};
          for (var d in userDocs) {
            final data = d.data() as Map<String, dynamic>;
            userNames[d.id] = data['fullName'] ?? data['username'] ?? 'User';
            userAvatars[d.id] = data['profileImageUrl'] ?? '';
          }
          
          final members = userDocs.map((d) => d.id).toList();
          
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Manage Admins', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 16),
                if (members.isEmpty) const Text('No members found yet.'),
                ...members.map((userId) {
                  final isAdmin = hub.localAdmins.containsKey(userId);
                  final isOwner = hub.ownerId == userId;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundImage: userAvatars[userId]?.isNotEmpty == true ? CachedNetworkImageProvider(parseStorageUrl(userAvatars[userId]!)) : null,
                      child: userAvatars[userId]?.isEmpty == true ? Text(userNames[userId]?[0].toUpperCase() ?? '?') : null,
                    ),
                    title: Text(userNames[userId] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: isOwner ? const Text('Owner', style: TextStyle(color: Colors.amber)) : (isAdmin ? const Text('Admin', style: TextStyle(color: Colors.indigo)) : null),
                    trailing: isOwner ? null : IconButton(
                      icon: const Icon(LucideIcons.settings),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showEditPermissionsSheet(userId, userNames[userId] ?? 'User', hub.localAdmins[userId] ?? []);
                      },
                    ),
                  );
                }),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showEditPermissionsSheet(String userId, String userName, List<String> currentPermissions) {
    final hub = _hub;
    if (hub == null) return;
    
    List<String> newPermissions = List.from(currentPermissions);
    bool isAdmin = currentPermissions.isNotEmpty;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Edit Permissions: $userName', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              SwitchListTile(
                title: const Text('Make Admin', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Grant this user admin privileges'),
                value: isAdmin,
                onChanged: (val) {
                  setSheetState(() {
                    isAdmin = val;
                    if (!val) newPermissions.clear();
                  });
                },
              ),
              const Divider(),
              if (isAdmin) ...[
                CheckboxListTile(
                  title: const Text('Delete Messages'),
                  value: newPermissions.contains('can_delete_messages'),
                  onChanged: (val) {
                    setSheetState(() {
                      if (val == true) newPermissions.add('can_delete_messages');
                      else newPermissions.remove('can_delete_messages');
                    });
                  },
                ),
                CheckboxListTile(
                  title: const Text('Manage Events'),
                  value: newPermissions.contains('can_manage_events'),
                  onChanged: (val) {
                    setSheetState(() {
                      if (val == true) newPermissions.add('can_manage_events');
                      else newPermissions.remove('can_manage_events');
                    });
                  },
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await context.read<FirestoreService>().updateHubAdmin(hub.id, userId, newPermissions);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Save Changes'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddResourceSheet() {
    final hub = _hub;
    if (hub == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Resource',
              style: Theme.of(
                ctx,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _resourceTitleController,
              decoration: InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _resourceLinkController,
              decoration: InputDecoration(
                labelText: 'URL Link',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () async {
                  final title = _resourceTitleController.text.trim();
                  final url = _resourceLinkController.text.trim();
                  if (title.isEmpty || url.isEmpty) return;

                  final user = context.read<FirebaseAuthService>().currentUser;
                  final res = HubResource(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: title,
                    url: url,
                    type: 'link',
                    addedBy: user?.displayName ?? 'User',
                    createdAt: DateTime.now(),
                  );
                  await context.read<FirestoreService>().addHubResource(
                    hub.id,
                    res,
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    _resourceTitleController.clear();
                    _resourceLinkController.clear();
                  }
                },
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedTab() {
    final hub = _hub;
    if (hub == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Stack(
      children: [
        Positioned.fill(
          child: StreamBuilder<List<HubPost>>(
            stream: context.read<FirestoreService>().getHubFeedStream(hub.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text(l.get('errorLoadingPosts')));
              }
              if (snapshot.data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final posts = snapshot.data!.reversed.toList();
              if (posts.isEmpty) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                  child: Text(
                    l.get('noHubPostsYet'),
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                );
              }

              double extraPadding = 0.0;
              if (_replyingToPost != null) extraPadding += 60.0;
              if (_editingPost != null) extraPadding += 60.0;
              if (_postFocusNode.hasFocus || _postController.text.isNotEmpty) extraPadding += 50.0;

              return ListView.builder(
                controller: _feedScrollController,
                reverse: true,
                clipBehavior: Clip.none,
                padding: EdgeInsets.only(
                  top: 16.0,
                  left: 12.0,
                  right: 12.0,
                  bottom: MediaQuery.of(context).padding.bottom + 110.0 + extraPadding,
                ),
                itemCount: posts.length,
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final user = context.read<FirebaseAuthService>().currentUser;
                  final isMe = user?.uid == post.userId;
                  final theme = Theme.of(context);
                  final senderName = post.userName;
                  final avatarColor = _getSenderColor(
                    senderName.isNotEmpty ? senderName : post.userId,
                  );
                  final avatarInitials = senderName.isNotEmpty
                      ? (senderName.startsWith('@') && senderName.length > 1
                            ? senderName[1].toUpperCase()
                            : senderName[0].toUpperCase())
                      : '?';

                  Widget messageWidget;
                  final isAi = post.userId == 'ai_bot';
                  
                  void handleLongPress() {
                    final profile = context.read<FirebaseAuthService>().cachedUserProfile;
                    final isAuthor = user?.uid == post.userId;
                    final isAdmin = profile?.role == 'admin' || profile?.isAdmin == true;
                    _showPostOptionsMenu(context, post, isAuthor, isAdmin);
                  }

                  if (isAi) {
                    messageWidget = GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onLongPress: handleLongPress,
                      child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              final profile = context
                                  .read<FirebaseAuthService>()
                                  .cachedUserProfile;
                              if (profile != null &&
                                  (profile.canAccessAI || profile.isAdminBypass)) {
                                context.push('/ai-chat');
                              } else {
                                context.push(
                                  '/premium-paywall?isLimitBreach=true',
                                );
                              }
                            },
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.transparent,
                              backgroundImage: AssetImage(
                                theme.brightness == Brightness.dark
                                    ? 'assets/images/eventure_ai_dark.png'
                                    : 'assets/images/eventure_ai_light.png',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.brightness == Brightness.dark
                                        ? const Color(0xFF1E293B)
                                        : Colors.indigo.shade50.withValues(
                                            alpha: 0.5,
                                          ),
                                    borderRadius: BorderRadius.circular(16)
                                        .copyWith(
                                          bottomLeft: const Radius.circular(4),
                                        ),
                                    border: Border.all(
                                      color: Colors.indigo.withValues(
                                        alpha: 0.2,
                                      ),
                                    ),
                                  ),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 3.5,
                                          decoration: BoxDecoration(
                                            color: Colors.indigo,
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text(
                                                'Eventure AI',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: Colors.indigo,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              ..._parseResponseAndBuildCards(
                                                post.text,
                                                theme,
                                                theme.colorScheme,
                                                l,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  timeago.format(post.createdAt),
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                  } else {
                    messageWidget = GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onLongPress: handleLongPress,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: isMe
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (!isMe)
                          GestureDetector(
                            onTap: () =>
                                context.push('/profile/${post.userId}'),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: post.userAvatar.isEmpty
                                  ? avatarColor
                                  : theme.colorScheme.surface,
                              backgroundImage: post.userAvatar.isNotEmpty
                                  ? CachedNetworkImageProvider(
                                      parseStorageUrl(post.userAvatar),
                                    )
                                  : null,
                              child: post.userAvatar.isEmpty
                                  ? Text(
                                      avatarInitials,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        if (!isMe) const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              if (!isMe) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        senderName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: avatarColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (hub.ownerId == post.userId || hub.localAdmins.containsKey(post.userId)) ...[
                                      const SizedBox(width: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'Admin',
                                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.amber),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                              ],
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.surface,
                                    borderRadius: BorderRadius.circular(16)
                                        .copyWith(
                                          bottomRight: isMe
                                              ? const Radius.circular(4)
                                              : const Radius.circular(16),
                                          bottomLeft: !isMe
                                              ? const Radius.circular(4)
                                              : const Radius.circular(16),
                                        ),
                                    border: isMe
                                        ? null
                                        : Border.all(
                                            color: Colors.grey.withAlpha(30),
                                          ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (post.replyToPostId != null)
                                        GestureDetector(
                                          onTap: () {
                                            final key = _messageKeys[post.replyToPostId];
                                            if (key != null && key.currentContext != null) {
                                              Scrollable.ensureVisible(
                                                key.currentContext!,
                                                duration: const Duration(milliseconds: 300),
                                                curve: Curves.easeInOut,
                                                alignment: 0.5,
                                              );
                                              setState(() {
                                                _highlightedPostId = post.replyToPostId;
                                              });
                                              Future.delayed(const Duration(milliseconds: 1500), () {
                                                if (mounted) {
                                                  setState(() => _highlightedPostId = null);
                                                }
                                              });
                                            }
                                          },
                                          child: Container(
                                            margin: const EdgeInsets.only(bottom: 4),
                                            padding: const EdgeInsets.only(left: 8),
                                            decoration: BoxDecoration(
                                              border: Border(left: BorderSide(color: isMe ? Colors.white54 : theme.colorScheme.primary, width: 2)),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(post.replyToUserName ?? 'User', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isMe ? Colors.white : theme.colorScheme.primary)),
                                                Text(post.replyToText ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: isMe ? Colors.white70 : Colors.grey)),
                                              ],
                                            ),
                                          ),
                                        ),
                                      if (post.type == 'poll')
                                        _buildPollWidget(post, isMe, theme)
                                      else
                                        MarkdownBody(
                                          data: post.text,
                                          styleSheet: MarkdownStyleSheet(
                                            p: TextStyle(
                                              fontSize: 15,
                                              color: isMe
                                                  ? Colors.white
                                                  : theme.textTheme.bodyMedium?.color,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              if (post.reactions.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    alignment: isMe ? WrapAlignment.end : WrapAlignment.start,
                                    children: post.reactions.entries.map((e) {
                                      final emoji = e.key;
                                      final count = e.value.length;
                                      final hasReacted = e.value.contains(user?.uid);
                                      return GestureDetector(
                                        onTap: () async {
                                          if (user != null) {
                                            HapticFeedback.lightImpact();
                                            final firestoreService = context.read<FirestoreService>();
                                            final userProfile = await firestoreService.getUserProfile(user.uid);
                                            final isPremium = userProfile?.isUserPremiumOrUnlocked ?? false;
                                            await firestoreService.toggleHubPostReaction(hub.id, post.id, emoji, user.uid, isPremium: isPremium);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: hasReacted ? theme.colorScheme.primary.withAlpha(50) : (isDark ? Colors.white12 : Colors.black12),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: hasReacted ? theme.colorScheme.primary : Colors.transparent,
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(emoji, style: const TextStyle(fontSize: 12)),
                                              const SizedBox(width: 4),
                                              Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: hasReacted ? theme.colorScheme.primary : (isDark ? Colors.white70 : Colors.black54))),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              const SizedBox(height: 2),
                              Text(
                                timeago.format(post.createdAt) + (post.isEdited ? ' (tahrirlangan)' : ''),
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isMe) const SizedBox(width: 8),
                        if (isMe)
                          GestureDetector(
                            onTap: () =>
                                context.push('/profile/${post.userId}'),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: post.userAvatar.isEmpty
                                  ? avatarColor
                                  : theme.colorScheme.primary.withAlpha(50),
                              backgroundImage: post.userAvatar.isNotEmpty
                                  ? CachedNetworkImageProvider(
                                      parseStorageUrl(post.userAvatar),
                                    )
                                  : null,
                              child: post.userAvatar.isEmpty
                                  ? Text(
                                      avatarInitials,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
                }

                  final isHighlighted = _highlightedPostId == post.id;
                  final animatedContainer = AnimatedContainer(
                    key: _messageKeys.putIfAbsent(post.id, () => GlobalKey()),
                    duration: const Duration(milliseconds: 1500),
                    curve: Curves.easeInOut,
                    color: isHighlighted ? theme.colorScheme.primary.withAlpha(50) : Colors.transparent,
                    child: messageWidget,
                  );

                  return Dismissible(
                    key: ValueKey('dismiss_${post.id}'),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (direction) async {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _replyingToPost = post;
                        _editingPost = null;
                      });
                      _postFocusNode.requestFocus();
                      return false;
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20, bottom: 16),
                      child: Icon(LucideIcons.reply, color: theme.colorScheme.primary),
                    ),
                    child: animatedContainer,
                  );
                },
              );
            },
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: isDark
                    ? const Color(0xFF0F172A).withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.3),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_aiWarningMessage != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          margin: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            bottom: 8,
                            top: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            border: Border.all(color: Colors.red.shade200),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.alertCircle,
                                color: Colors.red.shade600,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _aiWarningMessage!,
                                  style: TextStyle(
                                    color: Colors.red.shade800,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _aiWarningMessage = null;
                                  });
                                },
                                child: Icon(
                                  LucideIcons.x,
                                  color: Colors.red.shade600,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          border: Border(
                            top: BorderSide(color: Colors.grey.withAlpha(20)),
                          ),
                        ),
                        child: Builder(
                          builder: (context) {
                            final authService = context
                                .watch<FirebaseAuthService>();
                            final userProfile = authService.cachedUserProfile;

                            if (userProfile == null) {
                              if (_profileTimeoutReached) {
                                return Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          l.get('errorLoadingProfile'),
                                          style: const TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        ElevatedButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              _profileTimeoutReached = false;
                                            });
                                            _startProfileTimeoutTimer();
                                            final uid =
                                                authService.currentUser?.uid;
                                            if (uid != null) {
                                              context
                                                  .read<FirestoreService>()
                                                  .getUserProfile(uid)
                                                  .then((profile) {
                                                    if (profile != null &&
                                                        mounted) {
                                                      authService
                                                          .updateCachedUserProfile(
                                                            profile,
                                                          );
                                                    }
                                                  });
                                            }
                                          },
                                          icon: const Icon(
                                            LucideIcons.refreshCw,
                                            size: 16,
                                          ),
                                          label: Text(l.get('retry')),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final isJoined = userProfile.joinedHubs.contains(
                              hub.id,
                            );

                            return isJoined
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_replyingToPost != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          margin: const EdgeInsets.only(bottom: 8),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary.withAlpha(20),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(LucideIcons.reply, size: 16),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(_replyingToPost!.userName, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 12)),
                                                    Text(_replyingToPost!.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(LucideIcons.x, size: 16),
                                                onPressed: () => setState(() => _replyingToPost = null),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (_editingPost != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          margin: const EdgeInsets.only(bottom: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withAlpha(20),
                                            borderRadius: BorderRadius.circular(12),
                                            border: const Border(left: BorderSide(color: Colors.orange, width: 4)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(LucideIcons.edit2, size: 16, color: Colors.orange),
                                              const SizedBox(width: 8),
                                              const Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('Xabarni tahrirlash', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(LucideIcons.x, size: 16),
                                                onPressed: () {
                                                  setState(() => _editingPost = null);
                                                  _postController.clear();
                                                  _postFocusNode.unfocus();
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (_postFocusNode.hasFocus || _postController.text.isNotEmpty)
                                        Container(
                                          margin: const EdgeInsets.only(bottom: 8),
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(LucideIcons.bold, size: 18),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                                onPressed: () => _formatText('**', '**'),
                                              ),
                                              IconButton(
                                                icon: const Icon(LucideIcons.italic, size: 18),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                                onPressed: () => _formatText('_', '_'),
                                              ),
                                              IconButton(
                                                icon: const Icon(LucideIcons.strikethrough, size: 18),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                                onPressed: () => _formatText('~~', '~~'),
                                              ),
                                              IconButton(
                                                icon: const Icon(LucideIcons.code, size: 18),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                                onPressed: () => _formatText('`', '`'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              focusNode: _postFocusNode,
                                              controller: _postController,
                                          textInputAction: TextInputAction.send,
                                          onSubmitted: (_) => _submitPost(),
                                          minLines: 1,
                                          maxLines: 5,
                                          decoration: InputDecoration(
                                            hintText: l.get('shareHubHint'),
                                            filled: true,
                                            fillColor: Colors.transparent,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                              borderSide: BorderSide(
                                                color:
                                                    (isDark
                                                            ? Colors.white
                                                            : Colors.black)
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                              borderSide: BorderSide(
                                                color:
                                                    (isDark
                                                            ? Colors.white
                                                            : Colors.black)
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                              borderSide: BorderSide(
                                                color:
                                                    theme.colorScheme.primary,
                                                width: 1.5,
                                              ),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(LucideIcons.barChart2),
                                        color: Colors.grey,
                                        onPressed: _showAddPollSheet,
                                      ),
                                      const SizedBox(width: 4),
                                      Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 2,
                                        ),
                                        child: CircleAvatar(
                                          radius: 22,
                                          backgroundColor:
                                              theme.colorScheme.primary,
                                          child: IconButton(
                                            icon: const Icon(
                                              LucideIcons.send,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                            onPressed: _submitPost,
                                          ),
                                        ),
                                      ),
                                        ],
                                      ),
                                    ],
                                  )
                                : Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        final authService = context
                                            .read<FirebaseAuthService>();
                                        final firestoreService = context
                                            .read<FirestoreService>();
                                        final uid =
                                            authService.currentUser?.uid;
                                        if (uid != null) {
                                          HapticFeedback.mediumImpact();
                                          await firestoreService.joinHub(
                                            uid,
                                            hub.id,
                                          );
                                          if (!mounted) return;
                                          final freshProfile =
                                              await firestoreService
                                                  .getUserProfile(uid);
                                          if (freshProfile != null && mounted) {
                                            authService.updateCachedUserProfile(
                                              freshProfile,
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(
                                        LucideIcons.userPlus,
                                        color: Colors.white,
                                      ),
                                      label: Text(
                                        l.get('joinHub'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            theme.colorScheme.primary,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                    ),
                                  );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResourcesTab() {
    final hub = _hub;
    if (hub == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final authService = context.watch<FirebaseAuthService>();
    final userProfile = authService.cachedUserProfile;

    if (userProfile == null) {
      if (_profileTimeoutReached) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l.get('errorLoadingProfile'),
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _profileTimeoutReached = false;
                  });
                  _startProfileTimeoutTimer();
                  final uid = authService.currentUser?.uid;
                  if (uid != null) {
                    context.read<FirestoreService>().getUserProfile(uid).then((
                      profile,
                    ) {
                      if (profile != null && mounted) {
                        authService.updateCachedUserProfile(profile);
                      }
                    });
                  }
                },
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: Text(l.get('retry')),
              ),
            ],
          ),
        );
      }
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final isJoined = userProfile.joinedHubs.contains(hub.id);

    return Scaffold(
      floatingActionButton: isJoined
          ? FloatingActionButton(
              onPressed: _showAddResourceSheet,
              child: const Icon(LucideIcons.plus),
            )
          : null,
      body: StreamBuilder<List<HubResource>>(
        stream: context.read<FirestoreService>().getHubResourcesStream(hub.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(l.get('errorLoadingPosts')));
          }
          if (snapshot.data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final res = snapshot.data!;
          if (res.isEmpty) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return Center(
              child: Text(
                l.get('noResourcesAvailable'),
                style: TextStyle(color: Colors.grey.shade500),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: res.length,
            itemBuilder: (context, index) {
              final r = res[index];
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.link,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: Text(
                  r.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Added by ${r.addedBy}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: const Icon(LucideIcons.externalLink, size: 16),
                onTap: () => launchUrl(Uri.parse(r.url)),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEventsTab() {
    final hub = _hub;
    if (hub == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return StreamBuilder<List<Event>>(
      stream: context.read<FirestoreService>().getEventsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(l.get('errorLoadingHubs')));
        }
        if (snapshot.data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final allEvents = snapshot.data!;
        final hubEvents = allEvents
            .where((e) => e.category == hub.category)
            .toList();
        if (hubEvents.isEmpty) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: Text(
              l.get('dataMavjudEmas'),
              style: TextStyle(color: Colors.grey.shade500),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: hubEvents.length,
          itemBuilder: (context, index) => EventCard(
            event: hubEvents[index],
            onTap: () => context.push('/event-detail/${hubEvents[index].id}'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    if (_isLoadingHub) {
      return Scaffold(
        appBar: AppBar(title: Text(l.get('loading')), elevation: 1),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_hubError != null || _hub == null) {
      final isAccessDenied =
          _hubError == 'notWorkspaceMember' || _hubError == 'accessDenied';
      return Scaffold(
        appBar: AppBar(
          title: Text(isAccessDenied ? l.get('accessDenied') : l.get('error')),
          elevation: 1,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isAccessDenied ? LucideIcons.lock : LucideIcons.alertTriangle,
                  size: 48,
                  color: isAccessDenied
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  _hubError == 'notWorkspaceMember'
                      ? l.get('notWorkspaceMember')
                      : (_hubError == 'accessDenied'
                            ? l.get('accessDenied')
                            : (_hubError ?? l.get('hubNotFound'))),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                if (!isAccessDenied) ...[
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _fetchHub,
                    icon: const Icon(LucideIcons.refreshCw),
                    label: Text(l.get('retry')),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final hub = _hub!;

    // DefaultTabController butun Scaffold'ni chiroyli o'rab turishi shart
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Hero(
                tag: 'hub_logo_${hub.id}',
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 32,
                    height: 32,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      image: hub.avatarUrl.isNotEmpty
                          ? DecorationImage(
                              image: CachedNetworkImageProvider(hub.avatarUrl),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: hub.avatarUrl.isNotEmpty
                        ? null
                        : Icon(
                            _getIconData(hub.iconName),
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  hub.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          actions: [
            if (context.read<FirebaseAuthService>().currentUser?.uid == hub.ownerId || context.read<FirebaseAuthService>().cachedUserProfile?.isAdminBypass == true)
              IconButton(
                icon: const Icon(LucideIcons.shield, color: Colors.indigo),
                onPressed: _showManageAdminsSheet,
                tooltip: 'Manage Admins',
              ),
            IconButton(
              icon: const Icon(LucideIcons.trophy, color: Colors.amber),
              onPressed: _showLeaderboard,
              tooltip: 'Leaderboard',
            ),
          ],
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 1,
          bottom: TabBar(
            labelColor: theme.colorScheme.primary,
            unselectedLabelColor: Colors.grey,
            indicatorColor: theme.colorScheme.primary,
            tabs: const [
              Tab(text: 'Feed'),
              Tab(text: 'Resources'),
              Tab(text: 'Events'),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildFeedTab(), _buildResourcesTab(), _buildEventsTab()],
        ),
      ),
    );
  }

  List<Widget> _parseResponseAndBuildCards(
    String text,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    final List<Widget> widgets = [];
    final isDark = theme.brightness == Brightness.dark;

    final lines = text.split('\n');
    for (final line in lines) {
      final trimmedLine = line.trim();
      if (trimmedLine.isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      final eventRegex = RegExp(r'\[EVENT:([a-zA-Z0-9_-]+)\]');
      final hubRegex = RegExp(r'\[HUB:([a-zA-Z0-9_-]+)\]');

      final eventMatches = eventRegex.allMatches(line);
      final hubMatches = hubRegex.allMatches(line);

      // Clean the line by removing raw recommendation tags
      String cleanLine = line
          .replaceAll(RegExp(r'\[EVENT:[a-zA-Z0-9_-]+\]'), '')
          .replaceAll(RegExp(r'\[HUB:[a-zA-Z0-9_-]+\]'), '')
          .trim();

      // Skip bullet points if they become empty after removing tags
      if (cleanLine == '-' || cleanLine == '*' || cleanLine == '•') {
        cleanLine = '';
      }

      if (cleanLine.isNotEmpty) {
        widgets.add(
          MarkdownBody(
            data: cleanLine,
            styleSheet: MarkdownStyleSheet(
              p: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 14,
                height: 1.4,
              ),
              h1: TextStyle(
                color: colorScheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              h2: TextStyle(
                color: colorScheme.primary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              h3: TextStyle(
                color: colorScheme.primary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
              listBullet: TextStyle(color: colorScheme.primary),
            ),
          ),
        );
      }

      // Add deep-linked cards immediately under the sentence/paragraph referencing them
      for (final match in eventMatches) {
        final eventId = match.group(1);
        if (eventId != null) {
          widgets.add(
            FutureBuilder<Event?>(
              future: context.read<FirestoreService>().getEventById(eventId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData &&
                    snapshot.data != null) {
                  final event = snapshot.data!;
                  return _buildEventDeepLinkCard(event, theme, colorScheme, l);
                }
                return const SizedBox.shrink();
              },
            ),
          );
        }
      }

      for (final match in hubMatches) {
        final hubId = match.group(1);
        if (hubId != null) {
          widgets.add(
            FutureBuilder<Map<String, dynamic>?>(
              future: _fetchHubDetails(hubId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done &&
                    snapshot.hasData &&
                    snapshot.data != null) {
                  final hub = snapshot.data!;
                  return _buildHubDeepLinkCard(
                    hubId,
                    hub,
                    theme,
                    colorScheme,
                    l,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          );
        }
      }
    }

    return widgets;
  }

  Future<Map<String, dynamic>?> _fetchHubDetails(String hubId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('hubs')
          .doc(hubId)
          .get();
      if (doc.exists && doc.data() != null) {
        return doc.data();
      }
      final orgDoc = await FirebaseFirestore.instance
          .collection('organization_hubs')
          .doc(hubId)
          .get();
      if (orgDoc.exists && orgDoc.data() != null) {
        final data = orgDoc.data()!;
        return {
          'name': data['name'] ?? data['titleBranding'] ?? 'Org Hub',
          'description': data['titleBranding'] ?? 'Premium Organization Hub',
          'logoUrl': data['hub_logo_url'] ?? data['logoUrl'] ?? '',
          'isOrgHub': true,
        };
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Widget _buildEventDeepLinkCard(
    Event event,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/event-detail/${event.id}', extra: event);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.primary.withAlpha(30)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 50,
                  height: 50,
                  color: colorScheme.primary.withAlpha(20),
                  child: event.imageUrl.isNotEmpty
                      ? buildEventureImage(
                          imageUrl: event.imageUrl,
                          fit: BoxFit.cover,
                        )
                      : Icon(LucideIcons.calendar, color: colorScheme.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 12,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.displayLocation,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: colorScheme.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHubDeepLinkCard(
    String hubId,
    Map<String, dynamic> hub,
    ThemeData theme,
    ColorScheme colorScheme,
    AppLocalizations l,
  ) {
    final name = hub['name'] as String? ?? 'Community Hub';
    final description = hub['description'] as String? ?? '';
    final logoUrl = hub['logoUrl'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(top: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/hub-detail/$hubId');
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.primary.withAlpha(30)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 50,
                  height: 50,
                  color: colorScheme.primary.withAlpha(20),
                  child: logoUrl.isNotEmpty
                      ? buildEventureImage(imageUrl: logoUrl, fit: BoxFit.cover)
                      : Icon(LucideIcons.users, color: colorScheme.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                color: colorScheme.primary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPostOptionsMenu(
    BuildContext context,
    HubPost post,
    bool isMe,
    bool isAdmin,
  ) {
    final hub = _hub;
    if (hub == null) return;
    HapticFeedback.mediumImpact();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['👍', '❤️', '🔥', '😂', '👏'].map((emoji) {
                    final user = context.read<FirebaseAuthService>().currentUser;
                    final hasReacted = post.reactions[emoji]?.contains(user?.uid) ?? false;
                    return GestureDetector(
                      onTap: () async {
                        Navigator.pop(ctx);
                        if (user != null) {
                          HapticFeedback.lightImpact();
                          final firestoreService = context.read<FirestoreService>();
                          final userProfile = await firestoreService.getUserProfile(user.uid);
                          final isPremium = userProfile?.isUserPremiumOrUnlocked ?? false;
                          await firestoreService.toggleHubPostReaction(hub.id, post.id, emoji, user.uid, isPremium: isPremium);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: hasReacted ? theme.colorScheme.primary.withAlpha(50) : (isDark ? Colors.grey.withAlpha(20) : Colors.grey.shade100),
                          shape: BoxShape.circle,
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Divider(),
              ListTile(
                leading: Icon(
                  LucideIcons.reply,
                  color: theme.colorScheme.primary,
                ),
                title: const Text(
                  'Javob berish (Reply)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _replyingToPost = post;
                    _editingPost = null;
                  });
                  _postFocusNode.requestFocus();
                },
              ),
              if (isMe)
                ListTile(
                  leading: Icon(
                    LucideIcons.edit3,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Xabarni tahrirlash',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _editingPost = post;
                      _replyingToPost = null;
                    });
                    _postController.text = post.text;
                    _postFocusNode.requestFocus();
                  },
                ),
              if (isMe || isAdmin)
                ListTile(
                  leading: const Icon(LucideIcons.trash2, color: Colors.red),
                  title: const Text(
                    "Xabarni o'chirish",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (dialogCtx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        title: const Text(
                          "Xabarni o'chirish",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        content: Text(AppLocalizations.of(context).get('confirmDeleteMessageHub')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogCtx, false),
                            child: Text(AppLocalizations.of(context).get('cancel')),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () => Navigator.pop(dialogCtx, true),
                            child: const Text(
                              "O'chirish",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && mounted) {
                      await context.read<FirestoreService>().deleteHubPost(
                        hub.id,
                        post.id,
                      );
                    }
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showEditPostDialog(BuildContext context, HubPost post) {
    final hub = _hub;
    if (hub == null) return;
    final controller = TextEditingController(text: post.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Xabarni tahrirlash',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            hintText: 'Yangi xabar matnini kiriting...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context).get('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final newText = controller.text.trim();
              if (newText.isNotEmpty && newText != post.text) {
                await context.read<FirestoreService>().updateHubPost(
                  hub.id,
                  post.id,
                  newText,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Saqlash',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
