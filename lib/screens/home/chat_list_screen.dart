import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../widgets/chat_tile.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:intl/intl.dart';
import '../chat/chat_screen.dart';
import '../chat/group_chat_screen.dart';
import 'users_list_screen.dart';
import 'create_group_screen.dart';
import 'requests_list_screen.dart';
import '../../core/constants/app_colors.dart';
import '../../services/chat_service.dart';
import '../../services/request_service.dart';
import '../../services/group_service.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ChatService _chatService = ChatService();
  final RequestService _requestService = RequestService();
  final GroupService _groupService = GroupService();
  bool _isSearching = false;
  String _searchQuery = "";
  int _activeTab = 0; 

  // In-memory cache to prevent flickering for other users
  static final Map<String, Map<String, dynamic>> _userCache = {};

  void _showChatOptions(String chatId, String userName, bool isGroup) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey[isDark ? 800 : 300], borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text("Options for $userName", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: isDark ? Colors.white : AppColors.textPrimary)),
              const SizedBox(height: 20),
              if (!isGroup) ...[
                _buildOptionItem(
                  icon: Icons.delete_outline_rounded,
                  label: "Delete Chat List",
                  subtitle: "Removes this person from your chat list",
                  color: Colors.redAccent,
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await _showConfirmDialog("Delete Chat List", "This will remove the chat from your list.");
                    if (confirm) await _chatService.deleteChat(chatId);
                  },
                ),
                _buildOptionItem(
                  icon: Icons.clear_all_rounded,
                  label: "Clear Chat Messages",
                  subtitle: "Deletes all messages in this conversation",
                  color: AppColors.primaryPurple,
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await _showConfirmDialog("Clear Chat", "This will permanently delete all messages.");
                    if (confirm) await _chatService.clearChat(chatId);
                  },
                ),
              ] else ...[
                _buildOptionItem(
                  icon: Icons.exit_to_app_rounded,
                  label: "Exit Group",
                  subtitle: "You will no longer be a member of this group",
                  color: Colors.orangeAccent,
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await _showConfirmDialog("Exit Group", "Are you sure you want to leave this group?");
                    if (confirm) await _groupService.leaveGroup(chatId);
                  },
                ),
                _buildOptionItem(
                  icon: Icons.delete_forever_rounded,
                  label: "Delete Group",
                  subtitle: "Permanently delete group and all messages (Admin only)",
                  color: Colors.redAccent,
                  onTap: () async {
                    Navigator.pop(context);
                    final confirm = await _showConfirmDialog("Delete Group", "This action is permanent and cannot be undone.");
                    if (confirm) await _groupService.deleteGroup(chatId);
                  },
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionItem({required IconData icon, required String label, required String subtitle, required Color color, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(label, style: TextStyle(color: color == Colors.redAccent ? color : (isDark ? Colors.white : AppColors.textPrimary), fontWeight: FontWeight.w600, fontSize: 16)),
      subtitle: Text(subtitle, style: TextStyle(color: isDark ? Colors.grey : AppColors.textSecondary, fontSize: 13)),
    );
  }

  Future<bool> _showConfirmDialog(String title, String content) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.bold)),
        content: Text(content, style: TextStyle(color: isDark ? Colors.grey : AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: title.contains("Delete") || title.contains("Exit") ? Colors.redAccent : AppColors.primaryPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text("Confirm"),
          ),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final currentUserId = authProvider.user?.uid;
    final currentUserModel = authProvider.userModel;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (currentUserId == null) {
      return const Center(child: Text("Not logged in"));
    }

    return Scaffold(
      backgroundColor: Colors.transparent, // Let parent or theme handle it
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!_isSearching)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Hello,", style: TextStyle(fontSize: 14, color: isDark ? Colors.grey : AppColors.textSecondary)),
                        Text(
                          currentUserModel?.name ?? "User",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary),
                        ),
                      ],
                    )
                  else
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: "Search name...",
                          hintStyle: const TextStyle(color: Colors.grey),
                          border: InputBorder.none,
                          prefixIcon: const Icon(Icons.search, color: AppColors.primaryPurple),
                          suffixIcon: IconButton(
                            icon: Icon(Icons.close, color: isDark ? Colors.white : Colors.black),
                            onPressed: () {
                              setState(() {
                                _isSearching = false;
                                _searchQuery = "";
                                _searchController.clear();
                              });
                            },
                          ),
                        ),
                        onChanged: (val) {
                          setState(() => _searchQuery = val.toLowerCase());
                        },
                      ),
                    ),
                  if (!_isSearching)
                    Row(
                      children: [
                        _buildHeaderIcon(Icons.search, () {
                          setState(() => _isSearching = true);
                        }),
                        const SizedBox(width: 12),
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _requestService.getIncomingRequests(),
                          builder: (context, snapshot) {
                            final hasRequests = snapshot.hasData && snapshot.data!.isNotEmpty;
                            return Stack(
                              children: [
                                Theme(
                                  data: Theme.of(context).copyWith(
                                    cardColor: isDark ? AppColors.darkSurface : Colors.white,
                                    popupMenuTheme: PopupMenuThemeData(color: isDark ? AppColors.darkSurface : Colors.white, elevation: 8),
                                  ),
                                  child: PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == 'logout') {
                                        authProvider.signOut();
                                      } else if (val == 'requests') {
                                        Navigator.push(context, MaterialPageRoute(builder: (context) => const RequestsListScreen()));
                                      } else if (val == 'toggle_theme') {
                                        themeProvider.toggleTheme(!themeProvider.isDarkMode);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'requests', 
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text("Chat Requests", style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary)),
                                            if (hasRequests)
                                              Container(
                                                width: 8, height: 8,
                                                decoration: const BoxDecoration(color: AppColors.primaryPurple, shape: BoxShape.circle),
                                              ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'toggle_theme', 
                                        child: Text(isDark ? "Light Mode" : "Dark Mode", style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary))
                                      ),
                                      PopupMenuItem(value: 'settings', child: Text("Settings", style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary))),
                                      PopupMenuItem(value: 'logout', child: Text("Logout", style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary))),
                                    ],
                                    child: _buildHeaderIcon(Icons.more_vert, null),
                                  ),
                                ),
                                if (hasRequests)
                                  Positioned(
                                    right: 4, top: 4,
                                    child: Container(
                                      width: 10, height: 10,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPurple,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: isDark ? Colors.black : Colors.white, width: 2),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),

            if (!_isSearching)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  children: [
                    _buildTab("All Chats", _activeTab == 0, 0),
                    const SizedBox(width: 8),
                    _buildTab("Groups", _activeTab == 1, 1),
                    const SizedBox(width: 8),
                    _buildTab("Contacts", _activeTab == 2, 2),
                  ],
                ),
              ),

            Expanded(
              child: _isSearching 
                  ? _buildSearchResults() 
                  : (_activeTab == 1 ? _buildGroupList(currentUserId) : _buildChatList(currentUserId)),
            ),

            if (!_isSearching)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock, size: 12, color: isDark ? Colors.grey : AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      "Your personal messages are end-to-end encrypted",
                      style: TextStyle(fontSize: 10, color: isDark ? Colors.grey : AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_activeTab == 1) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateGroupScreen()));
          } else {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const UsersListScreen()));
          }
        },
        backgroundColor: AppColors.primaryPurple,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Icon(_activeTab == 1 ? Icons.group_add : Icons.message, color: Colors.white),
      ),
    );
  }

  Widget _buildSearchResults() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_searchQuery.isEmpty) return Center(child: Text("Start typing to search...", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final users = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          final email = (data['email'] ?? '').toString().toLowerCase();
          return (name.contains(_searchQuery) || email.contains(_searchQuery)) && doc.id != FirebaseAuth.instance.currentUser?.uid;
        }).toList();

        if (users.isEmpty) return const Center(child: Text("No users found"));

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userData = users[index].data() as Map<String, dynamic>;
            return ListTile(
              leading: CircleAvatar(backgroundImage: NetworkImage(userData['profilePic'] ?? 'https://i.pravatar.cc/150')),
              title: Text(userData['name'] ?? 'User', style: TextStyle(color: isDark ? Colors.white : AppColors.textPrimary)),
              onTap: () async {
                String otherUserId = users[index].id;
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
                  Navigator.push(context, MaterialPageRoute(builder: (context) => ChatScreen(
                    userName: userData['name'] ?? 'User', 
                    chatId: chatId,
                    userImage: userData['profilePic'],
                  )));
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildChatList(String currentUserId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .where('participants', arrayContains: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text("No chats yet", style: TextStyle(color: isDark ? Colors.grey : AppColors.textSecondary)));

        final docs = snapshot.data!.docs;
        docs.sort((a, b) => (b['lastMessageTime'] ?? 0).compareTo(a['lastMessageTime'] ?? 0));

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final chatDoc = docs[index];
            final chat = chatDoc.data() as Map<String, dynamic>;
            final participants = List<String>.from(chat['participants'] ?? []);
            final otherUserId = participants.firstWhere((id) => id != currentUserId, orElse: () => 'Unknown');

            return FutureBuilder<DocumentSnapshot>(
              future: _userCache.containsKey(otherUserId) 
                  ? null 
                  : FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
              builder: (context, userSnapshot) {
                if (userSnapshot.hasData && userSnapshot.data!.exists) {
                  _userCache[otherUserId] = userSnapshot.data!.data() as Map<String, dynamic>;
                }

                final userData = _userCache[otherUserId];
                final String userName = userData?['name'] ?? "User";
                final String userImage = userData?['profilePic'] ?? "https://i.pravatar.cc/150?u=$otherUserId";

                String formattedTime = '';
                if (chat['lastMessageTime'] != null) {
                  DateTime dt = DateTime.fromMillisecondsSinceEpoch(chat['lastMessageTime']);
                  formattedTime = DateFormat('hh:mm a').format(dt);
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('chats')
                      .doc(chatDoc.id)
                      .collection('messages')
                      .where('senderId', isEqualTo: otherUserId)
                      .where('isRead', isEqualTo: false)
                      .snapshots(),
                  builder: (context, unreadSnapshot) {
                    final unreadCount = unreadSnapshot.data?.docs.length ?? 0;

                    return GestureDetector(
                      onLongPress: () => _showChatOptions(chatDoc.id, userName, false),
                      child: ChatTile(
                        userName: userName,
                        lastMessage: chat['lastMessage'] ?? '',
                        time: formattedTime,
                        userImage: userImage,
                        unreadCount: unreadCount,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => ChatScreen(
                            userName: userName, 
                            chatId: chatDoc.id,
                            userImage: userImage,
                          )));
                        },
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildGroupList(String currentUserId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .where('members', arrayContains: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No groups yet", style: TextStyle(color: Colors.grey)));

        final docs = snapshot.data!.docs;
        docs.sort((a, b) => (b['lastMessageTime'] ?? 0).compareTo(a['lastMessageTime'] ?? 0));

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final groupDoc = docs[index];
            final group = groupDoc.data() as Map<String, dynamic>;
            final groupModel = GroupModel.fromMap(group);

            String formattedTime = '';
            if (group['lastMessageTime'] != null) {
              DateTime dt = DateTime.fromMillisecondsSinceEpoch(group['lastMessageTime']);
              formattedTime = DateFormat('hh:mm a').format(dt);
            }

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .doc(groupDoc.id)
                  .collection('messages')
                  .where('senderId', isNotEqualTo: currentUserId)
                  .where('isRead', isEqualTo: false)
                  .snapshots(),
              builder: (context, unreadSnapshot) {
                final unreadCount = unreadSnapshot.data?.docs.length ?? 0;

                return ChatTile(
                  userName: group['name'] ?? 'Group',
                  lastMessage: group['lastMessage'] ?? '',
                  time: formattedTime,
                  userImage: group['groupPic'] ?? 'https://i.pravatar.cc/150?u=group',
                  unreadCount: unreadCount,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => GroupChatScreen(group: groupModel)));
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildHeaderIcon(IconData icon, VoidCallback? onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade300)),
        child: Icon(icon, size: 20, color: isDark ? Colors.white : AppColors.textPrimary),
      ),
    );
  }

  Widget _buildTab(String label, bool isActive, int index) {
    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(color: isActive ? AppColors.primaryPurple : Colors.transparent, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: isActive ? Colors.white : AppColors.textSecondary, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
      ),
    );
  }
}
