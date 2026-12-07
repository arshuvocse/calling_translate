import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_client.dart';
import '../models/mesh_models.dart';
import 'platform_audio_bridge.dart';

class MeshNetworkManager extends ChangeNotifier {
  static final MeshNetworkManager instance = MeshNetworkManager._internal();

  static const String _storageKey = 'skayhigh_mesh_offline_state_v1';

  MeshNetworkManager._internal() {
    _initLocalTransport();
  }

  // Current Node State (populated dynamically from logged-in user)
  String _myUserId = 'MC-LOCAL';
  String _myUserName = 'Local Node';
  String _myAvatarUrl = '';
  String? _authToken;
  double myLatitude = 23.8103;
  double myLongitude = 90.4125;
  int myAltitudeMeters = 12;
  String myAddress = 'Local Mesh Range';

  bool _initialized = false;
  bool _isMeshActive = true;
  bool _isScanning = false;
  int _sosSentCount = 0;
  int _totalMessagesCount = 0;

  String get myUserId => _myUserId;
  String get myUserName => _myUserName;
  String get myAvatarUrl => _myAvatarUrl;
  bool get isMeshActive => _isMeshActive;
  bool get isScanning => _isScanning;
  int get sosSentCount => _sosSentCount;
  int get totalMessagesCount => _totalMessagesCount;
  int get totalConnectionsCount => _devices.length;
  int get totalGroupsCount => _conversations.where((c) => c.isGroup).length;

  List<MeshDevice> _devices = [];
  List<MeshConversation> _conversations = [];
  final Map<String, List<MeshMessage>> _conversationMessages = {};
  final List<MeshSosAlert> _recentSosAlerts = [];

  List<MeshDevice> get devices => List.unmodifiable(_devices);
  List<MeshConversation> get conversations => List.unmodifiable(_conversations);
  List<MeshSosAlert> get recentSosAlerts => List.unmodifiable(_recentSosAlerts);

  List<MeshMessage> getMessagesFor(String conversationId) {
    return List.unmodifiable(_conversationMessages[conversationId] ?? const []);
  }

  void _initLocalTransport() {
    PlatformAudioBridge.initWebMeshChannel(_handleIncomingLocalMeshPacket);
  }

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _loadFromStorage();
    _broadcastPresencePacket();
    unawaited(rescanNearbyDevices());
  }

  void syncUserIdentity({
    required String userId,
    required String displayName,
    String? avatarUrl,
    String? authToken,
  }) {
    if (authToken != null && authToken.trim().isNotEmpty && !authToken.startsWith('demo-')) {
      _authToken = authToken.trim();
    }
    final cleanId = userId.trim();
    final cleanName = displayName.trim();
    if (cleanId.isNotEmpty) {
      final shortHex = cleanId.replaceAll('-', '').toUpperCase();
      _myUserId = 'MC-${shortHex.substring(0, shortHex.length >= 6 ? 6 : shortHex.length)}';
    }
    if (cleanName.isNotEmpty) {
      _myUserName = cleanName;
    }
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      _myAvatarUrl = avatarUrl.trim();
    }
    notifyListeners();
    _broadcastPresencePacket();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;

      _sosSentCount = (map['sosSentCount'] as num?)?.toInt() ?? 0;
      _totalMessagesCount = (map['totalMessagesCount'] as num?)?.toInt() ?? 0;

      final convList = (map['conversations'] as List<dynamic>?) ?? const [];
      _conversations = convList.whereType<Map<String, dynamic>>().map((c) {
        return MeshConversation(
          id: c['id']?.toString() ?? '',
          title: c['title']?.toString() ?? 'Offline Chat',
          lastMessage: c['lastMessage']?.toString() ?? '',
          timeAgo: c['timeAgo']?.toString() ?? '',
          unreadCount: (c['unreadCount'] as num?)?.toInt() ?? 0,
          type: c['type']?.toString() ?? 'direct',
          avatarUrl: c['avatarUrl']?.toString() ?? '',
          distanceMeters: (c['distanceMeters'] as num?)?.toInt(),
          isEncrypted: c['isEncrypted'] != false,
        );
      }).where((c) => c.id.isNotEmpty).toList();

      final msgMap = (map['messages'] as Map<String, dynamic>?) ?? const {};
      _conversationMessages.clear();
      msgMap.forEach((convId, listObj) {
        if (listObj is List) {
          _conversationMessages[convId] = listObj.whereType<Map<String, dynamic>>().map((m) {
            return MeshMessage(
              id: m['id']?.toString() ?? '',
              senderId: m['senderId']?.toString() ?? '',
              senderName: m['senderName']?.toString() ?? '',
              receiverId: m['receiverId']?.toString() ?? convId,
              content: m['content']?.toString() ?? '',
              timestamp: DateTime.tryParse(m['timestamp']?.toString() ?? '') ?? DateTime.now(),
              isOutgoing: m['isOutgoing'] == true,
              isEncrypted: m['isEncrypted'] != false,
              status: m['status']?.toString() ?? 'delivered',
              isSos: m['isSos'] == true,
              isBroadcast: m['isBroadcast'] == true,
            );
          }).toList();
        }
      });

      final sosList = (map['sosAlerts'] as List<dynamic>?) ?? const [];
      _recentSosAlerts
        ..clear()
        ..addAll(sosList.whereType<Map<String, dynamic>>().map((s) {
          return MeshSosAlert(
            id: s['id']?.toString() ?? '',
            senderId: s['senderId']?.toString() ?? '',
            senderName: s['senderName']?.toString() ?? '',
            message: s['message']?.toString() ?? '',
            latitude: (s['latitude'] as num?)?.toDouble() ?? myLatitude,
            longitude: (s['longitude'] as num?)?.toDouble() ?? myLongitude,
            altitudeMeters: (s['altitudeMeters'] as num?)?.toInt() ?? myAltitudeMeters,
            timestamp: DateTime.tryParse(s['timestamp']?.toString() ?? '') ?? DateTime.now(),
            severity: s['severity']?.toString() ?? 'Critical',
          );
        }));

      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final msgMap = <String, dynamic>{};
      _conversationMessages.forEach((convId, msgs) {
        msgMap[convId] = msgs.map((m) => {
              'id': m.id,
              'senderId': m.senderId,
              'senderName': m.senderName,
              'receiverId': m.receiverId,
              'content': m.content,
              'timestamp': m.timestamp.toIso8601String(),
              'isOutgoing': m.isOutgoing,
              'isEncrypted': m.isEncrypted,
              'status': m.status,
              'isSos': m.isSos,
              'isBroadcast': m.isBroadcast,
            }).toList();
      });

      final payload = {
        'sosSentCount': _sosSentCount,
        'totalMessagesCount': _totalMessagesCount,
        'conversations': _conversations.map((c) => {
              'id': c.id,
              'title': c.title,
              'lastMessage': c.lastMessage,
              'timeAgo': c.timeAgo,
              'unreadCount': c.unreadCount,
              'type': c.type,
              'avatarUrl': c.avatarUrl,
              'distanceMeters': c.distanceMeters,
              'isEncrypted': c.isEncrypted,
            }).toList(),
        'messages': msgMap,
        'sosAlerts': _recentSosAlerts.map((s) => {
              'id': s.id,
              'senderId': s.senderId,
              'senderName': s.senderName,
              'message': s.message,
              'latitude': s.latitude,
              'longitude': s.longitude,
              'altitudeMeters': s.altitudeMeters,
              'timestamp': s.timestamp.toIso8601String(),
              'severity': s.severity,
            }).toList(),
      };
      await prefs.setString(_storageKey, jsonEncode(payload));
    } catch (_) {}
  }

  void _broadcastPresencePacket() {
    if (!_isMeshActive) return;
    PlatformAudioBridge.postWebMeshMessage(jsonEncode({
      'kind': 'mesh_ping',
      'nodeId': _myUserId,
      'name': _myUserName,
      'lat': myLatitude,
      'lng': myLongitude,
      'ts': DateTime.now().toIso8601String(),
    }));
  }

  @visibleForTesting
  void debugIngestPacket(String jsonPayload) => _handleIncomingLocalMeshPacket(jsonPayload);

  void _handleIncomingLocalMeshPacket(String jsonPayload) {
    if (!_isMeshActive) return;
    try {
      final data = jsonDecode(jsonPayload) as Map<String, dynamic>;
      final kind = data['kind']?.toString() ?? '';
      final senderId = data['nodeId']?.toString() ?? '';
      if (senderId == _myUserId || senderId.isEmpty) return;

      if (kind == 'mesh_ping') {
        final name = data['name']?.toString() ?? senderId;
        final lat = (data['lat'] as num?)?.toDouble() ?? myLatitude;
        final lng = (data['lng'] as num?)?.toDouble() ?? myLongitude;
        final existingIdx = _devices.indexWhere((d) => d.id == senderId);
        final device = MeshDevice(
          id: senderId,
          name: name,
          distanceMeters: 5,
          signalBars: 4,
          avatarUrl: '',
          latitude: lat,
          longitude: lng,
        );
        if (existingIdx == -1) {
          _devices = [device, ..._devices];
        } else {
          final updated = List<MeshDevice>.from(_devices);
          updated[existingIdx] = device;
          _devices = updated;
        }
        notifyListeners();
        return;
      }

      if (kind == 'mesh_msg') {
        final convId = data['convId']?.toString() ?? senderId;
        final convTitle = data['senderName']?.toString() ?? 'Offline Peer';
        final convType = data['convType']?.toString() ?? 'direct';
        final content = data['content']?.toString() ?? '';
        final msgId = data['msgId']?.toString() ?? 'msg_${DateTime.now().microsecondsSinceEpoch}';
        if (content.isEmpty) return;

        final existingList = _conversationMessages.putIfAbsent(convId, () => []);
        if (existingList.any((m) => m.id == msgId)) return;

        existingList.add(MeshMessage(
          id: msgId,
          senderId: senderId,
          senderName: convTitle,
          receiverId: _myUserId,
          content: content,
          timestamp: DateTime.now(),
          isOutgoing: false,
          isBroadcast: convType == 'broadcast',
          isSos: data['isSos'] == true,
        ));
        _totalMessagesCount++;
        _upsertConversation(
          id: convId,
          title: convType == 'direct' ? convTitle : (data['convTitle']?.toString() ?? convTitle),
          type: convType,
          lastMessage: content,
          incrementUnread: true,
        );
        unawaited(_saveToStorage());
        notifyListeners();
      }
    } catch (_) {}
  }

  void _upsertConversation({
    required String id,
    required String title,
    required String type,
    required String lastMessage,
    int? distanceMeters,
    bool incrementUnread = false,
  }) {
    final idx = _conversations.indexWhere((c) => c.id == id);
    if (idx != -1) {
      final old = _conversations[idx];
      _conversations[idx] = MeshConversation(
        id: old.id,
        title: title.isNotEmpty ? title : old.title,
        lastMessage: lastMessage,
        timeAgo: 'Just now',
        unreadCount: incrementUnread ? old.unreadCount + 1 : 0,
        type: old.type,
        distanceMeters: distanceMeters ?? old.distanceMeters,
        avatarUrl: old.avatarUrl,
        isEncrypted: true,
      );
    } else {
      _conversations.insert(
        0,
        MeshConversation(
          id: id,
          title: title,
          lastMessage: lastMessage,
          timeAgo: 'Just now',
          unreadCount: incrementUnread ? 1 : 0,
          type: type,
          distanceMeters: distanceMeters ?? 5,
          avatarUrl: '',
          isEncrypted: true,
        ),
      );
    }
  }

  MeshConversation createOrOpenConversation({
    String? id,
    required String title,
    String type = 'direct',
    int? distanceMeters,
  }) {
    final cleanTitle = title.trim().isEmpty ? 'Offline Chat' : title.trim();
    final convId = (id != null && id.trim().isNotEmpty)
        ? id.trim()
        : (type == 'broadcast'
            ? 'conv_broadcast'
            : '${type}_${cleanTitle.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}');

    final existingIdx = _conversations.indexWhere((c) => c.id == convId);
    if (existingIdx != -1) {
      return _conversations[existingIdx];
    }
    final created = MeshConversation(
      id: convId,
      title: cleanTitle,
      lastMessage: 'Encrypted offline channel ready',
      timeAgo: 'Now',
      type: type,
      distanceMeters: distanceMeters ?? 8,
      avatarUrl: '',
      isEncrypted: true,
    );
    _conversations.insert(0, created);
    unawaited(_saveToStorage());
    notifyListeners();
    return created;
  }

  Future<void> rescanNearbyDevices() async {
    _isScanning = true;
    notifyListeners();
    _broadcastPresencePacket();

    final api = ApiClient();
    try {
      final meshDevices = await api.fetchNearbyMeshDevices(token: _authToken);
      if (meshDevices.isNotEmpty) {
        _devices = meshDevices.map((d) {
          final dist = (d['distanceMeters'] as num?)?.toInt() ?? 12;
          final bars = (d['signalBars'] as num?)?.toInt() ?? 3;
          return MeshDevice(
            id: d['deviceIdentifier']?.toString() ?? d['id']?.toString() ?? 'dev_${math.Random().nextInt(999)}',
            name: d['displayName']?.toString() ?? 'Nearby Peer',
            distanceMeters: dist,
            signalBars: bars,
            avatarUrl: '',
            latitude: (d['latitude'] as num?)?.toDouble() ?? myLatitude,
            longitude: (d['longitude'] as num?)?.toDouble() ?? myLongitude,
          );
        }).toList();
      }

      final convData = await api.fetchMeshConversations(token: _authToken);
      if (convData.isNotEmpty) {
        for (final c in convData) {
          final cid = c['conversationId']?.toString() ?? c['id']?.toString() ?? '';
          if (cid.isEmpty) continue;
          if (_conversations.every((x) => x.id != cid)) {
            _conversations.add(MeshConversation(
              id: cid,
              title: c['title']?.toString() ?? 'Offline Peer',
              lastMessage: c['lastMessage']?.toString() ?? '',
              timeAgo: c['lastMessageTime']?.toString() ?? '',
              unreadCount: (c['unreadCount'] as num?)?.toInt() ?? 0,
              type: c['category']?.toString() ?? 'direct',
              distanceMeters: (c['distanceMeters'] as num?)?.toInt() ?? 10,
              avatarUrl: '',
              isEncrypted: (c['isEncrypted'] as bool?) ?? true,
            ));
          }
        }
        await _saveToStorage();
      }
    } catch (_) {
      // Offline mode: preserve locally discovered BroadcastChannel peers & saved chats cleanly
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  void sendMessage(
    String conversationId,
    String content, {
    String? conversationTitle,
    String conversationType = 'direct',
  }) {
    final clean = content.trim();
    if (clean.isEmpty) return;

    final msgId = 'msg_${DateTime.now().microsecondsSinceEpoch}';
    final newMsg = MeshMessage(
      id: msgId,
      senderId: _myUserId,
      senderName: _myUserName,
      receiverId: conversationId,
      content: clean,
      timestamp: DateTime.now(),
      isOutgoing: true,
      isBroadcast: conversationType == 'broadcast' || conversationId == 'conv_broadcast',
    );

    _conversationMessages.putIfAbsent(conversationId, () => []).add(newMsg);
    _totalMessagesCount++;

    _upsertConversation(
      id: conversationId,
      title: conversationTitle ?? (conversationId == 'conv_broadcast' ? 'Local Broadcast' : conversationId),
      type: conversationId == 'conv_broadcast' ? 'broadcast' : conversationType,
      lastMessage: clean,
    );

    // Broadcast across local Web BroadcastChannel immediately (works with 0 internet)
    PlatformAudioBridge.postWebMeshMessage(jsonEncode({
      'kind': 'mesh_msg',
      'msgId': msgId,
      'nodeId': _myUserId,
      'senderName': _myUserName,
      'convId': conversationId,
      'convTitle': conversationTitle ?? _myUserName,
      'convType': conversationId == 'conv_broadcast' ? 'broadcast' : conversationType,
      'content': clean,
      'isSos': false,
    }));

    unawaited(_saveToStorage());
    notifyListeners();

    // Best-effort cloud sync if connection is available
    if (_authToken != null && _authToken!.isNotEmpty) {
      unawaited(
        ApiClient().sendMeshMessage(
          conversationId: conversationId,
          senderDeviceId: _myUserId,
          senderName: _myUserName,
          content: clean,
          token: _authToken,
        ).catchError((_) => false),
      );
    }
  }

  void sendSosAlert(String alertMessage) {
    final cleanAlert = alertMessage.trim().isEmpty ? 'Emergency SOS Alert' : alertMessage.trim();
    final alertId = 'sos_${DateTime.now().millisecondsSinceEpoch}';
    final sos = MeshSosAlert(
      id: alertId,
      senderId: _myUserId,
      senderName: _myUserName,
      message: cleanAlert,
      latitude: myLatitude,
      longitude: myLongitude,
      altitudeMeters: myAltitudeMeters,
      timestamp: DateTime.now(),
    );

    _recentSosAlerts.insert(0, sos);
    _sosSentCount++;

    sendMessage(
      'conv_broadcast',
      '🚨 [EMERGENCY SOS]: $cleanAlert (GPS: ${myLatitude.toStringAsFixed(4)}, ${myLongitude.toStringAsFixed(4)})',
      conversationTitle: 'Emergency Broadcast',
      conversationType: 'broadcast',
    );

    if (_authToken != null && _authToken!.isNotEmpty) {
      unawaited(
        ApiClient().sendMeshSosAlert(
          alertId: alertId,
          senderDeviceId: _myUserId,
          senderName: _myUserName,
          emergencyMessage: cleanAlert,
          latitude: myLatitude,
          longitude: myLongitude,
          altitudeMeters: myAltitudeMeters.toDouble(),
          locationAddress: myAddress,
          token: _authToken,
        ).catchError((_) => false),
      );
    }
  }

  void toggleMeshNetwork(bool active) {
    _isMeshActive = active;
    if (active) _broadcastPresencePacket();
    notifyListeners();
  }

  Future<void> clearLocalHistory() async {
    _devices = [];
    _conversations = [];
    _conversationMessages.clear();
    _recentSosAlerts.clear();
    _sosSentCount = 0;
    _totalMessagesCount = 0;
    await _saveToStorage();
    notifyListeners();
  }
}
