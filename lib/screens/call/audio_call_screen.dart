import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import '../../services/webrtc_service.dart';

class AudioCallScreen extends StatefulWidget {
  final String remoteUserName;
  final String remoteUserId;
  final String? roomId;

  const AudioCallScreen({
    super.key,
    required this.remoteUserName,
    required this.remoteUserId,
    this.roomId,
  });

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  final WebRTCService _webRTCService = WebRTCService();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  String? _currentRoomId;
  bool _micEnabled = true;

  @override
  void initState() {
    super.initState();
    _currentRoomId = widget.roomId;
    initRenderers();
  }

  Future<void> initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();

    await _webRTCService.openUserMedia(_localRenderer, _remoteRenderer);
    _webRTCService.toggleCamera(false);

    if (_currentRoomId == null) {
      _currentRoomId = DateTime.now().millisecondsSinceEpoch.toString();
      await _webRTCService.createRoom(_remoteRenderer, _currentRoomId!);
    } else {
      await _webRTCService.joinRoom(_currentRoomId!, _remoteRenderer);
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _webRTCService.hangUp(_localRenderer);
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  void _toggleMic() {
    setState(() => _micEnabled = !_micEnabled);
    _webRTCService.toggleMicrophone(_micEnabled);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryPurple,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(widget.remoteUserId).snapshots(),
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
                      widget.remoteUserName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "On Audio Call...",
                      style: TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                  ],
                );
              }
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCallButton(
                  icon: _micEnabled ? Icons.mic : Icons.mic_off,
                  color: _micEnabled ? Colors.white24 : Colors.red,
                  onPressed: _toggleMic,
                ),
                _buildCallButton(
                  icon: Icons.call_end,
                  color: Colors.red,
                  onPressed: () {
                    _webRTCService.hangUp(_localRenderer);
                    Navigator.pop(context);
                  },
                ),
                _buildCallButton(
                  icon: Icons.volume_up,
                  color: Colors.white24,
                  onPressed: () {},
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
