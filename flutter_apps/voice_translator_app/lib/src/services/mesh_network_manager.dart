import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models/mesh_models.dart';

class MeshNetworkManager extends ChangeNotifier {
  static final MeshNetworkManager instance = MeshNetworkManager._internal();

  MeshNetworkManager._internal() {
    rescanNearbyDevices();
  }

  // Current Device State
  final String myUserId = 'MC-7A3F88';
  final String myUserName = 'Babu Sarder';
  final String myAvatarUrl = 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=200&q=80';
  final double myLatitude = 22.3836;
  final double myLongitude = 91.7883;
  final int myAltitudeMeters = 12;
  final String myAddress = 'Mirpur, Dhaka, Bangladesh';

  bool _isMeshActive = true;
  bool _isScanning = false;
  int _sosSentCount = 3;
  int _totalMessagesCount = 24;

  bool get isMeshActive => _isMeshActive;
  bool get isScanning => _isScanning;
  int get sosSentCount => _sosSentCount;
  int get totalMessagesCount => _totalMessagesCount;
  int get totalConnectionsCount => _devices.length;
  int get totalGroupsCount => 5;

  List<MeshDevice> _devices = [];
  List<MeshConversation> _conversations = [];
  final Map<String, List<MeshMessage>> _conversationMessages = {};
  final List<MeshSosAlert> _recentSosAlerts = [];

  List<MeshDevice> get devices => List.unmodifiable(_devices);
  List<MeshConversation> get conversations => List.unmodifiable(_conversations);
  List<MeshSosAlert> get recentSosAlerts => List.unmodifiable(_recentSosAlerts);

  List<MeshMessage> getMessagesFor(String conversationId) {
    return _conversationMessages[conversationId] ?? [];
  }

  void _initSampleData() {
    // 12 Connected Devices from UI design
    _devices = [
      MeshDevice(
        id: 'dev_1',
        name: 'Arafat Rahman',
        distanceMeters: 12,
        signalBars: 4,
        avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3840,
        longitude: 91.7890,
      ),
      MeshDevice(
        id: 'dev_2',
        name: 'Sadia Islam',
        distanceMeters: 18,
        signalBars: 3,
        avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3830,
        longitude: 91.7875,
      ),
      MeshDevice(
        id: 'dev_3',
        name: 'Rakib Hasan',
        distanceMeters: 25,
        signalBars: 3,
        avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3845,
        longitude: 91.7878,
      ),
      MeshDevice(
        id: 'dev_4',
        name: 'Mim Akter',
        distanceMeters: 32,
        signalBars: 2,
        avatarUrl: 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3828,
        longitude: 91.7895,
      ),
      MeshDevice(
        id: 'dev_5',
        name: 'Taufiq Ahmed',
        distanceMeters: 45,
        signalBars: 2,
        avatarUrl: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3850,
        longitude: 91.7870,
      ),
      MeshDevice(
        id: 'dev_6',
        name: 'Nusrat Jahan',
        distanceMeters: 58,
        signalBars: 1,
        avatarUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3820,
        longitude: 91.7865,
      ),
      MeshDevice(
        id: 'dev_7',
        name: 'Tanvir Hossain',
        distanceMeters: 65,
        signalBars: 1,
        avatarUrl: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3855,
        longitude: 91.7898,
      ),
      MeshDevice(
        id: 'dev_8',
        name: 'Farhana Mimi',
        distanceMeters: 72,
        signalBars: 2,
        avatarUrl: 'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3815,
        longitude: 91.7885,
      ),
      MeshDevice(
        id: 'dev_9',
        name: 'Shuvo Hasan',
        distanceMeters: 85,
        signalBars: 2,
        avatarUrl: 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3860,
        longitude: 91.7860,
      ),
      MeshDevice(
        id: 'dev_10',
        name: 'Zico Khan',
        distanceMeters: 98,
        signalBars: 1,
        avatarUrl: 'https://images.unsplash.com/photo-1522075469751-3a6694fb2f61?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3810,
        longitude: 91.7905,
      ),
      MeshDevice(
        id: 'dev_11',
        name: 'Mahmudul Hasan',
        distanceMeters: 110,
        signalBars: 1,
        avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3865,
        longitude: 91.7910,
      ),
      MeshDevice(
        id: 'dev_12',
        name: 'Sumaiya Akter',
        distanceMeters: 125,
        signalBars: 1,
        avatarUrl: 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=200&q=80',
        latitude: 22.3805,
        longitude: 91.7850,
      ),
    ];

    // Chats matching Screen #5
    _conversations = [
      MeshConversation(
        id: 'conv_arafat',
        title: 'Arafat Rahman',
        lastMessage: 'How are you doing?',
        timeAgo: '09:30 AM',
        unreadCount: 2,
        type: 'direct',
        distanceMeters: 12,
        avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      ),
      MeshConversation(
        id: 'conv_rescue_team',
        title: 'Group: Rescue Team',
        lastMessage: 'Is everyone safe?',
        timeAgo: '09:25 AM',
        unreadCount: 5,
        type: 'group',
        avatarUrl: 'https://images.unsplash.com/photo-1582213782179-e0d53f98f2ca?auto=format&fit=crop&w=200&q=80',
      ),
      MeshConversation(
        id: 'conv_sadia',
        title: 'Sadia Islam',
        lastMessage: 'I am safe and doing well, thank you',
        timeAgo: '09:20 AM',
        unreadCount: 0,
        type: 'direct',
        distanceMeters: 18,
        avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=200&q=80',
      ),
      MeshConversation(
        id: 'conv_mirpur_camp',
        title: 'Mirpur Camp',
        lastMessage: 'New emergency update posted',
        timeAgo: '09:15 AM',
        unreadCount: 1,
        type: 'group',
        avatarUrl: 'https://images.unsplash.com/photo-1517048676732-d65bc937f952?auto=format&fit=crop&w=200&q=80',
      ),
      MeshConversation(
        id: 'conv_rakib',
        title: 'Rakib Hasan',
        lastMessage: 'All clear, confirmed',
        timeAgo: '09:10 AM',
        unreadCount: 0,
        type: 'direct',
        distanceMeters: 25,
        avatarUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      ),
      MeshConversation(
        id: 'conv_broadcast',
        title: 'Broadcast Message',
        lastMessage: 'All residents are advised to stay in safe shelter',
        timeAgo: '09:05 AM',
        unreadCount: 0,
        type: 'broadcast',
        avatarUrl: 'https://images.unsplash.com/photo-1505373877841-8d25f7d46678?auto=format&fit=crop&w=200&q=80',
      ),
    ];

    // Messages for Arafat Rahman (Screen #6)
    _conversationMessages['conv_arafat'] = [
      MeshMessage(
        id: 'msg_1',
        senderId: 'dev_1',
        senderName: 'Arafat Rahman',
        receiverId: myUserId,
        content: 'Hey, where are you located right now?',
        timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
        isOutgoing: false,
      ),
      MeshMessage(
        id: 'msg_2',
        senderId: myUserId,
        senderName: myUserName,
        receiverId: 'dev_1',
        content: 'I am in a safe zone, what about you?',
        timestamp: DateTime.now().subtract(const Duration(minutes: 14)),
        isOutgoing: true,
      ),
      MeshMessage(
        id: 'msg_3',
        senderId: 'dev_1',
        senderName: 'Arafat Rahman',
        receiverId: myUserId,
        content: 'I am currently at the designated camp',
        timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
        isOutgoing: false,
      ),
      MeshMessage(
        id: 'msg_4',
        senderId: myUserId,
        senderName: myUserName,
        receiverId: 'dev_1',
        content: 'Let everyone know we are safe and sound',
        timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
        isOutgoing: true,
      ),
    ];
  }

  Future<void> rescanNearbyDevices() async {
    _isScanning = true;
    notifyListeners();
    final api = ApiClient();
    try {
      // 1. Try the dedicated mesh devices endpoint first
      final meshDevices = await api.fetchNearbyMeshDevices();
      if (meshDevices.isNotEmpty) {
        _devices = meshDevices.map((d) {
          final dist = (d['distanceMeters'] as num?)?.toInt() ?? 12;
          final bars = (d['signalBars'] as num?)?.toInt() ?? 3;
          return MeshDevice(
            id: d['deviceIdentifier']?.toString() ?? d['id']?.toString() ?? 'dev_unknown',
            name: d['displayName']?.toString() ?? 'Galaxy Peer',
            distanceMeters: dist,
            signalBars: bars,
            avatarUrl: 'https://i.pravatar.cc/150',
            latitude: (d['latitude'] as num?)?.toDouble() ?? 22.3836,
            longitude: (d['longitude'] as num?)?.toDouble() ?? 91.7883,
          );
        }).toList();
      } else {
        // 2. Fallback: nearby social users as mesh peers
        final users = await api.fetchNearbyUsers();
        if (users.isNotEmpty) {
          final random = math.Random(DateTime.now().millisecondsSinceEpoch);
          _devices = users.map((u) {
            final dist = 8 + random.nextInt(75);
            final bars = dist < 20 ? 4 : (dist < 45 ? 3 : 2);
            return MeshDevice(
              id: u['id']?.toString() ?? 'dev_${random.nextInt(9999)}',
              name: u['name']?.toString() ?? 'Galaxy Peer',
              distanceMeters: dist,
              signalBars: bars,
              avatarUrl: u['avatarUrl']?.toString() ?? 'https://i.pravatar.cc/150',
              latitude: 22.3836 + (random.nextDouble() - 0.5) * 0.01,
              longitude: 91.7883 + (random.nextDouble() - 0.5) * 0.01,
            );
          }).toList();
        } else {
          _initSampleData();
        }
      }

      // 3. Also fetch real mesh conversations
      final convData = await api.fetchMeshConversations();
      if (convData.isNotEmpty) {
        _conversations = convData.map((c) => MeshConversation(
          id: c['conversationId']?.toString() ?? c['id']?.toString() ?? 'conv_unknown',
          title: c['title']?.toString() ?? 'Unknown',
          lastMessage: c['lastMessage']?.toString() ?? '',
          timeAgo: c['lastMessageTime']?.toString() ?? '',
          unreadCount: (c['unreadCount'] as num?)?.toInt() ?? 0,
          type: c['category']?.toString() ?? 'direct',
          distanceMeters: (c['distanceMeters'] as num?)?.toInt() ?? 0,
          avatarUrl: 'https://i.pravatar.cc/150',
          isEncrypted: (c['isEncrypted'] as bool?) ?? true,
        )).toList();
      }
    } catch (_) {
      if (_devices.isEmpty) _initSampleData();
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  void sendMessage(String conversationId, String content) {
    if (content.trim().isEmpty) return;

    final newMsg = MeshMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      senderId: myUserId,
      senderName: myUserName,
      receiverId: conversationId,
      content: content.trim(),
      timestamp: DateTime.now(),
      isOutgoing: true,
    );

    if (!_conversationMessages.containsKey(conversationId)) {
      _conversationMessages[conversationId] = [];
    }
    _conversationMessages[conversationId]!.add(newMsg);
    _totalMessagesCount++;

    // Update conversation last message preview
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx != -1) {
      final old = _conversations[idx];
      _conversations[idx] = MeshConversation(
        id: old.id,
        title: old.title,
        lastMessage: content.trim(),
        timeAgo: 'Just now',
        unreadCount: 0,
        type: old.type,
        distanceMeters: old.distanceMeters,
        avatarUrl: old.avatarUrl,
        isEncrypted: old.isEncrypted,
      );
    }
    notifyListeners();

    // Fire-and-forget backend sync (does not block UI)
    ApiClient().sendMeshMessage(
      conversationId: conversationId,
      senderDeviceId: myUserId,
      senderName: myUserName,
      content: content.trim(),
    );
  }

  void sendSosAlert(String alertMessage) {
    final alertId = 'sos_${DateTime.now().millisecondsSinceEpoch}';
    final sos = MeshSosAlert(
      id: alertId,
      senderId: myUserId,
      senderName: myUserName,
      message: alertMessage,
      latitude: myLatitude,
      longitude: myLongitude,
      altitudeMeters: myAltitudeMeters,
      timestamp: DateTime.now(),
    );

    _recentSosAlerts.insert(0, sos);
    _sosSentCount++;

    // Broadcast message to mesh broadcast channel
    sendMessage('conv_broadcast', '🚨 [EMERGENCY SOS]: $alertMessage (Location: $myLatitude, $myLongitude)');

    notifyListeners();

    // Fire-and-forget backend sync
    ApiClient().sendMeshSosAlert(
      alertId: alertId,
      senderDeviceId: myUserId,
      senderName: myUserName,
      emergencyMessage: alertMessage,
      latitude: myLatitude,
      longitude: myLongitude,
      altitudeMeters: myAltitudeMeters.toDouble(),
      locationAddress: myAddress,
    );
  }

  void toggleMeshNetwork(bool active) {
    _isMeshActive = active;
    notifyListeners();
  }
}
