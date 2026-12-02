import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import '../call/video_call_screen.dart';
import '../call/audio_call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
  final String callerName;
  final String callerId;
  final String callId;
  final String type; // 'audio' or 'video'

  const IncomingCallScreen({
    super.key,
    required this.callerName,
    required this.callerId,
    required this.callId,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryPurple,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(callerId).snapshots(),
              builder: (context, snapshot) {
                String? profilePic;
                if (snapshot.hasData && snapshot.data!.exists) {
                  profilePic = (snapshot.data!.data() as Map<String, dynamic>?)?['profilePic'];
                }

                return Column(
                  children: [
                    CircleAvatar(
                      radius: 70,
                      backgroundColor: Colors.white24,
                      backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                      child: profilePic == null ? const Icon(Icons.person, size: 70, color: Colors.white) : null,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      callerName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Incoming ${type.toUpperCase()} Call...",
                      style: const TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                  ],
                );
              }
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCallButton(
                  icon: Icons.call_end,
                  color: Colors.red,
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('calls')
                        .doc(callId)
                        .update({'status': 'ended'});
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                _buildCallButton(
                  icon: type == 'video' ? Icons.videocam : Icons.call,
                  color: Colors.green,
                  onPressed: () async {
                    await FirebaseFirestore.instance
                        .collection('calls')
                        .doc(callId)
                        .update({'status': 'active'});
                    
                    if (context.mounted) {
                      Widget callScreen;
                      if (type == 'video') {
                        callScreen = VideoCallScreen(
                          remoteUserName: callerName,
                          remoteUserId: callerId,
                          roomId: callId,
                        );
                      } else {
                        callScreen = AudioCallScreen(
                          remoteUserName: callerName,
                          remoteUserId: callerId,
                          roomId: callId,
                        );
                      }

                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => callScreen),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return CircleAvatar(
      radius: 35,
      backgroundColor: color,
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 30),
        onPressed: onPressed,
      ),
    );
  }
}
