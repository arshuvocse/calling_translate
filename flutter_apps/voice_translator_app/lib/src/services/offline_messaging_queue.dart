import 'dart:async';
import 'dart:math';
import '../models.dart';
import '../api_client.dart';

class OfflineMessagingQueue {
  OfflineMessagingQueue._();
  static final OfflineMessagingQueue instance = OfflineMessagingQueue._();

  final List<ChatMessage> _pendingQueue = [];
  bool _isSyncing = false;

  List<ChatMessage> get pendingMessages => List.unmodifiable(_pendingQueue);
  int get pendingCount => _pendingQueue.length;

  static String generateClientMessageId() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  ChatMessage enqueueMessage({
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
    final clientMessageId = generateClientMessageId();
    final pendingMsg = ChatMessage(
      id: clientMessageId,
      senderUserId: senderUserId,
      recipientUserId: recipientUserId,
      groupId: groupId,
      message: message,
      messageType: messageType,
      mediaUrl: mediaUrl,
      createdAt: DateTime.now(),
      clientMessageId: clientMessageId,
      deliveryStatus: 'Pending',
      replyToMessageId: replyToMessageId,
      voiceDurationSeconds: voiceDurationSeconds,
      fileName: fileName,
      fileSize: fileSize,
    );

    _pendingQueue.add(pendingMsg);
    return pendingMsg;
  }

  Future<int> syncPending(ApiClient apiClient, String token) async {
    if (_isSyncing || _pendingQueue.isEmpty) return 0;
    _isSyncing = true;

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
      }
      return syncedCount;
    } catch (_) {
      return 0;
    }
 finally {
      _isSyncing = false;
    }
  }

  void markSent(String clientMessageId) {
    _pendingQueue.removeWhere((m) => m.clientMessageId == clientMessageId);
  }

  void clear() {
    _pendingQueue.clear();
  }
}
