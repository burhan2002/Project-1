import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/live_session_service.dart';

class LiveSessionPage extends StatefulWidget {
  final String channelName;
  final String role;
  final String sessionId;

  const LiveSessionPage({
    super.key,
    required this.channelName,
    required this.role,
    required this.sessionId,
  });

  @override
  State<LiveSessionPage> createState() => _LiveSessionPageState();
}

class _LiveSessionPageState extends State<LiveSessionPage> {
  static const String appId = 'c0e281a472c34f0f9415c4a482012a5b';

  int? _remoteUid;
  bool _localUserJoined = false;
  bool _isMuted = false;
  bool _isVideoOff = false;
  bool _isScreenSharing = false;
  late RtcEngine _engine;
  final _liveService = LiveSessionService();

  @override
  void initState() {
    super.initState();
    initAgora();
  }

  Future<void> initAgora() async {
    try {
      Map<Permission, PermissionStatus> statuses = await [
        Permission.microphone,
        Permission.camera,
      ].request();

      if (statuses[Permission.microphone] != PermissionStatus.granted ||
          statuses[Permission.camera] != PermissionStatus.granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Camera and Microphone permissions are required.'),
            ),
          );
        }
        return;
      }

      _engine = createAgoraRtcEngine();
      await _engine.initialize(
        RtcEngineContext(
          appId: appId,
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        ),
      );

      _engine.registerEventHandler(
        RtcEngineEventHandler(
          onError: (ErrorCodeType err, String msg) {
            debugPrint('[Agora Error] err: $err, msg: $msg');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Agora Error: $msg'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          },
          onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
            debugPrint("local user ${connection.localUid} joined");
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Joined successfully! Camera should start.'),
                  backgroundColor: Colors.green,
                ),
              );
              setState(() {
                _localUserJoined = true;
              });
            }
          },
          onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
            debugPrint("remote user $remoteUid joined");
            setState(() {
              _remoteUid = remoteUid;
            });
          },
          onUserOffline:
              (
                RtcConnection connection,
                int remoteUid,
                UserOfflineReasonType reason,
              ) {
                debugPrint("remote user $remoteUid left channel");
                setState(() {
                  _remoteUid = null;
                });
              },
        ),
      );

      await _engine.enableVideo();
      await _engine.enableAudio();
      await _engine.startPreview();

      await _engine.setClientRole(
        role: widget.role == 'teacher'
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
      );

      await _engine.joinChannel(
        token: '',
        channelId: widget.channelName,
        uid: 0,
        options: const ChannelMediaOptions(
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
        ),
      );
    } catch (e) {
      debugPrint("Agora Init Error: $e");
    }
  }

  @override
  void dispose() {
    super.dispose();
    _dispose();
  }

  Future<void> _dispose() async {
    await _engine.leaveChannel();
    await _engine.release();
  }

  Future<void> _endSession() async {
    if (widget.role == 'teacher') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('End Session?'),
          content: const Text(
            'Are you sure you want to end this live class for everyone?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('End Class'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        await _liveService.endSession(widget.sessionId);
        if (mounted) Navigator.pop(context);
      }
    } else {
      Navigator.pop(context);
    }
  }

  void _onToggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    _engine.muteLocalAudioStream(_isMuted);
  }

  void _onToggleVideo() {
    setState(() {
      _isVideoOff = !_isVideoOff;
    });
    _engine.muteLocalVideoStream(_isVideoOff);
  }

  void _onSwitchCamera() {
    _engine.switchCamera();
  }

  Future<void> _onToggleScreenShare() async {
    if (widget.role != 'teacher') return;

    try {
      if (_isScreenSharing) {
        await _engine.stopScreenCapture();
        await _engine.updateChannelMediaOptions(
          const ChannelMediaOptions(
            publishCameraTrack: true,
            publishMicrophoneTrack: true,
            publishScreenCaptureVideo: false,
            publishScreenCaptureAudio: false,
          ),
        );
      } else {
        await _engine.startScreenCapture(
          const ScreenCaptureParameters2(
            captureAudio: false,
            captureVideo: true,
          ),
        );
        await _engine.updateChannelMediaOptions(
          const ChannelMediaOptions(
            publishCameraTrack: false,
            publishMicrophoneTrack: true,
            publishScreenCaptureVideo: true,
            publishScreenCaptureAudio: false,
            clientRoleType: ClientRoleType.clientRoleBroadcaster,
          ),
        );
      }

      setState(() {
        _isScreenSharing = !_isScreenSharing;

        if (_isScreenSharing)
          _isVideoOff = true;
        else
          _isVideoOff = false;
      });
    } catch (e) {
      debugPrint("Screen Share Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(child: _remoteVideo()),
          Align(
            alignment: Alignment.topLeft,
            child: Container(
              width: 120,
              height: 160,
              margin: const EdgeInsets.only(top: 50, left: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white24),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: _localVideo(),
              ),
            ),
          ),
          _buildToolbar(),
          Positioned(
            top: 50,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.circle, color: Colors.white, size: 10),
                  const SizedBox(width: 6),
                  Text(
                    widget.role == 'teacher' ? 'LIVE (HOST)' : 'LIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _remoteVideo() {
    if (_remoteUid != null) {
      return AgoraVideoView(
        controller: VideoViewController.remote(
          rtcEngine: _engine,
          canvas: VideoCanvas(uid: _remoteUid),
          connection: RtcConnection(channelId: widget.channelName),
        ),
      );
    } else {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.person, color: Colors.white24, size: 100),
          const SizedBox(height: 20),
          Text(
            widget.role == 'teacher'
                ? "Waiting for students to join..."
                : "Waiting for teacher...",
            style: const TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ],
      );
    }
  }

  Widget _localVideo() {
    if (_localUserJoined && !_isVideoOff) {
      return AgoraVideoView(
        controller: VideoViewController(
          rtcEngine: _engine,
          canvas: const VideoCanvas(uid: 0),
        ),
      );
    } else {
      return Container(
        color: Colors.grey.shade900,
        child: const Center(
          child: Icon(Icons.videocam_off, color: Colors.white24),
        ),
      );
    }
  }

  Widget _buildToolbar() {
    return Container(
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RawMaterialButton(
            onPressed: _onToggleMute,
            shape: const CircleBorder(),
            elevation: 2.0,
            fillColor: _isMuted ? Colors.blueAccent : Colors.white24,
            padding: const EdgeInsets.all(12.0),
            child: Icon(
              _isMuted ? Icons.mic_off : Icons.mic,
              color: _isMuted ? Colors.white : Colors.white70,
              size: 20.0,
            ),
          ),
          const SizedBox(width: 12),
          RawMaterialButton(
            onPressed: _endSession,
            shape: const CircleBorder(),
            elevation: 2.0,
            fillColor: Colors.redAccent,
            padding: const EdgeInsets.all(15.0),
            child: const Icon(Icons.call_end, color: Colors.white, size: 35.0),
          ),
          const SizedBox(width: 12),
          RawMaterialButton(
            onPressed: _onToggleVideo,
            shape: const CircleBorder(),
            elevation: 2.0,
            fillColor: _isVideoOff ? Colors.blueAccent : Colors.white24,
            padding: const EdgeInsets.all(12.0),
            child: Icon(
              _isVideoOff ? Icons.videocam_off : Icons.videocam,
              color: _isVideoOff ? Colors.white : Colors.white70,
              size: 20.0,
            ),
          ),
          if (widget.role == 'teacher') ...[
            const SizedBox(width: 12),
            RawMaterialButton(
              onPressed: _onToggleScreenShare,
              shape: const CircleBorder(),
              elevation: 2.0,
              fillColor: _isScreenSharing ? Colors.greenAccent : Colors.white24,
              padding: const EdgeInsets.all(12.0),
              child: Icon(
                _isScreenSharing ? Icons.stop_screen_share : Icons.screen_share,
                color: _isScreenSharing ? Colors.black : Colors.white70,
                size: 20.0,
              ),
            ),
          ],
          const SizedBox(width: 12),
          RawMaterialButton(
            onPressed: _onSwitchCamera,
            shape: const CircleBorder(),
            elevation: 2.0,
            fillColor: Colors.white24,
            padding: const EdgeInsets.all(12.0),
            child: const Icon(
              Icons.switch_camera,
              color: Colors.white70,
              size: 20.0,
            ),
          ),
        ],
      ),
    );
  }
}
