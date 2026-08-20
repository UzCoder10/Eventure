import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/models/user_model.dart';

class SuperadminPanelScreen extends StatefulWidget {
  const SuperadminPanelScreen({super.key});

  @override
  State<SuperadminPanelScreen> createState() => _SuperadminPanelScreenState();
}

class _SuperadminPanelScreenState extends State<SuperadminPanelScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  UserModel? _foundUser;
  String? _errorMsg;

  Future<void> _searchUser() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMsg = null;
      _foundUser = null;
    });

    try {
      final usersRef = FirebaseFirestore.instance.collection('users');
      QuerySnapshot snapshot;
      
      if (query.contains('@')) {
        snapshot = await usersRef.where('email', isEqualTo: query.toLowerCase()).limit(1).get();
      } else {
        snapshot = await usersRef.where('username', isEqualTo: query.toLowerCase()).limit(1).get();
      }

      if (snapshot.docs.isEmpty) {
        snapshot = await usersRef.where('uid', isEqualTo: query).limit(1).get();
      }

      if (snapshot.docs.isEmpty) {
        setState(() => _errorMsg = "User not found.");
      } else {
        final doc = snapshot.docs.first;
        setState(() {
          _foundUser = UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        });
      }
    } catch (e) {
      setState(() => _errorMsg = "Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update(data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User updated successfully')));
      }
      // Re-fetch to update UI
      _searchUser();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update user: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Superadmin Panel', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.indigo.withOpacity(0.1),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Search User", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Enter Email, Username, or UID',
                      prefixIcon: const Icon(LucideIcons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    onSubmitted: (_) => _searchUser(),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _searchUser,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Search'),
                ),
              ],
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 24),
              Text(_errorMsg!, style: const TextStyle(color: Colors.red)),
            ],
            if (_foundUser != null) ...[
              const SizedBox(height: 32),
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundImage: _foundUser!.profileImageUrl.isNotEmpty ? NetworkImage(_foundUser!.profileImageUrl) : null,
                        child: _foundUser!.profileImageUrl.isEmpty ? Text(_foundUser!.fullName.isNotEmpty ? _foundUser!.fullName[0].toUpperCase() : '?') : null,
                      ),
                      title: Text(_foundUser!.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('@${_foundUser!.username} • ${_foundUser!.email}'),
                      trailing: IconButton(
                        icon: const Icon(LucideIcons.copy, size: 16),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _foundUser!.uid));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UID copied')));
                        },
                      ),
                    ),
                    const Divider(height: 32),
                    SwitchListTile(
                      title: const Text('Is Organizer', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Grants global organizer privileges (can create hubs/events)'),
                      value: _foundUser!.role == 'organizer',
                      activeColor: Colors.indigo,
                      onChanged: (val) {
                        _updateUser(_foundUser!.uid, {'role': val ? 'organizer' : 'participant'});
                      },
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Manual Premium', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                      subtitle: const Text('Unlocks Pro features (Except AI Chat & AI Creator)'),
                      value: _foundUser!.isManualPro,
                      activeColor: Colors.amber,
                      onChanged: (val) {
                        _updateUser(_foundUser!.uid, {'isManualPro': val});
                      },
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Global Admin', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      subtitle: const Text('Danger: Grants this user Superadmin / Admin access'),
                      value: _foundUser!.isAdmin,
                      activeColor: Colors.red,
                      onChanged: (val) {
                        _updateUser(_foundUser!.uid, {'isAdmin': val});
                      },
                    ),
                  ],
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
