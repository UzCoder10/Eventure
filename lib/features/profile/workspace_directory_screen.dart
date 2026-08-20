import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/models/organization.dart';
import '../../core/models/user_model.dart';
import '../../core/models/hub.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/premium_widgets.dart';

class WorkspaceDirectoryScreen extends StatefulWidget {
  const WorkspaceDirectoryScreen({super.key});

  @override
  State<WorkspaceDirectoryScreen> createState() =>
      _WorkspaceDirectoryScreenState();
}

class _WorkspaceDirectoryScreenState extends State<WorkspaceDirectoryScreen> {
  List<Organization> _organizations = [];
  Organization? _selectedOrg;
  bool _loadingOrgs = true;
  List<Map<String, dynamic>> _resolvedTeamMembers = [];
  bool _loadingTeam = false;

  // Workspace Hubs State
  bool _globalHubExists = false;
  Hub? _globalHub;

  final List<String> _regions = [
    'Xorazm',
    'Toshkent',
    'Nukus',
    'Samarqand',
    'Sirdaryo',
    'Farg\'ona',
    'Buxoro',
    'Namangan',
    'Andijon',
    'Jizzax',
    'Navoiy',
    'Qashqadaryo',
    'Surxondaryo',
  ];

  @override
  void initState() {
    super.initState();
    _loadOrgs();
  }

  Future<void> _loadOrgs({String? preserveOrgId}) async {
    final authService = context.read<FirebaseAuthService>();
    final user = authService.currentUser;
    if (user == null) return;
    final firestore = context.read<FirestoreService>();
    try {
      final orgs = await firestore.getOrganizationsForRepresentative(user.uid);
      if (mounted) {
        setState(() {
          _organizations = orgs;
          if (preserveOrgId != null) {
            _selectedOrg = orgs.firstWhere(
              (o) => o.id == preserveOrgId,
              orElse: () => orgs.isNotEmpty ? orgs.first : orgs.first,
            );
          } else {
            _selectedOrg = orgs.isNotEmpty ? orgs.first : null;
          }
          _loadingOrgs = false;
        });
        if (_selectedOrg != null) {
          _loadTeamMembers(_selectedOrg!);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingOrgs = false);
      }
    }
  }

  Future<void> _loadTeamMembers(Organization org) async {
    setState(() => _loadingTeam = true);
    _checkWorkspaceHubs(org);
    final firestore = context.read<FirestoreService>();
    final List<Map<String, dynamic>> resolved = [];

    // Add representatives and team members
    final allUids = {...org.representatives, ...org.teamMembers.keys};

    for (final uid in allUids) {
      final userProfile = await firestore.getUserProfile(uid);
      if (userProfile != null) {
        final role =
            org.teamMembers[uid] ??
            (org.ownerUid == uid ? 'owner' : 'representative');
        final region = org.teamRegions[uid] ?? 'All / National';
        resolved.add({'profile': userProfile, 'role': role, 'region': region});
      }
    }

    if (mounted) {
      setState(() {
        _resolvedTeamMembers = resolved;
        _loadingTeam = false;
      });
    }
  }

  void _showAddMemberDialog() {
    final searchCtrl = TextEditingController();
    UserModel? foundUser;
    bool searching = false;
    String selectedRole = 'Volunteer';
    String selectedRegion = 'All / National';
    String? lookupError;
    final l = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          Future<void> performLookup() async {
            final query = searchCtrl.text.trim();
            if (query.isEmpty) {
              setModalState(() {
                searching = false;
                foundUser = null;
                lookupError = null;
              });
              return;
            }

            setModalState(() {
              searching = true;
              foundUser = null;
              lookupError = null;
            });

            final firestore = context.read<FirestoreService>();
            UserModel? user;
            if (query.contains('@')) {
              user = await firestore.getUserByEmail(query);
            } else {
              user = await firestore.getUserByUsername(query);
            }

            setModalState(() {
              searching = false;
              if (user != null) {
                foundUser = user;
              } else {
                lookupError = 'No user found matching search query';
              }
            });
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              l.get('addWorkspaceMember'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: searchCtrl,
                    onChanged: (val) {
                      performLookup();
                    },
                    decoration: InputDecoration(
                      labelText: l.get('searchEmailUsername'),
                      suffixIcon: IconButton(
                        icon: const Icon(LucideIcons.search),
                        onPressed: performLookup,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onSubmitted: (_) => performLookup(),
                  ),
                  const SizedBox(height: 12),
                  if (searching)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (lookupError != null &&
                      searchCtrl.text.trim().length > 2)
                    Text(
                      lookupError!,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    )
                  else if (foundUser != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colorScheme.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundImage:
                                foundUser!.profileImageUrl.isNotEmpty
                                ? NetworkImage(foundUser!.profileImageUrl)
                                : null,
                            child: foundUser!.profileImageUrl.isEmpty
                                ? Text(
                                    foundUser!.fullName
                                        .substring(0, 1)
                                        .toUpperCase(),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  foundUser!.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '@${foundUser!.username}',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            LucideIcons.checkCircle2,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.get('selectSystemRole'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      items: ['Volunteer', 'Organizer', 'Judge', 'Mentor']
                          .map(
                            (role) => DropdownMenuItem(
                              value: role,
                              child: Text(role),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedRole = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.get('assignGeofencedRegion'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedRegion,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      items: ['All / National', ..._regions]
                          .map(
                            (reg) => DropdownMenuItem(
                              value: reg,
                              child: Text(
                                reg == 'All / National'
                                    ? l.get('allNational')
                                    : reg,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedRegion = val);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.get('cancel')),
              ),
              ElasticScaleFeedback(
                onTap: foundUser == null
                    ? null
                    : () async {
                        final firestore = context.read<FirestoreService>();
                        final orgId = _selectedOrg!.id;
                        final userToAdd = foundUser!;
                        final roleToAdd = selectedRole;
                        final regionToAdd = selectedRegion;

                        // Immediate real-time UI update
                        setState(() {
                          _resolvedTeamMembers.removeWhere(
                            (m) =>
                                (m['profile'] as UserModel).uid ==
                                userToAdd.uid,
                          );
                          _resolvedTeamMembers.add({
                            'profile': userToAdd,
                            'role': roleToAdd,
                            'region': regionToAdd,
                          });
                        });

                        Navigator.pop(ctx);

                        await firestore.addTeamMember(
                          orgId,
                          userToAdd.uid,
                          roleToAdd,
                          regionToAdd,
                        );

                        if (mounted) {
                          _loadOrgs(preserveOrgId: orgId);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: foundUser == null
                        ? Colors.grey
                        : colorScheme.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    l.get('addMember'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.get('orgDirectory'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: PremiumBackground(
        child: _loadingOrgs
            ? const Center(child: CircularProgressIndicator())
            : _organizations.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.users,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.get('noOrgsFound'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      l.get('mustOwnOrRepresentOrg'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    l.get('activeOrganization'),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Organization>(
                    initialValue: _selectedOrg,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    items: _organizations
                        .map(
                          (org) => DropdownMenuItem(
                            value: org,
                            child: Text(org.orgName),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedOrg = val);
                        _loadTeamMembers(val);
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  _buildWorkspaceHubsSection(theme, l, colorScheme),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l.get('rosterPermissions'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      ElasticScaleFeedback(
                        onTap: _showAddMemberDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.plus,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l.get('addMember'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_loadingTeam)
                    const Center(child: CircularProgressIndicator())
                  else if (_resolvedTeamMembers.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32.0),
                        child: Text(
                          l.get('noTeamMembers'),
                          style: TextStyle(color: Colors.grey.shade500),
                        ),
                      ),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _resolvedTeamMembers.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = _resolvedTeamMembers[index];
                        final profile = item['profile'] as UserModel;
                        final role = item['role'] as String;
                        final region = item['region'] as String;

                        return Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          elevation: 0,
                          borderOnForeground: false,
                          color: theme.brightness == Brightness.dark
                              ? Colors.white.withValues(alpha: 0.05)
                              : theme.colorScheme.surface,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundImage:
                                      profile.profileImageUrl.isNotEmpty
                                      ? NetworkImage(profile.profileImageUrl)
                                      : null,
                                  child: profile.profileImageUrl.isEmpty
                                      ? Text(
                                          profile.fullName
                                              .substring(0, 1)
                                              .toUpperCase(),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.fullName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '@${profile.username} • ${profile.email}',
                                        style: TextStyle(
                                          color: Colors.grey.shade500,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.primary
                                                  .withValues(alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              role.toUpperCase(),
                                              style: TextStyle(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.withValues(
                                                alpha: 0.15,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              region == 'All / National'
                                                  ? l.get('allNational')
                                                  : region,
                                              style: const TextStyle(
                                                color: Colors.orange,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (role != 'owner' &&
                                    profile.uid !=
                                        context
                                            .read<FirebaseAuthService>()
                                            .currentUser
                                            ?.uid)
                                  ElasticScaleFeedback(
                                    onTap: () async {
                                      final targetUid = profile.uid;
                                      final orgId = _selectedOrg!.id;

                                      // Dynamic state injection for instant UI feedback
                                      setState(() {
                                        _resolvedTeamMembers.removeWhere(
                                          (m) =>
                                              (m['profile'] as UserModel).uid ==
                                              targetUid,
                                        );
                                      });

                                      final firestore = context
                                          .read<FirestoreService>();
                                      await firestore.removeTeamMember(
                                        orgId,
                                        targetUid,
                                      );
                                      _loadOrgs(preserveOrgId: orgId);
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: Icon(
                                        LucideIcons.trash2,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 40),
                ],
              ),
      ),
    );
  }

  Future<void> _checkWorkspaceHubs(Organization org) async {
    final firestore = context.read<FirestoreService>();
    final globalHubId = '${org.id}_global';
    final gh = await firestore.getHub(globalHubId);
    if (mounted) {
      setState(() {
        _globalHubExists = gh != null;
        _globalHub = gh;
      });
    }
  }

  Future<void> _openPrivateHub() async {
    if (_selectedOrg == null) return;
    final firestore = context.read<FirestoreService>();
    final privateHubId = '${_selectedOrg!.id}_private';

    setState(() => _loadingTeam = true);
    try {
      final exists = await firestore.getHub(privateHubId) != null;
      if (!exists) {
        final privateHub = Hub(
          id: privateHubId,
          name: '${_selectedOrg!.orgName} (Private Team)',
          description:
              'Private team workspace hub for ${_selectedOrg!.orgName}.',
          iconName: 'briefcase',
          category: 'Volunteering & Community',
          isPrivate: true,
          workspaceId: _selectedOrg!.id,
          createdAt: DateTime.now(),
        );
        await firestore.createHub(privateHub);
      }

      if (mounted) {
        context.push('/hub-detail/$privateHubId');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).get('errorOpeningPrivateHub')} $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingTeam = false);
      }
    }
  }

  Future<void> _createGlobalHub() async {
    if (_selectedOrg == null) return;
    final firestore = context.read<FirestoreService>();
    final globalHubId = '${_selectedOrg!.id}_global';

    setState(() => _loadingTeam = true);
    try {
      final globalHub = Hub(
        id: globalHubId,
        name: '${_selectedOrg!.orgName} Global Hub',
        description:
            'Official global community hub for ${_selectedOrg!.orgName}. Join to discuss and connect!',
        iconName: 'rocket',
        category: 'Volunteering & Community',
        isPrivate: false,
        workspaceId: _selectedOrg!.id,
        avatarUrl: _selectedOrg!.logoUrl,
        createdAt: DateTime.now(),
      );
      await firestore.createHub(globalHub);

      if (mounted) {
        setState(() {
          _globalHub = globalHub;
          _globalHubExists = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).get('globalHubCreated')),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).get('errorCreatingGlobalHub')} $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingTeam = false);
      }
    }
  }

  Future<void> _uploadGlobalHubLogo() async {
    if (_selectedOrg == null || _globalHub == null) return;
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (pickedFile != null) {
      setState(() => _loadingTeam = true);
      try {
        final file = File(pickedFile.path);
        final fileName =
            '${_selectedOrg!.id}_global_hub_logo_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = FirebaseStorage.instance
            .refFromURL('gs://eventure-uz')
            .child('hub_logos')
            .child(fileName);
        await ref.putFile(file);
        final downloadUrl = await ref.getDownloadURL();

        final firestore = context.read<FirestoreService>();
        final updatedHub = Hub(
          id: _globalHub!.id,
          name: _globalHub!.name,
          description: _globalHub!.description,
          iconName: _globalHub!.iconName,
          category: _globalHub!.category,
          membersCount: _globalHub!.membersCount,
          createdAt: _globalHub!.createdAt,
          isPrivate: _globalHub!.isPrivate,
          workspaceId: _globalHub!.workspaceId,
          avatarUrl: downloadUrl,
        );
        await firestore.createHub(updatedHub);

        if (mounted) {
          setState(() {
            _globalHub = updatedHub;
            _globalHubExists = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).get('globalHubLogoUpdated')),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('${AppLocalizations.of(context).get('failedToUploadLogo')} $e')));
        }
      } finally {
        if (mounted) {
          setState(() => _loadingTeam = false);
        }
      }
    }
  }

  Future<void> _editGlobalHubDetails() async {
    if (_globalHub == null) return;

    final nameController = TextEditingController(text: _globalHub!.name);
    final descController = TextEditingController(text: _globalHub!.description);

    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Edit Global Hub Details',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Hub Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Hub Description',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context).get('cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = nameController.text.trim();
                final newDesc = descController.text.trim();
                if (newName.isEmpty || newDesc.isEmpty) return;

                Navigator.pop(ctx);
                setState(() => _loadingTeam = true);
                try {
                  await FirebaseFirestore.instance
                      .collection('hubs')
                      .doc(_globalHub!.id)
                      .update({'name': newName, 'description': newDesc});

                  if (mounted) {
                    setState(() {
                      _globalHub = Hub(
                        id: _globalHub!.id,
                        name: newName,
                        description: newDesc,
                        iconName: _globalHub!.iconName,
                        category: _globalHub!.category,
                        isPrivate: _globalHub!.isPrivate,
                        workspaceId: _globalHub!.workspaceId,
                        avatarUrl: _globalHub!.avatarUrl,
                        createdAt: _globalHub!.createdAt,
                        membersCount: _globalHub!.membersCount,
                      );
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Global Hub details updated successfully!',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${AppLocalizations.of(context).get('errorUpdatingGlobalHub')} $e')),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() => _loadingTeam = false);
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(AppLocalizations.of(context).get('saveChanges')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteGlobalHub() async {
    if (_globalHub == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Delete Global Hub?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to delete the Global Brand Hub? This action is permanent and cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(AppLocalizations.of(context).get('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(AppLocalizations.of(context).get('deleteEvent')),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => _loadingTeam = true);
    try {
      await FirebaseFirestore.instance
          .collection('hubs')
          .doc(_globalHub!.id)
          .delete();

      if (mounted) {
        setState(() {
          _globalHubExists = false;
          _globalHub = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).get('globalHubDeleted')),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context).get('errorDeletingGlobalHub')} $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingTeam = false);
      }
    }
  }

  Widget _buildWorkspaceHubsSection(
    ThemeData theme,
    AppLocalizations l,
    ColorScheme colorScheme,
  ) {
    if (_selectedOrg == null) return const SizedBox.shrink();
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A0F1D) : theme.cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.home, color: colorScheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                l.get('workspaceHubs'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Private Hub Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.lock,
                    color: Colors.amber,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.get('privateTeamHub'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.get('privateTeamHubDesc'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _openPrivateHub,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    l.get('openChat'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Global Brand Hub Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.green.withValues(alpha: 0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.globe,
                    color: Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.get('globalBrandHub'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.get('globalBrandHubDesc'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_globalHubExists)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: ElevatedButton(
                            onPressed: _createGlobalHub,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              l.get('createGlobalHub'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () => context.push(
                                '/hub-detail/${_globalHub!.id}',
                                extra: _globalHub,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                l.get('openChat'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _uploadGlobalHubLogo,
                              icon: const Icon(LucideIcons.image, size: 14),
                              label: Text(
                                l.get('changeBrandLogo'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _editGlobalHubDetails,
                              icon: const Icon(LucideIcons.edit, size: 18),
                              color: colorScheme.primary,
                              tooltip: 'Edit Details',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                            IconButton(
                              onPressed: _deleteGlobalHub,
                              icon: const Icon(LucideIcons.trash2, size: 18),
                              color: Colors.red,
                              tooltip: 'Delete Hub',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
