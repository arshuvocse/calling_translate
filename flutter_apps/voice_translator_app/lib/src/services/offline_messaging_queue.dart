import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../api_client.dart';
import '../config.dart';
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
  final Map<String, String> _recipientPhones = {};
  bool _initialized = false;
  bool _isSyncing = false;

  List<ChatMessage> get pendingMessages => List.unmodifiable(_pendingQueue);
  int get pendingCount => _pendingQueue.length;
  bool get isSyncing => _isSyncing;

  String? recipientPhoneFor(String clientMessageIdOrId) =>
      _recipientPhones[clientMessageIdOrId];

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
        _pendingQueue.clear();
        _recipientPhones.clear();
        for (final item in list.whereType<Map>()) {
          final msg = ChatMessage.fromMap(item);
          _pendingQueue.add(msg);
          final phone = item['recipientPhone']?.toString().trim() ?? '';
          if (phone.isNotEmpty) {
            final key = (msg.clientMessageId != null && msg.clientMessageId!.isNotEmpty)
                ? msg.clientMessageId!
                : msg.id;
            _recipientPhones[key] = phone;
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final serialized = _pendingQueue.map((m) {
        final map = m.toMap();
        final key = (m.clientMessageId != null && m.clientMessageId!.isNotEmpty)
            ? m.clientMessageId!
            : m.id;
        final phone = _recipientPhones[key];
        if (phone != null && phone.isNotEmpty) {
          map['recipientPhone'] = phone;
        }
        return map;
      }).toList();
      await prefs.setString(
        _queueStorageKey,
        jsonEncode(serialized),
      );
    } catch (_) {}
  }

  List<ChatMessage> getPendingMessagesForPeer(String peerUserId) {
    final normalized = peerUserId.trim();
    return _pendingQueue.where((m) {
      if (m.recipientUserId == normalized || m.senderUserId == normalized) {
        return true;
      }
      final key = (m.clientMessageId != null && m.clientMessageId!.isNotEmpty)
          ? m.clientMessageId!
          : m.id;
      final phone = _recipientPhones[key];
      return phone != null && phone.isNotEmpty && phone == normalized;
    }).toList(growable: false);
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
    String? recipientUserId,
    String? recipientPhone,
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

    final cleanRecipientId = (recipientUserId ?? '').trim();
    final cleanRecipientPhone = (recipientPhone ?? '').trim();

    final pendingMsg = ChatMessage(
      id: msgId,
      senderUserId: senderUserId,
      recipientUserId: cleanRecipientId,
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

    if (cleanRecipientPhone.isNotEmpty) {
      _recipientPhones[msgId] = cleanRecipientPhone;
    }
    _pendingQueue.add(pendingMsg);
    unawaited(_persistQueue());
    notifyListeners();
    return pendingMsg;
  }

  Future<int> syncPending(
    ApiClient apiClient,
    String token, {
    http.Client? httpClient,
  }) async {
    await ensureInitialized();
    if (_isSyncing || _pendingQueue.isEmpty || token.isEmpty || token == 'demo-token-qa') {
      return 0;
    }
    _isSyncing = true;
    notifyListeners();

    try {
      final payload = _pendingQueue.map((msg) {
        final key = (msg.clientMessageId != null && msg.clientMessageId!.isNotEmpty)
            ? msg.clientMessageId!
            : msg.id;
        final phone = _recipientPhones[key];
        return {
          'clientMessageId': msg.clientMessageId,
          'recipientUserId': msg.recipientUserId.isNotEmpty ? msg.recipientUserId : null,
          if (phone != null && phone.isNotEmpty) 'recipientPhone': phone,
          'groupId': msg.groupId,
          'message': msg.message,
          'messageType': msg.messageType,
          'mediaUrl': msg.mediaUrl,
          'replyToMessageId': msg.replyToMessageId,
          'voiceDurationSeconds': msg.voiceDurationSeconds,
          'clientTimestamp': msg.createdAt.toIso8601String(),
        };
      }).toList();

      final uri = AppConfig.api('/api/chat/batch-sync');
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
      final body = jsonEncode({'messages': payload});
      final response = httpClient != null
          ? await httpClient.post(uri, headers: headers, body: body)
          : await http.post(uri, headers: headers, body: body);

      if (response.statusCode >= 400) {
        return 0;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        return 0;
      }

      final rawSynced = decoded['syncedMessages'] ?? decoded['SyncedMessages'];
      if (rawSynced is! List) {
        return 0;
      }

      final confirmedIds = <String>{};
      for (final item in rawSynced) {
        if (item is Map) {
          final cid = (item['clientMessageId'] ?? item['ClientMessageId'])?.toString().trim() ?? '';
          final status = (item['status'] ?? item['Status'])?.toString().trim().toLowerCase() ?? '';
          if (cid.isNotEmpty &&
              (status.isEmpty ||
                  status == 'synced' ||
                  status == 'alreadysynced' ||
                  status == 'already_synced')) {
            confirmedIds.add(cid);
          }
        }
      }

      if (confirmedIds.isEmpty) {
        return 0;
      }

      final beforeCount = _pendingQueue.length;
      _pendingQueue.removeWhere((m) {
        final cid = m.clientMessageId;
        final matched = (cid != null && confirmedIds.contains(cid)) || confirmedIds.contains(m.id);
        if (matched) {
          if (cid != null) _recipientPhones.remove(cid);
          _recipientPhones.remove(m.id);
        }
        return matched;
      });
      final removedCount = beforeCount - _pendingQueue.length;
      if (removedCount > 0) {
        await _persistQueue();
      }
      return confirmedIds.length;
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
    _recipientPhones.remove(clientMessageId);
    if (_pendingQueue.length != before) {
      await _persistQueue();
      notifyListeners();
    }
  }

  Future<void> clear() async {
    _pendingQueue.clear();
    _recipientPhones.clear();
    await _persistQueue();
    notifyListeners();
  }
}
