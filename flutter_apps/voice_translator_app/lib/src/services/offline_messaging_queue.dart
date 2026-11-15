import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_client.dart';
import '../models.dart';

/// Persistent offline messaging queue & local conversation cache.
/// Stores outgoing messages when offline to SharedPreferences and
/// automatically flushes them via `/api/messages/sync` once connectivity returns.
class OfflineMessagingQueue extends ChangeNotifier {
  OfflineMessagingQueue._();
  static final OfflineMessagingQueue instance = OfflineMessagingQueue._();

  static const String _queueStorageKey = 'skayhigh_offline_msg_queue_v1';
  static const String _cacheKeyPrefix = 'skayhigh_chat_cache_v1_';

  final List<ChatMessage> _pendingQueue = [];
  bool _initialized = false;
  bool _isSyncing = false;

  List<ChatMessage> get pendingMessages => List.unmodifiable(_pendingQueue);
  int get pendingCount => _pendingQueue.length;
  bool get isSyncing => _isSyncing;

  static String generateClientMessageId() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_queueStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        _pendingQueue
          ..clear()
          ..addAll(list.whereType<Map>().map((m) => ChatMessage.fromMap(m)));
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _queueStorageKey,
        jsonEncode(_pendingQueue.map((m) => m.toMap()).toList()),
      );
    } catch (_) {}
  }

  List<ChatMessage> getPendingMessagesForPeer(String peerUserId) {
    return _pendingQueue
        .where((m) => m.recipientUserId == peerUserId || m.senderUserId == peerUserId)
        .toList(growable: false);
  }

  Future<List<ChatMessage>> getCachedMessagesForPeer(String peerUserId) async {
    await ensureInitialized();
    final List<ChatMessage> result = [];
    final Set<String> seen = {};
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_cacheKeyPrefix$peerUserId');
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final item in list) {
          if (item is Map) {
            final msg = ChatMessage.fromMap(item);
            if (seen.add(msg.id)) {
              result.add(msg);
            }
          }
        }
      }
    } catch (_) {}

    for (final pending in getPendingMessagesForPeer(peerUserId)) {
      if (seen.add(pending.id)) {
        result.add(pending);
      }
    }
    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result;
  }

  Future<void> cacheConversation(String peerUserId, List<ChatMessage> messages) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clipped = messages.length > 100
          ? messages.sublist(messages.length - 100)
          : messages;
      await prefs.setString(
        '$_cacheKeyPrefix$peerUserId',
        jsonEncode(clipped.map((m) => m.toMap()).toList()),
      );
    } catch (_) {}
  }

  ChatMessage enqueueMessage({
    String? clientMessageId,
    required String senderUserId,
    required String recipientUserId,
    String? groupId,
    required String message,
    String messageType = 'Text',
    String? mediaUrl,
    String? replyToMessageId,
    int? voiceDurationSeconds,
    String? fileName,
    int? fileSize,
  }) {
    final msgId = (clientMessageId != null && clientMessageId.isNotEmpty)
        ? clientMessageId
        : generateClientMessageId();

    final existingIdx = _pendingQueue.indexWhere((m) => m.clientMessageId == msgId || m.id == msgId);
    if (existingIdx != -1) {
      return _pendingQueue[existingIdx];
    }

    final pendingMsg = ChatMessage(
      id: msgId,
      senderUserId: senderUserId,
      recipientUserId: recipientUserId,
      groupId: groupId,
      message: message,
      messageType: messageType,
      mediaUrl: mediaUrl,
      createdAt: DateTime.now(),
      clientMessageId: msgId,
      deliveryStatus: 'Pending',
      replyToMessageId: replyToMessageId,
      voiceDurationSeconds: voiceDurationSeconds,
      fileName: fileName,
      fileSize: fileSize,
    );

    _pendingQueue.add(pendingMsg);
    unawaited(_persistQueue());
    notifyListeners();
    return pendingMsg;
  }

  Future<int> syncPending(ApiClient apiClient, String token) async {
    await ensureInitialized();
    if (_isSyncing || _pendingQueue.isEmpty || token.isEmpty || token == 'demo-token-qa') {
      return 0;
    }
    _isSyncing = true;
    notifyListeners();

    try {
      final payload = _pendingQueue.map((msg) => {
        'clientMessageId': msg.clientMessageId,
        'recipientUserId': msg.recipientUserId.isNotEmpty ? msg.recipientUserId : null,
        'groupId': msg.groupId,
        'message': msg.message,
        'messageType': msg.messageType,
        'mediaUrl': msg.mediaUrl,
        'replyToMessageId': msg.replyToMessageId,
        'voiceDurationSeconds': msg.voiceDurationSeconds,
        'clientTimestamp': msg.createdAt.toIso8601String(),
      }).toList();

      final syncedCount = await apiClient.syncOfflineMessages(token, payload);
      if (syncedCount > 0) {
        if (syncedCount >= _pendingQueue.length) {
          _pendingQueue.clear();
        } else {
          _pendingQueue.removeRange(0, syncedCount);
        }
        await _persistQueue();
      }
      return syncedCount;
    } catch (_) {
      return 0;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> markSent(String clientMessageId) async {
    final before = _pendingQueue.length;
    _pendingQueue.removeWhere((m) => m.clientMessageId == clientMessageId || m.id == clientMessageId);
    if (_pendingQueue.length != before) {
      await _persistQueue();
      notifyListeners();
    }
  }

  Future<void> clear() async {
    _pendingQueue.clear();
    await _persistQueue();
    notifyListeners();
  }
}
