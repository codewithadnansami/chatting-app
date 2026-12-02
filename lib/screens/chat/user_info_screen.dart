import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';

class UserInfoScreen extends StatefulWidget {
  final String userId;
  final bool isGroup;
  final String? groupId;

  const UserInfoScreen({
    super.key, 
    required this.userId, 
    this.isGroup = false,
    this.groupId,
  });

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  bool _isMuted = false;
  bool _isBlocked = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(widget.isGroup ? "Group Info" : "User Info", style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary)),
        backgroundColor: isDark ? Colors.black : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: isDark ? Colors.white : AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection(widget.isGroup ? 'groups' : 'users')
            .doc(widget.isGroup ? widget.groupId : widget.userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.primaryPurple));
          
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data == null) return Center(child: Text("Info not found", style: TextStyle(color: isDark ? Colors.white : Colors.black)));

          final String name = data['name'] ?? 'User';
          final String displayPic = data[widget.isGroup ? 'groupPic' : 'profilePic'] ?? 'https://i.pravatar.cc/150';
          final String bio = data[widget.isGroup ? 'description' : 'bio'] ?? (widget.isGroup ? "No description" : "Hey there! I am using Chat App.");

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundColor: isDark ? AppColors.darkSurface : AppColors.bgColor,
                        backgroundImage: NetworkImage(displayPic),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        name,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary),
                      ),
                      if (!widget.isGroup)
                        Text(
                          "@${data['username'] ?? 'username'}",
                          style: TextStyle(color: isDark ? Colors.grey : AppColors.textSecondary, fontSize: 14),
                        ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),
                
                _buildSectionHeader(widget.isGroup ? "Description" : "About / Bio"),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      bio,
                      style: TextStyle(color: isDark ? Colors.white70 : AppColors.textSecondary, fontSize: 15),
                    ),
                  ),
                ),

                Divider(height: 48, thickness: 1, color: isDark ? Colors.grey.shade900 : const Color(0xFFF5F5F5)),

                _buildActionTile(
                  "Mute Notifications", 
                  _isMuted ? Icons.notifications_off : Icons.notifications_none_rounded, 
                  () => setState(() => _isMuted = !_isMuted),
                  trailing: Switch(
                    value: _isMuted,
                    onChanged: (val) => setState(() => _isMuted = val),
                    activeColor: AppColors.primaryPurple,
                  ),
                ),

                if (!widget.isGroup)
                  _buildActionTile(
                    "Block User", 
                    Icons.block_flipped, 
                    () => setState(() => _isBlocked = !_isBlocked),
                    isDestructive: true,
                    trailing: Switch(
                      value: _isBlocked,
                      onChanged: (val) => setState(() => _isBlocked = val),
                      activeColor: Colors.red,
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildActionTile(String label, IconData icon, VoidCallback onTap, {bool isDestructive = false, Widget? trailing}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDestructive ? Colors.red.withOpacity(0.1) : AppColors.primaryPurple.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: isDestructive ? Colors.red : AppColors.primaryPurple, size: 20),
      ),
      title: Text(
        label, 
        style: TextStyle(
          color: isDestructive ? Colors.red : (isDark ? Colors.white : AppColors.textPrimary),
          fontWeight: FontWeight.w600
        ),
      ),
      trailing: trailing ?? Icon(Icons.arrow_forward_ios_rounded, color: isDark ? Colors.grey.shade800 : Colors.grey.shade300, size: 14),
    );
  }
}
