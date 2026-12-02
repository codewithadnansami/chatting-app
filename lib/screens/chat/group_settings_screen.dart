import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../models/group_model.dart';

class GroupSettingsScreen extends StatefulWidget {
  final GroupModel group;
  const GroupSettingsScreen({super.key, required this.group});

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;

  bool get isAdmin {
    final member = widget.group.memberDetails.firstWhere(
      (m) => m.uid == currentUser?.uid,
      orElse: () => GroupMember(uid: '', role: 'member', joinedAt: DateTime.now()),
    );
    return member.role == 'admin';
  }

  Future<void> _updateDescription() async {
    final controller = TextEditingController(text: widget.group.description);
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Description"),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: "Enter group description"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('groups')
                  .doc(widget.group.id)
                  .update({'description': controller.text.trim()});
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Group Info"),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                // Logic to change group name or photo
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundImage: NetworkImage(widget.group.groupPic),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.group.name,
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Group · ${widget.group.members.length} members",
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Description",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      if (isAdmin)
                        GestureDetector(
                          onTap: _updateDescription,
                          child: const Text("Edit", style: TextStyle(color: AppColors.primaryPurple)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.group.description.isEmpty
                        ? "No description set"
                        : widget.group.description,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(height: 48),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  const Text(
                    "Members",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const Spacer(),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () {
                        // Logic to add members
                      },
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: const Text("Add"),
                    ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.group.memberDetails.length,
              itemBuilder: (context, index) {
                final member = widget.group.memberDetails[index];
                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance.collection('users').doc(member.uid).get(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox.shrink();
                    final userData = snapshot.data!.data() as Map<String, dynamic>;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(userData['profilePic'] ?? 'https://i.pravatar.cc/150'),
                      ),
                      title: Text(userData['name'] ?? 'User'),
                      subtitle: Text(member.uid == widget.group.createdBy ? "Creator" : member.role),
                      trailing: member.role == 'admin'
                          ? const Icon(Icons.verified_user, color: AppColors.primaryPurple, size: 18)
                          : null,
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 32),
            _buildActionTile("Mute Notifications", Icons.notifications_off_outlined, () {}),
            _buildActionTile("Exit Group", Icons.exit_to_app_rounded, () {}, isDestructive: true),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile(String label, IconData icon, VoidCallback onTap, {bool isDestructive = false}) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: isDestructive ? Colors.red : AppColors.textPrimary),
      title: Text(
        label,
        style: TextStyle(
          color: isDestructive ? Colors.red : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
