import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/app_colors.dart';
import '../../services/webrtc_service.dart';

class VideoCallScreen extends StatefulWidget {
  final String remoteUserName;
  final String remoteUserId;
  final String? roomId;

  const VideoCallScreen({
    super.key, 
    required this.remoteUserName,
    required this.remoteUserId,
    this.roomId,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  final WebRTCService _webRTCService = WebRTCService();
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  String? _currentRoomId;
  bool _micEnabled = true;
  bool _cameraEnabled = true;
  bool _remoteVideoReceived = false;

  @override
  void initState() {
    super.initState();
    _currentRoomId = widget.roomId;
    initRenderers();
  }

  Future<void> initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();

    _webRTCService.onAddRemoteStream = ((stream) {
      print("Remote stream received in UI");
      _remoteRenderer.srcObject = stream;
      if (mounted) setState(() => _remoteVideoReceived = true);
    });

    await _webRTCService.openUserMedia(_localRenderer, _remoteRenderer);

    if (_currentRoomId == null) {
      _currentRoomId = DateTime.now().millisecondsSinceEpoch.toString();
      await _webRTCService.createRoom(_remoteRenderer, _currentRoomId!);
    } else {
      await _webRTCService.joinRoom(_currentRoomId!, _remoteRenderer);
    }

    if(mounted) setState(() {});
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

  void _toggleCamera() {
    setState(() => _cameraEnabled = !_cameraEnabled);
    _webRTCService.toggleCamera(_cameraEnabled);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Remote Video or Profile Pic Placeholder
          Positioned.fill(
            child: _remoteVideoReceived 
              ? RTCVideoView(
                  _remoteRenderer, 
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover
                )
              : StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').doc(widget.remoteUserId).snapshots(),
                  builder: (context, snapshot) {
                    String? profilePic;
                    if (snapshot.hasData && snapshot.data!.exists) {
                      profilePic = (snapshot.data!.data() as Map<String, dynamic>?)?['profilePic'];
                    }
                    return Container(
                      color: Colors.grey.shade900,
                      child: Center(
                        child: CircleAvatar(
                          radius: 80,
                          backgroundColor: Colors.white10,
                          backgroundImage: profilePic != null ? NetworkImage(profilePic) : null,
                          child: profilePic == null ? const Icon(Icons.person, size: 80, color: Colors.white54) : null,
                        ),
                      ),
                    );
                  }
                ),
          ),
          
          // Local Video (Small Overlay)
          Positioned(
            right: 20,
            top: 50,
            width: 120,
            height: 180,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: RTCVideoView(
                _localRenderer, 
                mirror: true, 
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover
              ),
            ),
          ),

          // Controls
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  widget.remoteUserName,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildControlButton(
                      icon: _micEnabled ? Icons.mic : Icons.mic_off,
                      onPressed: _toggleMic,
                      color: _micEnabled ? Colors.white24 : Colors.red,
                    ),
                    _buildControlButton(
                      icon: Icons.call_end,
                      onPressed: () {
                        _webRTCService.hangUp(_localRenderer);
                        Navigator.pop(context);
                      },
                      color: Colors.red,
                      iconSize: 32,
                    ),
                    _buildControlButton(
                      icon: _cameraEnabled ? Icons.videocam : Icons.videocam_off,
                      onPressed: _toggleCamera,
                      color: _cameraEnabled ? Colors.white24 : Colors.red,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onPressed,
    required Color color,
    double iconSize = 24,
  }) {
    return CircleAvatar(
      radius: 30,
      backgroundColor: color,
      child: IconButton(icon: Icon(icon, color: Colors.white, size: iconSize), onPressed: onPressed),
    );
  }
}
