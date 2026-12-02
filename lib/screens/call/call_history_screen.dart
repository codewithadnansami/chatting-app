import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  final TextEditingController _numberController = TextEditingController();

  Future<void> _makeSimCall(String number) async {
    if (number.isEmpty) return;
    
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: number,
    );
    
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
      
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId != null) {
        await FirebaseFirestore.instance.collection('calls').add({
          'callerId': currentUserId,
          'receiverId': 'external_$number',
          'receiverName': number,
          'type': 'sim',
          'status': 'completed',
          'timestamp': DateTime.now().millisecondsSinceEpoch,
          'participants': [currentUserId],
        });
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not launch dialer")),
        );
      }
    }
  }

  void _showDialPad() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 20, left: 20, right: 20,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            TextField(
              controller: _numberController,
              keyboardType: TextInputType.phone,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2, color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: "Enter Number",
                hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.grey, fontSize: 20),
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FloatingActionButton(
                  onPressed: () {
                    final number = _numberController.text.trim();
                    Navigator.pop(context);
                    _makeSimCall(number);
                    _numberController.clear();
                  },
                  backgroundColor: Colors.green,
                  elevation: 0,
                  child: const Icon(Icons.call, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (currentUserId == null) return const Center(child: Text("Not logged in"));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Recent", style: TextStyle(fontSize: 14, color: isDark ? Colors.grey : AppColors.textSecondary)),
                      Text("Calls", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
                    ],
                  ),
                  GestureDetector(
                    onTap: _showDialPad,
                    child: _buildHeaderIcon(Icons.add_call),
                  ),
                ],
              ),
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('calls')
                    .where('participants', arrayContains: currentUserId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) return Center(child: Text("No call history yet", style: TextStyle(color: isDark ? Colors.white24 : Colors.grey)));

                  final sortedDocs = docs.toList()..sort((a, b) => (b['timestamp'] ?? 0).compareTo(a['timestamp'] ?? 0));

                  return ListView.separated(
                    padding: const EdgeInsets.only(top: 10),
                    itemCount: sortedDocs.length,
                    separatorBuilder: (context, index) => Divider(indent: 80, height: 1, color: isDark ? Colors.grey.shade900 : const Color(0xFFF5F5F5)),
                    itemBuilder: (context, index) {
                      final call = sortedDocs[index].data() as Map<String, dynamic>;
                      final isSim = call['type'] == 'sim';
                      final timestamp = DateTime.fromMillisecondsSinceEpoch(call['timestamp'] ?? 0);
                      final timeString = DateFormat('MMM d, hh:mm a').format(timestamp);

                      if (isSim) {
                        return _buildSimCallTile(call['receiverName'] ?? 'Unknown', timeString);
                      }

                      final participants = List<String>.from(call['participants'] ?? []);
                      final otherUserId = participants.firstWhere((id) => id != currentUserId, orElse: () => 'Unknown');

                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
                        builder: (context, userSnapshot) {
                          String name = "User";
                          String image = "https://i.pravatar.cc/150?u=$otherUserId";
                          if (userSnapshot.hasData && userSnapshot.data!.exists) {
                            final data = userSnapshot.data!.data() as Map<String, dynamic>;
                            name = data['name'] ?? "User";
                            image = data['profilePic'] ?? image;
                          }

                          return _buildCallTile(name, image, call['type'] == 'video', timeString, call['callerId'] == currentUserId);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimCallTile(String number, String time) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.sim_card_rounded, color: Colors.green, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(number, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
              const SizedBox(height: 4),
              Text(time, style: TextStyle(fontSize: 13, color: isDark ? Colors.white54 : AppColors.textSecondary)),
            ]),
          ),
          IconButton(icon: const Icon(Icons.call_rounded, color: Colors.green, size: 22), onPressed: () => _makeSimCall(number)),
        ],
      ),
    );
  }

  Widget _buildCallTile(String name, String image, bool isVideo, String time, bool isOutgoing) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(radius: 26, backgroundImage: NetworkImage(image)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppColors.textPrimary)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(isOutgoing ? Icons.call_made : Icons.call_received, size: 14, color: isOutgoing ? Colors.green : Colors.blue),
                const SizedBox(width: 6),
                Text(time, style: TextStyle(fontSize: 13, color: isDark ? Colors.white54 : AppColors.textSecondary)),
              ]),
            ]),
          ),
          Icon(isVideo ? Icons.videocam_rounded : Icons.call_rounded, color: AppColors.primaryPurple, size: 22),
        ],
      ),
    );
  }

  Widget _buildHeaderIcon(IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade300)),
      child: Icon(icon, size: 20, color: isDark ? Colors.white : AppColors.textPrimary),
    );
  }
}
