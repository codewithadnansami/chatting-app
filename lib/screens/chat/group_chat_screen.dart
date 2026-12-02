import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/message_input_bar.dart';
import '../../services/cloudinary_service.dart';
import '../../services/group_service.dart';
import '../../models/group_model.dart';
import 'group_settings_screen.dart';

class GroupChatScreen extends StatefulWidget {
  final GroupModel group;
  
  const GroupChatScreen({
    super.key, 
    required this.group,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GroupService _groupService = GroupService();
  final currentUser = FirebaseAuth.instance.currentUser;
  
  bool _isSendingImage = false;
  bool _isTyping = false;

  void _sendMessage({String? content, String type = 'text', String? imageUrl}) async {
    final textContent = content ?? _messageController.text.trim();
    if (textContent.isEmpty && imageUrl == null) return;
    
    if (content == null) _messageController.clear();

    final now = DateTime.now();
    final message = {
      'senderId': currentUser!.uid,
      'senderName': currentUser!.displayName ?? 'User',
      'content': textContent,
      'type': type,
      'imageUrl': imageUrl,
      'timestamp': now.millisecondsSinceEpoch,
      'isRead': false, 
    };

    try {
      await _groupService.sendGroupMessage(widget.group.id, message);
      _scrollToBottom();
    } catch (e) {
      debugPrint("Error sending group message: $e");
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

    if (pickedFile != null) {
      setState(() => _isSendingImage = true);
      try {
        final imageUrl = await CloudinaryService.uploadImage(File(pickedFile.path));
        if (imageUrl != null) {
          _sendMessage(type: 'image', imageUrl: imageUrl, content: '');
        }
      } catch (e) {
        debugPrint("Image upload failed: $e");
      } finally {
        setState(() => _isSendingImage = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryPurple,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => GroupSettingsScreen(group: widget.group),
                        ));
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: NetworkImage(widget.group.groupPic),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.group.name,
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  "${widget.group.members.length} members",
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.info_outline, color: Colors.white),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(
                        builder: (context) => GroupSettingsScreen(group: widget.group),
                      ));
                    },
                  ),
                ],
              ),
            ),
            
            // Chat Content
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.bgColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(32),
                    topRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('groups')
                            .doc(widget.group.id)
                            .collection('messages')
                            .orderBy('timestamp', descending: false)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final messages = snapshot.data?.docs ?? [];
                          WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
                          return ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msgData = messages[index].data() as Map<String, dynamic>;
                              final isMe = msgData['senderId'] == currentUser?.uid;

                              return MessageBubble(
                                message: msgData['content'] ?? '',
                                isMe: isMe,
                                timestamp: DateTime.fromMillisecondsSinceEpoch(msgData['timestamp'] ?? 0),
                                isRead: true,
                                type: msgData['type'] ?? 'text',
                                imageUrl: msgData['imageUrl'],
                              );
                            },
                          );
                        },
                      ),
                    ),
                    
                    if (_isSendingImage) const LinearProgressIndicator(),
                    
                    // Message Input
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                          ],
                        ),
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                                decoration: const InputDecoration(
                                  hintText: "Type a group message...",
                                  hintStyle: TextStyle(color: Colors.grey),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.attach_file, color: Colors.grey),
                              onPressed: _pickAndSendImage,
                            ),
                            CircleAvatar(
                              backgroundColor: AppColors.primaryPurple,
                              child: IconButton(
                                icon: const Icon(Icons.send, color: Colors.white, size: 20),
                                onPressed: () => _sendMessage(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
