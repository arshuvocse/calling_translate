import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

/// Multi-peer WebRTC mesh coordinator for TV-style Live Broadcasts (Host + up to 3 guests = 4 live speakers).
/// Manages peer connections, remote renderers, SignalR live room signaling, and safe disposal.
class LiveTvConferenceService extends ChangeNotifier {
  final String streamId;
  final String myUserId;
  final String myDisplayName;
  final signalr.HubConnection hub;
  final MediaStream? Function() getLocalStream;

  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> _renderers = {};
  final Map<String, Map<String, dynamic>> _speakersMeta = {};
  final Map<String, List<RTCIceCandidate>> _pendingIce = {};

  bool _joined = false;
  bool _disposed = false;
  bool _listenersAttached = false;

  LiveTvConferenceService({
    required this.streamId,
    required this.myUserId,
    required this.myDisplayName,
    required this.hub,
    required this.getLocalStream,
  });

  List<Map<String, dynamic>> get activeSpeakers => _speakersMeta.values.toList();
  RTCVideoRenderer? rendererFor(String userId) => _renderers[userId];
  bool get isJoined => _joined;

  void attachSignalingHandlers() {
    if (_listenersAttached) return;
    _listenersAttached = true;

    hub.on('LiveRoomPeerJoined', (args) async {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final peerId = (raw['userId'] ?? raw['UserId'])?.toString() ?? '';
      if (peerId.isEmpty || peerId == myUserId) return;
      _speakersMeta[peerId] = Map<String, dynamic>.from(raw);
      await _ensurePeer(peerId, initiator: myUserId.compareTo(peerId) < 0);
      notifyListeners();
    });

    hub.on('LiveRoomPeerLeft', (args) async {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final peerId = (raw['userId'] ?? raw['UserId'])?.toString() ?? '';
      if (peerId.isNotEmpty) {
        await _closePeer(peerId);
        notifyListeners();
      }
    });

    hub.on('ReceiveLiveOffer', (args) async {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final fromUserId = (raw['fromUserId'] ?? raw['FromUserId'])?.toString() ?? '';
      final sdp = (raw['sdp'] ?? raw['Sdp'])?.toString() ?? '';
      final type = (raw['type'] ?? raw['Type'])?.toString() ?? 'offer';
      if (fromUserId.isEmpty || sdp.isEmpty || fromUserId == myUserId) return;

      final pc = await _ensurePeer(fromUserId, initiator: false);
      if (pc == null) return;
      await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
      await _drainPendingIce(fromUserId, pc);
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      try {
        await hub.invoke('SendLiveAnswer', args: <Object>[
          streamId,
          fromUserId,
          answer.sdp ?? '',
          answer.type ?? 'answer',
        ]);
      } catch (_) {}
    });

    hub.on('ReceiveLiveAnswer', (args) async {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final fromUserId = (raw['fromUserId'] ?? raw['FromUserId'])?.toString() ?? '';
      final sdp = (raw['sdp'] ?? raw['Sdp'])?.toString() ?? '';
      final type = (raw['type'] ?? raw['Type'])?.toString() ?? 'answer';
      final pc = _peers[fromUserId];
      if (pc == null || sdp.isEmpty) return;
      await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
      await _drainPendingIce(fromUserId, pc);
    });

    hub.on('ReceiveLiveIceCandidate', (args) async {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final fromUserId = (raw['fromUserId'] ?? raw['FromUserId'])?.toString() ?? '';
      final candidateStr = (raw['candidate'] ?? raw['Candidate'])?.toString() ?? '';
      final sdpMid = (raw['sdpMid'] ?? raw['SdpMid'])?.toString();
      final sdpMLineIndex = int.tryParse((raw['sdpMLineIndex'] ?? raw['SdpMLineIndex'])?.toString() ?? '0') ?? 0;
      if (fromUserId.isEmpty || candidateStr.isEmpty) return;
      final candidate = RTCIceCandidate(candidateStr, sdpMid, sdpMLineIndex);
      final pc = _peers[fromUserId];
      if (pc == null) {
        _pendingIce.putIfAbsent(fromUserId, () => []).add(candidate);
        return;
      }
      final remoteDesc = await pc.getRemoteDescription();
      if (remoteDesc == null) {
        _pendingIce.putIfAbsent(fromUserId, () => []).add(candidate);
      } else {
        await pc.addCandidate(candidate);
      }
    });

    hub.on('LiveGuestMediaUpdated', (args) {
      if (_disposed || args == null || args.isEmpty) return;
      final raw = args.first;
      if (raw is! Map) return;
      final gid = (raw['guestUserId'] ?? raw['GuestUserId'])?.toString() ?? '';
      if (gid.isEmpty) return;
      final existing = _speakersMeta[gid] ?? <String, dynamic>{'guestUserId': gid};
      existing['isMuted'] = raw['isMuted'] ?? raw['IsMuted'];
      existing['isCameraOff'] = raw['isCameraOff'] ?? raw['IsCameraOff'];
      _speakersMeta[gid] = existing;
      notifyListeners();
    });
  }

  Future<void> joinRoom() async {
    if (_disposed) return;
    attachSignalingHandlers();
    _joined = true;
    try {
      await hub.invoke('JoinLiveBroadcastRoom', args: <Object>[streamId, myDisplayName]);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> leaveRoom() async {
    _joined = false;
    try {
      await hub.invoke('LeaveLiveBroadcastRoom', args: <Object>[streamId]);
    } catch (_) {}
    for (final pid in _peers.keys.toList()) {
      await _closePeer(pid);
    }
    notifyListeners();
  }

  Future<void> updateMediaState({required bool isMuted, required bool isCameraOff}) async {
    try {
      await hub.invoke('UpdateLiveGuestMedia', args: <Object>[streamId, isMuted, isCameraOff]);
    } catch (_) {}
  }

  Future<RTCPeerConnection?> _ensurePeer(String peerId, {required bool initiator}) async {
    if (_disposed) return null;
    if (_peers.containsKey(peerId)) return _peers[peerId];

    final pc = await createPeerConnection({
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
      ],
    });
    _peers[peerId] = pc;

    final renderer = RTCVideoRenderer();
    await renderer.initialize();
    _renderers[peerId] = renderer;

    final localStream = getLocalStream();
    if (localStream != null) {
      for (final track in localStream.getTracks()) {
        await pc.addTrack(track, localStream);
      }
    }

    pc.onTrack = (event) {
      if (_disposed) return;
      if (event.streams.isNotEmpty) {
        renderer.srcObject = event.streams.first;
        notifyListeners();
      }
    };

    pc.onIceCandidate = (cand) {
      if (_disposed || cand.candidate == null) return;
      try {
        hub.invoke('SendLiveIceCandidate', args: <Object>[
          streamId,
          peerId,
          cand.candidate!,
          cand.sdpMid ?? '',
          cand.sdpMLineIndex ?? 0,
        ]);
      } catch (_) {}
    };

    if (initiator) {
      final offer = await pc.createOffer();
      await pc.setLocalDescription(offer);
      try {
        await hub.invoke('SendLiveOffer', args: <Object>[
          streamId,
          peerId,
          offer.sdp ?? '',
          offer.type ?? 'offer',
        ]);
      } catch (_) {}
    }

    return pc;
  }

  Future<void> _drainPendingIce(String peerId, RTCPeerConnection pc) async {
    final pending = _pendingIce.remove(peerId);
    if (pending == null) return;
    for (final c in pending) {
      try {
        await pc.addCandidate(c);
      } catch (_) {}
    }
  }

  Future<void> _closePeer(String peerId) async {
    _speakersMeta.remove(peerId);
    final pc = _peers.remove(peerId);
    try {
      await pc?.close();
    } catch (_) {}
    final r = _renderers.remove(peerId);
    try {
      r?.srcObject = null;
      await r?.dispose();
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    for (final pid in _peers.keys.toList()) {
      final pc = _peers.remove(pid);
      pc?.close();
      final r = _renderers.remove(pid);
      r?.dispose();
    }
    super.dispose();
  }
}

/// Renders up to 4 simultaneous TV broadcast tiles (Host + up to 3 Guests) in a crisp split grid.
Widget buildTvBroadcastSplitGrid({
  required String hostName,
  required String? hostAvatar,
  required RTCVideoRenderer? localRenderer,
  required bool showLocalVideo,
  required bool mirrorLocal,
  required List<Map<String, dynamic>> guests,
  required RTCVideoRenderer? Function(String userId) remoteRendererLookup,
  String? myUserId,
  VoidCallback? Function(String guestUserId)? onTapRemoveGuest,
}) {
  final limitedGuests = guests.take(3).toList();
  final totalSlots = 1 + limitedGuests.length;
  final crossAxisCount = totalSlots <= 1 ? 1 : 2;

  Widget buildTile({
    required String name,
    String? avatar,
    RTCVideoRenderer? renderer,
    bool hasVideo = false,
    bool mirror = false,
    bool isHost = false,
    bool isMuted = false,
    VoidCallback? onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHost ? const Color(0xFFEF4444) : const Color(0xFF38BDF8),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasVideo && renderer != null && renderer.srcObject != null)
              RTCVideoView(
                renderer,
                mirror: mirror,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              )
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFF334155),
                    backgroundImage: (avatar != null && avatar.isNotEmpty && !avatar.contains('pravatar.cc'))
                        ? NetworkImage(avatar)
                        : null,
                    child: (avatar == null || avatar.isEmpty || avatar.contains('pravatar.cc'))
                        ? Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'G',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                ),
              ),
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isHost ? const Color(0xFFEF4444) : const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isHost ? 'HOST' : 'LIVE GUEST',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (onRemove != null)
              Positioned(
                top: 4,
                right: 4,
                child: InkWell(
                  onTap: onRemove,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.close, color: Colors.white, size: 14),
                  ),
                ),
              ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      isMuted ? Icons.mic_off : Icons.mic,
                      color: isMuted ? Colors.redAccent : const Color(0xFF22C55E),
                      size: 13,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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

  final tiles = <Widget>[
    buildTile(
      name: hostName,
      avatar: hostAvatar,
      renderer: localRenderer,
      hasVideo: showLocalVideo,
      mirror: mirrorLocal,
      isHost: true,
    ),
    for (final g in limitedGuests)
      buildTile(
        name: g['guestName']?.toString() ?? 'Guest',
        avatar: g['guestAvatar']?.toString(),
        renderer: (myUserId != null && g['guestUserId']?.toString() == myUserId)
            ? localRenderer
            : remoteRendererLookup(g['guestUserId']?.toString() ?? ''),
        hasVideo: ((myUserId != null && g['guestUserId']?.toString() == myUserId) && showLocalVideo) ||
            (remoteRendererLookup(g['guestUserId']?.toString() ?? '')?.srcObject != null),
        mirror: myUserId != null && g['guestUserId']?.toString() == myUserId,
        isMuted: g['isMuted'] == true,
        onRemove: onTapRemoveGuest != null ? onTapRemoveGuest(g['guestUserId']?.toString() ?? '') : null,
      ),
  ];

  return GridView.count(
    crossAxisCount: crossAxisCount,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    children: tiles,
  );
}
