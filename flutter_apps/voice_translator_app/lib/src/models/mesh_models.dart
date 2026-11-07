class MeshDevice {
  final String id;
  final String name;
  final int distanceMeters;
  final int signalBars; // 1 to 4
  final bool isConnected;
  final String avatarUrl;
  final double latitude;
  final double longitude;
  final int batteryPercent;
  final bool isRelayNode;

  MeshDevice({
    required this.id,
    required this.name,
    required this.distanceMeters,
    required this.signalBars,
    this.isConnected = true,
    required this.avatarUrl,
    required this.latitude,
    required this.longitude,
    this.batteryPercent = 85,
    this.isRelayNode = true,
  });
}

class MeshMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId; // or groupId
  final String content;
  final DateTime timestamp;
  final bool isOutgoing;
  final bool isEncrypted;
  final String status; // 'sent', 'delivered', 'read'
  final bool isSos;
  final bool isBroadcast;

  MeshMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.content,
    required this.timestamp,
    required this.isOutgoing,
    this.isEncrypted = true,
    this.status = 'delivered',
    this.isSos = false,
    this.isBroadcast = false,
  });

  bool get isIncoming => !isOutgoing;
  String get timeString => '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
}

class MeshSosAlert {
  final String id;
  final String senderId;
  final String senderName;
  final String message;
  final double latitude;
  final double longitude;
  final int altitudeMeters;
  final DateTime timestamp;
  final String severity; // 'High', 'Critical'

  MeshSosAlert({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.latitude,
    required this.longitude,
    this.altitudeMeters = 12,
    required this.timestamp,
    this.severity = 'Critical',
  });
}

class MeshConversation {
  final String id;
  final String title;
  final String lastMessage;
  final String timeAgo;
  final int unreadCount;
  final String type; // 'direct', 'group', 'broadcast'
  final String avatarUrl;
  final int? distanceMeters;
  final bool isEncrypted;

  MeshConversation({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.timeAgo,
    this.unreadCount = 0,
    required this.type,
    required this.avatarUrl,
    this.distanceMeters,
    this.isEncrypted = true,
  });

  bool get isDirectPeer => type == 'direct';
  bool get isGroup => type == 'group';
  bool get isBroadcast => type == 'broadcast';
  String get lastMessageTime => timeAgo;
}

