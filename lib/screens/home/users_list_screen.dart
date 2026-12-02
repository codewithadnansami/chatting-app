import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../chat/chat_screen.dart';
import '../../core/constants/app_colors.dart';

class UsersListScreen extends StatefulWidget {
  const UsersListScreen({super.key});

  @override
  State<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  Map<String, dynamic>? _currentUserData;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserInfo();
  }

  Future<void> _fetchCurrentUserInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (mounted) setState(() => _currentUserData = doc.data());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.black : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary, fontSize: 16),
          decoration: InputDecoration(
            hintText: "Search by username or ID...",
            hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.grey.shade400, fontSize: 16),
            border: InputBorder.none,
          ),
          onChanged: (val) => setState(() => _searchQuery = val.trim()),
        ),
        actions: [
          if (_searchQuery.isNotEmpty)
            IconButton(
              icon: Icon(Icons.close, color: isDark ? Colors.white : AppColors.textPrimary), 
              onPressed: () => setState(() {
                _searchController.clear();
                _searchQuery = "";
              })
            )
        ],
      ),
      body: _searchQuery.isEmpty ? _buildNearbyUsers() : _buildGlobalSearch(),
    );
  }

  Widget _buildNearbyUsers() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_currentUserData == null) return const Center(child: CircularProgressIndicator(color: AppColors.primaryPurple));

    final userState = _currentUserData!['state'] ?? 'Unknown';
    final userCity = _currentUserData!['city'] ?? 'Unknown';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: Text(
            "Users in $userCity, $userState",
            style: TextStyle(
              fontWeight: FontWeight.bold, 
              color: isDark ? Colors.white54 : AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('state', isEqualTo: userState)
                .limit(50)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox();
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(child: Text("No users found nearby", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)));
              }
              
              final users = snapshot.data!.docs
                  .where((doc) => doc.id != FirebaseAuth.instance.currentUser?.uid)
                  .toList();

              return _buildUserList(users);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGlobalSearch() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: _searchQuery.toLowerCase())
          .where('username', isLessThanOrEqualTo: '${_searchQuery.toLowerCase()}\uf8ff')
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.primaryPurple));
        
        final users = snapshot.data!.docs
            .where((doc) => doc.id != FirebaseAuth.instance.currentUser?.uid)
            .toList();

        return _buildUserList(users);
      },
    );
  }

  Widget _buildUserList(List<DocumentSnapshot> users) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (users.isEmpty) return Center(child: Text("No users found", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final userData = users[index].data() as Map<String, dynamic>;
        final String name = userData['name'] ?? 'User';
        final String bio = userData['bio'] ?? 'Hey there! I am using Chat App.';
        final String userImage = userData['profilePic'] ?? "https://i.pravatar.cc/150?u=${users[index].id}";

        return GestureDetector(
          onTap: () => _startChat(users[index].id, name),
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: isDark ? Colors.white10 : AppColors.bgColor,
                  backgroundImage: NetworkImage(userImage),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bio,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white54 : AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primaryPurple.withOpacity(0.5), size: 22),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _startChat(String otherUserId, String? name) async {
    String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    List<String> participants = [currentUserId, otherUserId];
    participants.sort();
    String chatId = participants.join('_');

    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'id': chatId,
      'participants': participants,
      'lastMessage': '',
      'lastMessageTime': DateTime.now().millisecondsSinceEpoch,
    }, SetOptions(merge: true));

    if (mounted) {
      Navigator.push(context, MaterialPageRoute(
        builder: (context) => ChatScreen(userName: name ?? 'User', chatId: chatId),
      ));
    }
  }
}
