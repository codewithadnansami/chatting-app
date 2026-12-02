import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../widgets/message_bubble.dart';
import '../call/video_call_screen.dart';
import '../call/audio_call_screen.dart';
import '../../services/call_service.dart';
import '../../models/call_model.dart';
import '../../services/cloudinary_service.dart';
import '../../services/request_service.dart';
import '../../models/request_model.dart';
import 'user_info_screen.dart';

class ChatScreen extends StatefulWidget {
  final String userName;
  final String chatId;
  final String? userImage; 
  
  const ChatScreen({
    super.key, 
    required this.userName, 
    required this.chatId,
    this.userImage,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final RequestService _requestService = RequestService();
  final currentUser = FirebaseAuth.instance.currentUser;
  
  StreamSubscription? _readReceiptSubscription;
  bool _isSendingImage = false;
  bool _isTyping = false;
  bool _isRequesting = false;
  RequestStatus? _currentStatus;
  StreamSubscription? _statusSubscription;

  // Reply related variables
  Map<String, dynamic>? _replyMessage;

  @override
  void initState() {
    super.initState();
    if (widget.chatId.isEmpty) return;
    
    WidgetsBinding.instance.addObserver(this);
    _updateUserStatus(true);
    _setupReadReceipts();
    _setupStatusSubscription();
    
    _messageController.addListener(() {
      if (_messageController.text.isNotEmpty && !_isTyping) {
        _isTyping = true;
        _updateTypingStatus(true);
      } else if (_messageController.text.isEmpty && _isTyping) {
        _isTyping = false;
        _updateTypingStatus(false);
      }
    });
  }

  void _setupStatusSubscription() {
    final chatParts = widget.chatId.split('_');
    final otherUserId = chatParts.firstWhere((id) => id != currentUser?.uid, orElse: () => "");
    _statusSubscription = _requestService.getRequestStatus(otherUserId).listen((status) {
      if (mounted) setState(() => _currentStatus = status);
    });
  }

  void _setupReadReceipts() {
    _readReceiptSubscription = FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .where('senderId', isNotEqualTo: currentUser!.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
      for (var doc in snapshot.docs) {
        doc.reference.update({'isRead': true});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.chatId.isEmpty) return;
    if (state == AppLifecycleState.resumed) {
      _updateUserStatus(true);
    } else {
      _updateUserStatus(false);
      _updateTypingStatus(false);
    }
  }

  void _updateUserStatus(bool online) {
    if (currentUser == null) return;
    FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).update({
      'isOnline': online,
      'lastSeen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  void _updateTypingStatus(bool typing) {
    if (widget.chatId.isEmpty) return;
    FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
      'typingStatus.${currentUser!.uid}': typing,
    });
  }

  void _sendMessage({String? content, String type = 'text', String? imageUrl}) async {
    if (widget.chatId.isEmpty) return;
    final textContent = content ?? _messageController.text.trim();
    if (textContent.isEmpty && imageUrl == null) return;
    
    if (content == null) _messageController.clear();
    _updateTypingStatus(false);

    final now = DateTime.now();
    final message = {
      'senderId': currentUser!.uid,
      'content': textContent,
      'type': type,
      'imageUrl': imageUrl,
      'timestamp': now.millisecondsSinceEpoch,
      'isRead': false,
      if (_replyMessage != null) ...{
        'replyToId': _replyMessage!['id'],
        'replyToContent': _replyMessage!['content'],
        'replyToUser': _replyMessage!['userName'],
      }
    };

    // Reset reply
    setState(() => _replyMessage = null);

    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .collection('messages')
          .add(message);

      await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId).update({
        'lastMessage': type == 'image' ? '📷 Image' : textContent,
        'lastMessageTime': now.millisecondsSinceEpoch,
      });
      
      _scrollToBottom();
    } catch (e) {
      debugPrint("Error sending message: $e");
    }
  }

  void _onReply(Map<String, dynamic> messageData, String messageId) {
    setState(() {
      _replyMessage = {
        'id': messageId,
        'content': messageData['type'] == 'image' ? '📷 Image' : messageData['content'],
        'userName': messageData['senderId'] == currentUser?.uid ? 'You' : widget.userName,
      };
    });
  }

  void _cancelReply() {
    setState(() => _replyMessage = null);
  }

  void _showOptionsSheet(String messageId, Map<String, dynamic> msgData, bool isMe) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSheetAction(
              icon: Icons.reply_rounded, 
              label: "Reply", 
              color: AppColors.textPrimary,
              onTap: () {
                Navigator.pop(context);
                _onReply(msgData, messageId);
              }
            ),
            if (isMe)
              _buildSheetAction(
                icon: Icons.delete_sweep_rounded, 
                label: "Unsend Message", 
                color: Colors.redAccent,
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(messageId);
                }
              ),
            _buildSheetAction(
              icon: Icons.copy_rounded, 
              label: "Copy Text", 
              color: AppColors.textPrimary,
              onTap: () {
                Navigator.pop(context);
              }
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheetAction({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: isDark ? Colors.white70 : AppColors.primaryPurple),
      title: Text(label, style: TextStyle(color: isDark ? Colors.white : color, fontWeight: FontWeight.w600)),
    );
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

  void _deleteMessage(String messageId) async {
    if (widget.chatId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .collection('messages')
          .doc(messageId)
          .delete();
    } catch (e) {
      debugPrint("Error deleting message: $e");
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

  Future<void> _initiateCall(CallType type) async {
    if (widget.chatId.isEmpty) return;
    if (_currentStatus != RequestStatus.accepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Wait for user to accept request to call")));
      return;
    }

    final chatParts = widget.chatId.split('_');
    final otherUserId = chatParts.firstWhere((id) => id != currentUser?.uid, orElse: () => "");
    final callId = widget.chatId; 
    
    await FirebaseFirestore.instance.collection('calls').doc(callId).set({
      'id': callId, 'callerId': currentUser!.uid, 'receiverId': otherUserId,
      'callerName': widget.userName, 'type': type.name, 'status': 'dialling',
      'timestamp': DateTime.now().millisecondsSinceEpoch, 'participants': [currentUser!.uid, otherUserId],
    });

    if (mounted) {
      if (type == CallType.video) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => VideoCallScreen(remoteUserName: widget.userName, remoteUserId: otherUserId, roomId: callId)));
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (context) => AudioCallScreen(remoteUserName: widget.userName, remoteUserId: otherUserId, roomId: callId)));
      }
    }
  }

  @override
  void dispose() {
    _readReceiptSubscription?.cancel();
    _statusSubscription?.cancel();
    if (widget.chatId.isNotEmpty) {
      WidgetsBinding.instance.removeObserver(this);
      _updateUserStatus(false);
      _updateTypingStatus(false);
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatParts = widget.chatId.split('_');
    final otherUserId = chatParts.firstWhere((id) => id != currentUser?.uid, orElse: () => "");
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.primaryPurple,
      body: SafeArea(
        child: Column(
          children: [
            // Custom Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
                  const SizedBox(width: 4),
                  CircleAvatar(radius: 20, backgroundImage: NetworkImage(widget.userImage ?? 'https://i.pravatar.cc/150')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.userName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        const Text("Online", style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.videocam_outlined, color: Colors.white), onPressed: () => _initiateCall(CallType.video)),
                  IconButton(icon: const Icon(Icons.call_outlined, color: Colors.white), onPressed: () => _initiateCall(CallType.audio)),
                ],
              ),
            ),
            
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? Colors.black : AppColors.bgColor,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').orderBy('timestamp').snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          final messages = snapshot.data!.docs;
                          WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
                          return ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msgDoc = messages[index];
                              final msgData = msgDoc.data() as Map<String, dynamic>;
                              final isMe = msgData['senderId'] == currentUser?.uid;

                              return MessageBubble(
                                message: msgData['content'] ?? '',
                                isMe: isMe,
                                timestamp: DateTime.fromMillisecondsSinceEpoch(msgData['timestamp'] ?? 0),
                                isRead: msgData['isRead'] ?? false,
                                type: msgData['type'] ?? 'text',
                                imageUrl: msgData['imageUrl'],
                                replyToContent: msgData['replyToContent'],
                                replyToUser: msgData['replyToUser'],
                                onSwipe: () => _onReply(msgData, msgDoc.id),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    
                    // Reply Preview
                    if (_replyMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.2))),
                        ),
                        child: Row(
                          children: [
                            Container(width: 4, height: 40, color: AppColors.primaryPurple),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_replyMessage!['userName'], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryPurple)),
                                  Text(_replyMessage!['content'], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: isDark ? Colors.white70 : Colors.grey)),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.close, size: 20), onPressed: _cancelReply),
                          ],
                        ),
                      ),

                    // Input Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurface : Colors.white,
                                borderRadius: BorderRadius.circular(32),
                                border: isDark ? Border.all(color: Colors.grey.shade800) : null,
                              ),
                              child: Row(
                                children: [
                                  IconButton(icon: const Icon(Icons.add_rounded, color: AppColors.primaryPurple), onPressed: _pickAndSendImage),
                                  Expanded(
                                    child: TextField(
                                      controller: _messageController,
                                      style: TextStyle(color: isDark ? Colors.white : Colors.black),
                                      decoration: const InputDecoration(hintText: "Message...", border: InputBorder.none),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _sendMessage(),
                            child: const CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primaryPurple,
                              child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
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
