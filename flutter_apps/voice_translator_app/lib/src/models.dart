String? _sanitizeAvatarUrl(dynamic raw) {
  final s = raw?.toString().trim() ?? '';
  if (s.isEmpty || s.contains('i.pravatar.cc')) return null;
  return s;
}

class AppUser {
  AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.preferredSourceLanguage,
    required this.preferredTargetLanguage,
    this.avatarUrl,
    this.coverPhotoUrl,
    this.bio,
    this.country,
    this.username,
    this.isVerified = false,
    this.followersCount = 0,
    this.followingCount = 0,
    this.friendsCount = 0,
    this.postsCount = 0,
    this.videosCount = 0,
    this.liveStreamsCount = 0,
    this.isFollowing = false,
    this.isFriend = false,
    this.friendRequestStatus = 'None',
    this.phoneNumber,
    this.distanceKm,
    this.latitude,
    this.longitude,
    this.role,
    this.profession,
    this.company,
    this.skillsJson,
    this.websiteUrl,
    this.socialLinksJson,
    this.isPrivateProfile = false,
    this.allowDirectMessages = 'Everyone',
    this.showOnlineStatus = true,
    this.showLastSeen = true,
  });

  final String id;
  final String displayName;
  final String email;
  final String preferredSourceLanguage;
  final String preferredTargetLanguage;
  final String? avatarUrl;
  final String? coverPhotoUrl;
  final String? bio;
  final String? country;
  final String? username;
  final bool isVerified;
  final int followersCount;
  final int followingCount;
  final int friendsCount;
  final int postsCount;
  final int videosCount;
  final int liveStreamsCount;
  final bool isFollowing;
  final bool isFriend;
  final String friendRequestStatus;
  final String? phoneNumber;
  final double? distanceKm;
  final double? latitude;
  final double? longitude;
  final String? role;
  final String? profession;
  final String? company;
  final String? skillsJson;
  final String? websiteUrl;
  final String? socialLinksJson;
  final bool isPrivateProfile;
  final String allowDirectMessages;
  final bool showOnlineStatus;
  final bool showLastSeen;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id']?.toString() ?? '',
    displayName: json['displayName']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    preferredSourceLanguage: json['preferredSourceLanguage']?.toString() ?? 'bn-BD',
    preferredTargetLanguage: json['preferredTargetLanguage']?.toString() ?? 'en-US',
    avatarUrl: _sanitizeAvatarUrl(json['avatarUrl']),
    coverPhotoUrl: json['coverPhotoUrl']?.toString() ?? 'https://images.unsplash.com/photo-1579546929518-9e396f3cc809?auto=format&fit=crop&w=1200&q=80',
    bio: json['bio']?.toString() ?? 'Living across languages with Voice Translator 🌌',
    country: json['country']?.toString() ?? 'Bangladesh',
    username: json['username']?.toString() ?? '@${json['displayName']?.toString().toLowerCase().replaceAll(' ', '') ?? 'user'}',
    isVerified: json['isVerified'] == true,
    followersCount: (json['followersCount'] as num?)?.toInt() ?? 0,
    followingCount: (json['followingCount'] as num?)?.toInt() ?? 0,
    friendsCount: (json['friendsCount'] as num?)?.toInt() ?? 0,
    postsCount: (json['postsCount'] as num?)?.toInt() ?? 0,
    videosCount: (json['videosCount'] as num?)?.toInt() ?? 0,
    liveStreamsCount: (json['liveStreamsCount'] as num?)?.toInt() ?? 0,
    isFollowing: json['isFollowing'] == true,
    isFriend: json['isFriend'] == true,
    friendRequestStatus: json['friendRequestStatus']?.toString() ?? 'None',
    phoneNumber: json['phoneNumber']?.toString(),
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    role: json['role']?.toString(),
    profession: json['profession']?.toString(),
    company: json['company']?.toString(),
    skillsJson: json['skillsJson']?.toString(),
    websiteUrl: json['websiteUrl']?.toString(),
    socialLinksJson: json['socialLinksJson']?.toString(),
    isPrivateProfile: json['isPrivateProfile'] == true,
    allowDirectMessages: json['allowDirectMessages']?.toString() ?? 'Everyone',
    showOnlineStatus: json['showOnlineStatus'] != false,
    showLastSeen: json['showLastSeen'] != false,
  );
}

class UsernameCheckResult {
  UsernameCheckResult({
    required this.isAvailable,
    required this.normalizedUsername,
    this.reason,
  });

  final bool isAvailable;
  final String normalizedUsername;
  final String? reason;

  factory UsernameCheckResult.fromJson(Map<String, dynamic> json) => UsernameCheckResult(
    isAvailable: json['isAvailable'] == true,
    normalizedUsername: json['normalizedUsername']?.toString() ?? '',
    reason: json['reason']?.toString(),
  );
}

class AuthUser {
  AuthUser({
    required this.userId,
    required this.displayName,
    required this.email,
    required this.token,
    this.username,
    this.avatarUrl,
    this.phoneNumber,
    this.isVerified = false,
    this.role = 'User',
    this.preferredSourceLanguage = 'bn-BD',
    this.preferredTargetLanguage = 'en-US',
  });

  final String userId;
  final String displayName;
  final String email;
  final String token;
  final String? username;
  final String? avatarUrl;
  final String? phoneNumber;
  final bool isVerified;
  final String role;
  final String preferredSourceLanguage;
  final String preferredTargetLanguage;

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    userId: json['userId']?.toString() ?? '',
    displayName: json['displayName']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    token: json['token']?.toString() ?? '',
    username: json['username']?.toString(),
    avatarUrl: _sanitizeAvatarUrl(json['avatarUrl'] ?? json['avatar']),
    phoneNumber: json['phoneNumber']?.toString(),
    isVerified: json['isVerified'] == true,
    role: json['role']?.toString() ?? 'User',
    preferredSourceLanguage: json['preferredSourceLanguage']?.toString() ?? 'bn-BD',
    preferredTargetLanguage: json['preferredTargetLanguage']?.toString() ?? 'en-US',
  );

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'displayName': displayName,
    'email': email,
    'token': token,
    'username': username,
    'avatarUrl': avatarUrl,
    'phoneNumber': phoneNumber,
    'isVerified': isVerified,
    'role': role,
    'preferredSourceLanguage': preferredSourceLanguage,
    'preferredTargetLanguage': preferredTargetLanguage,
  };
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.senderUserId,
    required this.recipientUserId,
    required this.message,
    this.messageType = 'Text',
    this.mediaUrl,
    this.translatedMessage,
    required this.createdAt,
    this.clientMessageId,
    this.deliveryStatus = 'Sent',
    this.deliveredAt,
    this.readAt,
    this.replyToMessageId,
    this.isEdited = false,
    this.isDeleted = false,
    this.groupId,
    this.voiceDurationSeconds,
    this.fileName,
    this.fileSize,
    this.recipientPhone,
  });

  final String id;
  final String senderUserId;
  final String recipientUserId;
  final String message;
  final String messageType;
  final String? mediaUrl;
  final String? translatedMessage;
  final DateTime createdAt;
  final String? clientMessageId;
  String deliveryStatus; // Pending, Sent, Delivered, Read
  DateTime? deliveredAt;
  DateTime? readAt;
  final String? replyToMessageId;
  final bool isEdited;
  final bool isDeleted;
  final String? groupId;
  final int? voiceDurationSeconds;
  final String? fileName;
  final int? fileSize;
  final String? recipientPhone;

  factory ChatMessage.fromMap(Map<Object?, Object?> map) => ChatMessage(
    id: _stringValue(map, 'id') ?? '',
    senderUserId: _stringValue(map, 'senderUserId') ?? '',
    recipientUserId: _stringValue(map, 'recipientUserId') ?? '',
    message: _stringValue(map, 'message') ?? '',
    messageType: _stringValue(map, 'messageType') ?? 'Text',
    mediaUrl: _stringValue(map, 'mediaUrl'),
    translatedMessage: _stringValue(map, 'translatedMessage'),
    createdAt: DateTime.tryParse(_stringValue(map, 'createdAt') ?? '') ?? DateTime.now(),
    clientMessageId: _stringValue(map, 'clientMessageId'),
    deliveryStatus: _stringValue(map, 'deliveryStatus') ?? 'Sent',
    deliveredAt: DateTime.tryParse(_stringValue(map, 'deliveredAt') ?? ''),
    readAt: DateTime.tryParse(_stringValue(map, 'readAt') ?? ''),
    replyToMessageId: _stringValue(map, 'replyToMessageId'),
    isEdited: map['isEdited'] == true,
    isDeleted: map['isDeleted'] == true,
    groupId: _stringValue(map, 'groupId'),
    voiceDurationSeconds: int.tryParse(_stringValue(map, 'voiceDurationSeconds') ?? ''),
    fileName: _stringValue(map, 'fileName'),
    fileSize: int.tryParse(_stringValue(map, 'fileSize') ?? ''),
    recipientPhone: _stringValue(map, 'recipientPhone'),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'senderUserId': senderUserId,
    'recipientUserId': recipientUserId,
    'message': message,
    'messageType': messageType,
    'mediaUrl': mediaUrl,
    'translatedMessage': translatedMessage,
    'createdAt': createdAt.toIso8601String(),
    'clientMessageId': clientMessageId,
    'deliveryStatus': deliveryStatus,
    'deliveredAt': deliveredAt?.toIso8601String(),
    'readAt': readAt?.toIso8601String(),
    'replyToMessageId': replyToMessageId,
    'isEdited': isEdited,
    'isDeleted': isDeleted,
    'groupId': groupId,
    'voiceDurationSeconds': voiceDurationSeconds,
    'fileName': fileName,
    'fileSize': fileSize,
    'recipientPhone': recipientPhone,
  };

  static String? _stringValue(Map<Object?, Object?> map, String key) {
    if (key.isEmpty) return null;
    final exact = map[key];
    if (exact != null) return exact.toString();
    final pascalKey = key[0].toUpperCase() + key.substring(1);
    final pascal = map[pascalKey];
    if (pascal != null) return pascal.toString();
    final lowerKey = key.toLowerCase();
    for (final entry in map.entries) {
      if (entry.key?.toString().toLowerCase() == lowerKey) {
        return entry.value?.toString();
      }
    }
    return null;
  }
}

class ChatGroup {
  ChatGroup({
    required this.id,
    required this.name,
    this.description,
    this.avatarUrl,
    required this.inviteCode,
    required this.createdByUserId,
    this.isPublic = false,
    this.membersCount = 1,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final String? avatarUrl;
  final String inviteCode;
  final String createdByUserId;
  final bool isPublic;
  final int membersCount;
  final DateTime createdAt;

  factory ChatGroup.fromJson(Map<String, dynamic> json) => ChatGroup(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString(),
    avatarUrl: json['avatarUrl']?.toString(),
    inviteCode: json['inviteCode']?.toString() ?? '',
    createdByUserId: json['createdByUserId']?.toString() ?? '',
    isPublic: json['isPublic'] == true,
    membersCount: (json['membersCount'] as num?)?.toInt() ?? 1,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class ChatGroupMember {
  ChatGroupMember({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.role = 'Member',
    this.isMuted = false,
    required this.joinedAt,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String role;
  final bool isMuted;
  final DateTime joinedAt;

  factory ChatGroupMember.fromJson(Map<String, dynamic> json) => ChatGroupMember(
    userId: json['userId']?.toString() ?? '',
    displayName: json['displayName']?.toString() ?? 'Member',
    avatarUrl: json['avatarUrl']?.toString(),
    role: json['role']?.toString() ?? 'Member',
    isMuted: json['isMuted'] == true,
    joinedAt: DateTime.tryParse(json['joinedAt']?.toString() ?? '') ?? DateTime.now(),
  );
}


class ChannelModel {
  ChannelModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.handle,
    this.description,
    this.avatarUrl,
    this.coverPhotoUrl,
    this.category = 'General',
    this.websiteUrl,
    this.socialLinksJson,
    this.contactEmail,
    this.isVerified = false,
    required this.subscribersCount,
    this.videosCount = 0,
    this.shortsCount = 0,
    this.liveCount = 0,
    this.isSubscribed = false,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final String handle;
  final String? description;
  final String? avatarUrl;
  final String? coverPhotoUrl;
  final String category;
  final String? websiteUrl;
  final String? socialLinksJson;
  final String? contactEmail;
  final bool isVerified;
  final int subscribersCount;
  final int videosCount;
  final int shortsCount;
  final int liveCount;
  final bool isSubscribed;
  final DateTime createdAt;

  factory ChannelModel.fromJson(Map<String, dynamic> json) => ChannelModel(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    handle: json['handle']?.toString() ?? '',
    description: json['description']?.toString(),
    avatarUrl: json['avatarUrl']?.toString() ?? 'https://i.pravatar.cc/150?img=12',
    coverPhotoUrl: json['coverPhotoUrl']?.toString() ?? 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80',
    category: json['category']?.toString() ?? 'General',
    websiteUrl: json['websiteUrl']?.toString(),
    socialLinksJson: json['socialLinksJson']?.toString(),
    contactEmail: json['contactEmail']?.toString(),
    isVerified: json['isVerified'] == true,
    subscribersCount: (json['subscribersCount'] as num?)?.toInt() ?? 0,
    videosCount: (json['videosCount'] as num?)?.toInt() ?? 0,
    shortsCount: (json['shortsCount'] as num?)?.toInt() ?? 0,
    liveCount: (json['liveCount'] as num?)?.toInt() ?? 0,
    isSubscribed: json['isSubscribed'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class PostModel {
  PostModel({
    required this.id,
    this.channelId,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    this.channelName,
    this.channelHandle,
    this.channelAvatar,
    required this.content,
    this.imageUrl,
    this.mediaUrlsJson,
    this.postType = 'Text',
    this.pollDataJson,
    this.locationName,
    this.privacy = 'Public',
    this.filterConfig = 'Original',
    this.originalLanguage = 'bn',
    required this.likesCount,
    required this.commentsCount,
    required this.sharesCount,
    this.viewsCount = 0,
    this.userReaction,
    this.isSaved = false,
    this.isVerified = false,
    required this.createdAt,
    this.translatedText,
  });

  final String id;
  final String? channelId;
  final String authorId;
  final String authorName;
  final String authorAvatar;
  final String? channelName;
  final String? channelHandle;
  final String? channelAvatar;
  final String content;
  final String? imageUrl;
  final String? mediaUrlsJson;
  final String postType;
  final String? pollDataJson;
  final String? locationName;
  final String privacy;
  final String filterConfig;
  final String originalLanguage;
  int likesCount;
  int commentsCount;
  int sharesCount;
  int viewsCount;
  String? userReaction;
  bool isSaved;
  final bool isVerified;
  final DateTime createdAt;
  String? translatedText;

  factory PostModel.fromJson(Map<String, dynamic> json) => PostModel(
    id: json['id']?.toString() ?? '',
    channelId: json['channelId']?.toString(),
    authorId: json['authorId']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? 'Creator',
    authorAvatar: _sanitizeAvatarUrl(json['authorAvatar']) ?? '',
    channelName: json['channelName']?.toString(),
    channelHandle: json['channelHandle']?.toString(),
    channelAvatar: _sanitizeAvatarUrl(json['channelAvatar']),
    content: json['content']?.toString() ?? '',
    imageUrl: json['imageUrl']?.toString(),
    mediaUrlsJson: json['mediaUrlsJson']?.toString(),
    postType: json['postType']?.toString() ?? 'Text',
    pollDataJson: json['pollDataJson']?.toString(),
    locationName: json['locationName']?.toString(),
    privacy: json['privacy']?.toString() ?? 'Public',
    filterConfig: json['filterConfig']?.toString() ?? 'Original',
    originalLanguage: json['originalLanguage']?.toString() ?? 'bn',
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
    sharesCount: (json['sharesCount'] as num?)?.toInt() ?? 0,
    viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
    userReaction: json['userReaction']?.toString(),
    isSaved: json['isSaved'] == true,
    isVerified: json['isVerified'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    translatedText: json['translatedText']?.toString(),
  );
}

class PostCommentModel {
  PostCommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    required this.authorAvatar,
    required this.content,
    required this.likesCount,
    this.repliesCount = 0,
    required this.createdAt,
    this.replies = const [],
  });

  final String id;
  final String postId;
  final String userId;
  final String authorName;
  final String authorAvatar;
  final String content;
  int likesCount;
  int repliesCount;
  final DateTime createdAt;
  final List<CommentReplyModel> replies;

  factory PostCommentModel.fromJson(Map<String, dynamic> json) => PostCommentModel(
    id: json['id']?.toString() ?? '',
    postId: json['postId']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? 'User',
    authorAvatar: json['authorAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=8',
    content: json['content']?.toString() ?? (json['commentText']?.toString() ?? ''),
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    repliesCount: (json['repliesCount'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    replies: (json['replies'] as List<dynamic>?)?.map((x) => CommentReplyModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
  );
}

class CommentReplyModel {
  CommentReplyModel({
    required this.id,
    required this.commentId,
    required this.userId,
    required this.authorName,
    required this.authorAvatar,
    required this.content,
    required this.likesCount,
    required this.createdAt,
  });

  final String id;
  final String commentId;
  final String userId;
  final String authorName;
  final String authorAvatar;
  final String content;
  int likesCount;
  final DateTime createdAt;

  factory CommentReplyModel.fromJson(Map<String, dynamic> json) => CommentReplyModel(
    id: json['id']?.toString() ?? '',
    commentId: json['commentId']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? 'User',
    authorAvatar: json['authorAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=5',
    content: json['content']?.toString() ?? '',
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class QuickVideoModel {
  QuickVideoModel({
    required this.id,
    required this.authorId,
    this.channelId,
    required this.authorName,
    required this.authorAvatar,
    this.channelName,
    this.channelHandle,
    required this.title,
    this.description,
    required this.category,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.duration,
    this.originalLanguage = 'bn',
    required this.viewsCount,
    required this.likesCount,
    required this.commentsCount,
    required this.sharesCount,
    this.isLiked = false,
    this.isSaved = false,
    this.isFollowing = false,
    this.isVerified = false,
    required this.createdAt,
  });

  final String id;
  final String authorId;
  final String? channelId;
  final String authorName;
  final String authorAvatar;
  final String? channelName;
  final String? channelHandle;
  final String title;
  final String? description;
  final String category;
  final String videoUrl;
  final String thumbnailUrl;
  final String duration;
  final String originalLanguage;
  int viewsCount;
  int likesCount;
  int commentsCount;
  int sharesCount;
  bool isLiked;
  bool isSaved;
  bool isFollowing;
  final bool isVerified;
  final DateTime createdAt;

  factory QuickVideoModel.fromJson(Map<String, dynamic> json) => QuickVideoModel(
    id: json['id']?.toString() ?? '',
    authorId: json['authorId']?.toString() ?? '',
    channelId: json['channelId']?.toString(),
    authorName: json['authorName']?.toString() ?? (json['author']?.toString() ?? 'Creator'),
    authorAvatar: _sanitizeAvatarUrl(json['authorAvatar'] ?? json['avatar']) ?? '',
    channelName: json['channelName']?.toString(),
    channelHandle: json['channelHandle']?.toString(),
    title: json['title']?.toString() ?? 'Quick Video',
    description: json['description']?.toString(),
    category: json['category']?.toString() ?? 'For You',
    videoUrl: json['videoUrl']?.toString() ?? '',
    thumbnailUrl: json['thumbnailUrl']?.toString() ?? (json['thumbnail']?.toString() ?? ''),
    duration: json['duration']?.toString() ?? '00:00',
    originalLanguage: json['originalLanguage']?.toString() ?? 'bn',
    viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
    sharesCount: (json['sharesCount'] as num?)?.toInt() ?? 0,
    isLiked: json['isLiked'] == true,
    isSaved: json['isSaved'] == true,
    isFollowing: json['isFollowing'] == true,
    isVerified: json['isVerified'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class FullVideoModel {
  FullVideoModel({
    required this.id,
    required this.authorId,
    this.channelId,
    required this.authorName,
    required this.authorAvatar,
    this.channelName,
    this.channelHandle,
    required this.title,
    this.description,
    required this.category,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.duration,
    this.privacy = 'Public',
    this.originalLanguage = 'bn',
    this.qualityLevelsJson,
    this.captionsJson,
    required this.viewsCount,
    required this.likesCount,
    required this.commentsCount,
    required this.sharesCount,
    this.isLiked = false,
    this.isSaved = false,
    this.isSubscribed = false,
    required this.createdAt,
    this.relatedVideos = const [],
    this.seriesName,
    this.episodeNumber,
    this.episodeLabel,
    this.allowComments = true,
    this.allowDuet = true,
    this.tags = const [],
  });

  final String id;
  final String authorId;
  final String? channelId;
  final String authorName;
  final String authorAvatar;
  final String? channelName;
  final String? channelHandle;
  final String title;
  final String? description;
  final String category;
  final String videoUrl;
  final String thumbnailUrl;
  final String duration;
  final String privacy;
  final String originalLanguage;
  final String? qualityLevelsJson;
  final String? captionsJson;
  int viewsCount;
  int likesCount;
  int commentsCount;
  int sharesCount;
  bool isLiked;
  bool isSaved;
  bool isSubscribed;
  final DateTime createdAt;
  final List<FullVideoModel> relatedVideos;
  final String? seriesName;
  final int? episodeNumber;
  final String? episodeLabel;
  final bool allowComments;
  final bool allowDuet;
  final List<String> tags;

  factory FullVideoModel.fromJson(Map<String, dynamic> json) => FullVideoModel(
    id: json['id']?.toString() ?? '',
    authorId: json['authorId']?.toString() ?? '',
    channelId: json['channelId']?.toString(),
    authorName: json['authorName']?.toString() ?? (json['author']?.toString() ?? 'Creator'),
    authorAvatar: json['authorAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=3',
    channelName: json['channelName']?.toString() ?? 'Channel',
    channelHandle: json['channelHandle']?.toString() ?? '@channel',
    title: json['title']?.toString() ?? 'Full Video',
    description: json['description']?.toString(),
    category: json['category']?.toString() ?? 'General',
    videoUrl: json['videoUrl']?.toString() ?? '',
    thumbnailUrl: json['thumbnailUrl']?.toString() ?? (json['thumbnail']?.toString() ?? ''),
    duration: json['duration']?.toString() ?? '00:00',
    privacy: json['privacy']?.toString() ?? 'Public',
    originalLanguage: json['originalLanguage']?.toString() ?? 'bn',
    qualityLevelsJson: json['qualityLevelsJson']?.toString(),
    captionsJson: json['captionsJson']?.toString(),
    viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
    sharesCount: (json['sharesCount'] as num?)?.toInt() ?? 0,
    isLiked: json['isLiked'] == true,
    isSaved: json['isSaved'] == true,
    isSubscribed: json['isSubscribed'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    relatedVideos: (json['relatedVideos'] as List<dynamic>?)?.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    seriesName: json['seriesName']?.toString(),
    episodeNumber: (json['episodeNumber'] as num?)?.toInt(),
    episodeLabel: json['episodeLabel']?.toString(),
    allowComments: json['allowComments'] != false,
    allowDuet: json['allowDuet'] != false,
    tags: (json['tags'] as List<dynamic>?)?.map((x) => x.toString()).toList() ?? [],
  );
}

class LiveStreamModel {
  LiveStreamModel({
    required this.id,
    this.channelId,
    required this.hostUserId,
    required this.hostName,
    required this.hostAvatar,
    this.channelName,
    this.channelAvatar,
    this.channelSubscribers = 0,
    required this.title,
    this.description,
    required this.category,
    this.thumbnailUrl,
    required this.streamKey,
    required this.status,
    this.visibility = 'Public',
    this.speakingLanguage = 'bn-BD',
    this.translatedLanguagesJson,
    this.enableChat = true,
    this.allowComments = true,
    this.saveReplay = true,
    this.replayVideoUrl,
    required this.viewersCount,
    this.likesCount = 0,
    required this.startedAt,
    this.endedAt,
  });

  final String id;
  final String? channelId;
  final String hostUserId;
  final String hostName;
  final String hostAvatar;
  final String? channelName;
  final String? channelAvatar;
  final int channelSubscribers;
  final String title;
  final String? description;
  final String category;
  final String? thumbnailUrl;
  final String streamKey;
  final String status;
  final String visibility;
  final String speakingLanguage;
  final String? translatedLanguagesJson;
  final bool enableChat;
  final bool allowComments;
  final bool saveReplay;
  final String? replayVideoUrl;
  int viewersCount;
  int likesCount;
  final DateTime startedAt;
  final DateTime? endedAt;

  factory LiveStreamModel.fromJson(Map<String, dynamic> json) => LiveStreamModel(
    id: json['id']?.toString() ?? '',
    channelId: json['channelId']?.toString(),
    hostUserId: json['hostUserId']?.toString() ?? '',
    hostName: json['hostName']?.toString() ?? 'Host',
    hostAvatar: json['hostAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=8',
    channelName: json['channelName']?.toString(),
    channelAvatar: json['channelAvatar']?.toString(),
    channelSubscribers: (json['channelSubscribers'] as num?)?.toInt() ?? 0,
    title: json['title']?.toString() ?? '',
    description: json['description']?.toString(),
    category: json['category']?.toString() ?? 'General',
    thumbnailUrl: json['thumbnailUrl']?.toString() ?? 'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=800&q=80',
    streamKey: json['streamKey']?.toString() ?? '',
    status: json['status']?.toString() ?? 'Live',
    visibility: json['visibility']?.toString() ?? 'Public',
    speakingLanguage: json['speakingLanguage']?.toString() ?? 'bn-BD',
    translatedLanguagesJson: json['translatedLanguagesJson']?.toString(),
    enableChat: json['enableChat'] != false,
    allowComments: json['allowComments'] != false,
    saveReplay: json['saveReplay'] != false,
    replayVideoUrl: json['replayVideoUrl']?.toString(),
    viewersCount: (json['viewersCount'] as num?)?.toInt() ?? 1,
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ?? DateTime.now(),
    endedAt: json['endedAt'] != null ? DateTime.tryParse(json['endedAt'].toString()) : null,
  );
}

class LiveChatMessageModel {
  LiveChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderAvatar,
    required this.message,
    required this.sentAt,
    this.isPinned = false,
  });

  final String id;
  final String senderId;
  final String senderName;
  final String senderAvatar;
  final String message;
  final DateTime sentAt;
  bool isPinned;

  factory LiveChatMessageModel.fromJson(Map<String, dynamic> json) => LiveChatMessageModel(
    id: json['id']?.toString() ?? '',
    senderId: json['senderId']?.toString() ?? '',
    senderName: json['senderName']?.toString() ?? 'Viewer',
    senderAvatar: json['senderAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=8',
    message: json['message']?.toString() ?? '',
    sentAt: DateTime.tryParse(json['sentAt']?.toString() ?? '') ?? DateTime.now(),
    isPinned: json['isPinned'] == true,
  );
}

class PlaylistModel {
  PlaylistModel({
    required this.id,
    required this.userId,
    this.channelId,
    required this.name,
    this.description,
    this.visibility = 'Public',
    required this.videoCount,
    this.coverThumbnailUrl,
    required this.createdAt,
    this.items = const [],
  });

  final String id;
  final String userId;
  final String? channelId;
  final String name;
  final String? description;
  final String visibility;
  final int videoCount;
  final String? coverThumbnailUrl;
  final DateTime createdAt;
  final List<PlaylistItemModel> items;

  factory PlaylistModel.fromJson(Map<String, dynamic> json) => PlaylistModel(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    channelId: json['channelId']?.toString(),
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString(),
    visibility: json['visibility']?.toString() ?? 'Public',
    videoCount: (json['videoCount'] as num?)?.toInt() ?? 0,
    coverThumbnailUrl: json['coverThumbnailUrl']?.toString(),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    items: (json['items'] as List<dynamic>?)?.map((x) => PlaylistItemModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
  );
}

class PlaylistItemModel {
  PlaylistItemModel({
    required this.id,
    required this.videoId,
    required this.title,
    required this.thumbnailUrl,
    required this.duration,
    required this.authorName,
    required this.position,
    required this.addedAt,
  });

  final String id;
  final String videoId;
  final String title;
  final String thumbnailUrl;
  final String duration;
  final String authorName;
  final int position;
  final DateTime addedAt;

  factory PlaylistItemModel.fromJson(Map<String, dynamic> json) => PlaylistItemModel(
    id: json['id']?.toString() ?? '',
    videoId: json['videoId']?.toString() ?? '',
    title: json['title']?.toString() ?? 'Video',
    thumbnailUrl: json['thumbnailUrl']?.toString() ?? 'https://i.pravatar.cc/150',
    duration: json['duration']?.toString() ?? '00:00',
    authorName: json['authorName']?.toString() ?? 'Creator',
    position: (json['position'] as num?)?.toInt() ?? 0,
    addedAt: DateTime.tryParse(json['addedAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class WatchHistoryItemModel {
  WatchHistoryItemModel({
    required this.id,
    required this.videoId,
    required this.title,
    required this.thumbnailUrl,
    required this.duration,
    required this.authorName,
    required this.startPositionSeconds,
    required this.watchDurationSeconds,
    required this.completed,
    required this.lastWatchedAt,
  });

  final String id;
  final String videoId;
  final String title;
  final String thumbnailUrl;
  final String duration;
  final String authorName;
  final int startPositionSeconds;
  final int watchDurationSeconds;
  final bool completed;
  final DateTime lastWatchedAt;

  factory WatchHistoryItemModel.fromJson(Map<String, dynamic> json) => WatchHistoryItemModel(
    id: json['id']?.toString() ?? '',
    videoId: json['videoId']?.toString() ?? '',
    title: json['title']?.toString() ?? 'Video',
    thumbnailUrl: json['thumbnailUrl']?.toString() ?? 'https://i.pravatar.cc/150',
    duration: json['duration']?.toString() ?? '00:00',
    authorName: json['authorName']?.toString() ?? 'Creator',
    startPositionSeconds: (json['startPositionSeconds'] as num?)?.toInt() ?? 0,
    watchDurationSeconds: (json['watchDurationSeconds'] as num?)?.toInt() ?? 0,
    completed: json['completed'] == true,
    lastWatchedAt: DateTime.tryParse(json['lastWatchedAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class NotificationModel {
  NotificationModel({
    required this.id,
    required this.userId,
    this.actorUserId,
    this.actorName,
    this.actorAvatar,
    required this.type,
    required this.category,
    required this.title,
    required this.body,
    this.targetType,
    this.targetId,
    this.deepLinkUrl,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String? actorUserId;
  final String? actorName;
  final String? actorAvatar;
  final String type;
  final String category;
  final String title;
  final String body;
  final String? targetType;
  final String? targetId;
  final String? deepLinkUrl;
  bool isRead;
  final DateTime createdAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    actorUserId: json['actorUserId']?.toString(),
    actorName: json['actorName']?.toString(),
    actorAvatar: json['actorAvatar']?.toString() ?? 'https://i.pravatar.cc/150?img=3',
    type: json['type']?.toString() ?? 'Social',
    category: json['category']?.toString() ?? 'Social',
    title: json['title']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    targetType: json['targetType']?.toString(),
    targetId: json['targetId']?.toString(),
    deepLinkUrl: json['deepLinkUrl']?.toString(),
    isRead: json['isRead'] == true,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class DramaSeriesModel {
  DramaSeriesModel({
    required this.seriesName,
    required this.bannerUrl,
    required this.creatorName,
    this.creatorAvatar,
    required this.totalEpisodes,
    required this.episodes,
    this.relatedVideos = const [],
  });

  final String seriesName;
  final String bannerUrl;
  final String creatorName;
  final String? creatorAvatar;
  final int totalEpisodes;
  final List<FullVideoModel> episodes;
  final List<FullVideoModel> relatedVideos;

  factory DramaSeriesModel.fromJson(Map<String, dynamic> json) => DramaSeriesModel(
    seriesName: json['seriesName']?.toString() ?? 'Duniya Takaar Golam',
    bannerUrl: json['bannerUrl']?.toString() ?? 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80',
    creatorName: json['creatorName']?.toString() ?? 'Drama Hub',
    creatorAvatar: json['creatorAvatar']?.toString() ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
    totalEpisodes: (json['totalEpisodes'] as num?)?.toInt() ?? 10,
    episodes: (json['episodes'] as List<dynamic>?)?.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    relatedVideos: (json['relatedVideos'] as List<dynamic>?)?.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
  );
}

class SearchResultModel {
  SearchResultModel({
    this.people = const [],
    this.channels = const [],
    this.posts = const [],
    this.shorts = const [],
    this.videos = const [],
    this.liveStreams = const [],
    this.hashtags = const [],
    this.seriesResult,
  });

  final List<AppUser> people;
  final List<ChannelModel> channels;
  final List<PostModel> posts;
  final List<QuickVideoModel> shorts;
  final List<FullVideoModel> videos;
  final List<LiveStreamModel> liveStreams;
  final List<String> hashtags;
  final DramaSeriesModel? seriesResult;

  factory SearchResultModel.fromJson(Map<String, dynamic> json) => SearchResultModel(
    people: (json['people'] as List<dynamic>?)?.map((x) => AppUser.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    channels: (json['channels'] as List<dynamic>?)?.map((x) => ChannelModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    posts: (json['posts'] as List<dynamic>?)?.map((x) => PostModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    shorts: (json['shorts'] as List<dynamic>?)?.map((x) => QuickVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    videos: (json['videos'] as List<dynamic>?)?.map((x) => FullVideoModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    liveStreams: (json['liveStreams'] as List<dynamic>?)?.map((x) => LiveStreamModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
    hashtags: (json['hashtags'] as List<dynamic>?)?.map((x) => x.toString()).toList() ?? [],
    seriesResult: json['seriesResult'] != null && json['seriesResult'] is Map
        ? DramaSeriesModel.fromJson(Map<String, dynamic>.from(json['seriesResult'] as Map))
        : null,
  );
}

class CreatorAnalyticsModel {
  CreatorAnalyticsModel({
    required this.totalViews,
    required this.totalWatchTimeHours,
    required this.totalSubscribers,
    required this.totalFollowers,
    required this.totalLikes,
    required this.totalComments,
    required this.totalShares,
    required this.totalVideos,
    required this.totalShorts,
    required this.peakLiveViewers,
    required this.averageWatchDurationSeconds,
    this.dailyTrend = const [],
  });

  final int totalViews;
  final int totalWatchTimeHours;
  final int totalSubscribers;
  final int totalFollowers;
  final int totalLikes;
  final int totalComments;
  final int totalShares;
  final int totalVideos;
  final int totalShorts;
  final int peakLiveViewers;
  final double averageWatchDurationSeconds;
  final List<DailyTrendModel> dailyTrend;

  factory CreatorAnalyticsModel.fromJson(Map<String, dynamic> json) => CreatorAnalyticsModel(
    totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
    totalWatchTimeHours: (json['totalWatchTimeHours'] as num?)?.toInt() ?? 0,
    totalSubscribers: (json['totalSubscribers'] as num?)?.toInt() ?? 0,
    totalFollowers: (json['totalFollowers'] as num?)?.toInt() ?? 0,
    totalLikes: (json['totalLikes'] as num?)?.toInt() ?? 0,
    totalComments: (json['totalComments'] as num?)?.toInt() ?? 0,
    totalShares: (json['totalShares'] as num?)?.toInt() ?? 0,
    totalVideos: (json['totalVideos'] as num?)?.toInt() ?? 0,
    totalShorts: (json['totalShorts'] as num?)?.toInt() ?? 0,
    peakLiveViewers: (json['peakLiveViewers'] as num?)?.toInt() ?? 0,
    averageWatchDurationSeconds: (json['averageWatchDurationSeconds'] as num?)?.toDouble() ?? 0.0,
    dailyTrend: (json['dailyTrend'] as List<dynamic>?)?.map((x) => DailyTrendModel.fromJson(x as Map<String, dynamic>)).toList() ?? [],
  );
}

class DailyTrendModel {
  DailyTrendModel({
    required this.date,
    required this.views,
    required this.watchTimeMinutes,
    required this.subscribersGained,
  });

  final String date;
  final int views;
  final int watchTimeMinutes;
  final int subscribersGained;

  factory DailyTrendModel.fromJson(Map<String, dynamic> json) => DailyTrendModel(
    date: json['date']?.toString() ?? '',
    views: (json['views'] as num?)?.toInt() ?? 0,
    watchTimeMinutes: (json['watchTimeMinutes'] as num?)?.toInt() ?? 0,
    subscribersGained: (json['subscribersGained'] as num?)?.toInt() ?? 0,
  );
}

class LeaderboardEntryModel {
  final int rank;
  final String creatorId;
  final String name;
  final String avatarUrl;
  final int xp;
  final String country;
  final String countryCode;
  final String countryFlag;
  final String badge;
  final String subscribersCount;
  final String category;
  final bool isCurrentUser;
  final int rankChange;

  LeaderboardEntryModel({
    required this.rank,
    required this.creatorId,
    required this.name,
    required this.avatarUrl,
    required this.xp,
    required this.country,
    required this.countryCode,
    required this.countryFlag,
    required this.badge,
    required this.subscribersCount,
    required this.category,
    this.isCurrentUser = false,
    this.rankChange = 0,
  });

  factory LeaderboardEntryModel.fromJson(Map<String, dynamic> json) => LeaderboardEntryModel(
    rank: (json['rank'] as num?)?.toInt() ?? 0,
    creatorId: json['creatorId']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    avatarUrl: json['avatarUrl']?.toString() ?? 'https://i.pravatar.cc/150?img=11',
    xp: (json['xp'] as num?)?.toInt() ?? 0,
    country: json['country']?.toString() ?? '',
    countryCode: json['countryCode']?.toString() ?? '',
    countryFlag: json['countryFlag']?.toString() ?? '🌐',
    badge: json['badge']?.toString() ?? '⭐',
    subscribersCount: json['subscribersCount']?.toString() ?? '10K',
    category: json['category']?.toString() ?? 'General',
    isCurrentUser: json['isCurrentUser'] == true,
    rankChange: (json['rankChange'] as num?)?.toInt() ?? 0,
  );
}

class CountryTrendingTopicModel {
  final String tag;
  final String topicTitle;
  final String category;
  final String country;
  final String countryCode;
  final String countryFlag;
  final int postCount;
  final String formattedPostCount;
  final String trendBadge;
  final String summary;
  final bool isNationalIssue;

  CountryTrendingTopicModel({
    required this.tag,
    required this.topicTitle,
    required this.category,
    required this.country,
    required this.countryCode,
    required this.countryFlag,
    required this.postCount,
    required this.formattedPostCount,
    required this.trendBadge,
    required this.summary,
    this.isNationalIssue = false,
  });

  factory CountryTrendingTopicModel.fromJson(Map<String, dynamic> json) => CountryTrendingTopicModel(
    tag: json['tag']?.toString() ?? '',
    topicTitle: json['topicTitle']?.toString() ?? '',
    category: json['category']?.toString() ?? '',
    country: json['country']?.toString() ?? '',
    countryCode: json['countryCode']?.toString() ?? '',
    countryFlag: json['countryFlag']?.toString() ?? '🌐',
    postCount: (json['postCount'] as num?)?.toInt() ?? 0,
    formattedPostCount: json['formattedPostCount']?.toString() ?? '',
    trendBadge: json['trendBadge']?.toString() ?? '🔥 Trending',
    summary: json['summary']?.toString() ?? '',
    isNationalIssue: json['isNationalIssue'] == true,
  );
}

class CreatorHubDashboardModel {
  final String country;
  final String countryCode;
  final String countryFlag;
  final int userCountryRank;
  final int userGlobalRank;
  final int userXp;
  final String rankWeeklyChange;
  final List<LeaderboardEntryModel> countryLeaderboard;
  final List<LeaderboardEntryModel> globalLeaderboard;
  final List<CountryTrendingTopicModel> countryTrendingTopics;
  final List<String> availableCountries;

  CreatorHubDashboardModel({
    required this.country,
    required this.countryCode,
    required this.countryFlag,
    required this.userCountryRank,
    required this.userGlobalRank,
    required this.userXp,
    required this.rankWeeklyChange,
    this.countryLeaderboard = const [],
    this.globalLeaderboard = const [],
    this.countryTrendingTopics = const [],
    this.availableCountries = const [],
  });

  factory CreatorHubDashboardModel.fromJson(Map<String, dynamic> json) => CreatorHubDashboardModel(
    country: json['country']?.toString() ?? 'Bangladesh',
    countryCode: json['countryCode']?.toString() ?? 'BD',
    countryFlag: json['countryFlag']?.toString() ?? '🇧🇩',
    userCountryRank: (json['userCountryRank'] as num?)?.toInt() ?? 428,
    userGlobalRank: (json['userGlobalRank'] as num?)?.toInt() ?? 2846,
    userXp: (json['userXp'] as num?)?.toInt() ?? 8240,
    rankWeeklyChange: json['rankWeeklyChange']?.toString() ?? '+12 this week',
    countryLeaderboard: (json['countryLeaderboard'] as List<dynamic>?)
            ?.map((x) => LeaderboardEntryModel.fromJson(x as Map<String, dynamic>))
            .toList() ??
        [],
    globalLeaderboard: (json['globalLeaderboard'] as List<dynamic>?)
            ?.map((x) => LeaderboardEntryModel.fromJson(x as Map<String, dynamic>))
            .toList() ??
        [],
    countryTrendingTopics: (json['countryTrendingTopics'] as List<dynamic>?)
            ?.map((x) => CountryTrendingTopicModel.fromJson(x as Map<String, dynamic>))
            .toList() ??
        [],
    availableCountries: (json['availableCountries'] as List<dynamic>?)
            ?.map((x) => x.toString())
            .toList() ??
        [],
  );
}

class RoomModel {
  RoomModel({
    required this.id,
    required this.name,
    required this.roomType,
    required this.participantsCount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String roomType;
  final int participantsCount;
  final String status;
  final DateTime createdAt;

  factory RoomModel.fromJson(Map<String, dynamic> json) => RoomModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Unnamed Room',
    roomType: json['roomType']?.toString() ?? 'Voice',
    participantsCount: (json['participantsCount'] as num?)?.toInt() ?? 1,
    status: json['status']?.toString() ?? 'Active',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class SpaceModel {
  SpaceModel({
    required this.id,
    required this.name,
    required this.code,
    required this.category,
    required this.membersCount,
    required this.activeNowCount,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String code;
  final String category;
  final int membersCount;
  final int activeNowCount;
  final DateTime createdAt;

  factory SpaceModel.fromJson(Map<String, dynamic> json) => SpaceModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Unnamed Space',
    code: json['code']?.toString() ?? '',
    category: json['category']?.toString() ?? 'General',
    membersCount: (json['membersCount'] as num?)?.toInt() ?? 1,
    activeNowCount: (json['activeNowCount'] as num?)?.toInt() ?? 1,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
  );
}

class DashboardSummaryModel {
  DashboardSummaryModel({
    required this.activeUsersCount,
    required this.activeRoomsCount,
    required this.totalSpacesCount,
    required this.recentUsers,
  });

  final int activeUsersCount;
  final int activeRoomsCount;
  final int totalSpacesCount;
  final List<AppUser> recentUsers;

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) => DashboardSummaryModel(
    activeUsersCount: ((json['activeUsersCount'] ?? json['totalActiveUsers']) as num?)?.toInt() ?? 0,
    activeRoomsCount: (json['activeRoomsCount'] as num?)?.toInt() ?? 0,
    totalSpacesCount: (json['totalSpacesCount'] as num?)?.toInt() ?? 0,
    recentUsers: ((json['recentUsers'] ?? json['activeUsers']) as List<dynamic>?)
            ?.map((x) => AppUser.fromJson(x as Map<String, dynamic>))
            .toList() ??
        [],
  );
}

class VideoCommentModel {
  VideoCommentModel({
    required this.id,
    required this.commentText,
    required this.createdAt,
    this.userId = '',
    this.userName = 'User',
    this.userAvatar,
    this.parentCommentId,
    this.likesCount = 0,
    this.replies = const [],
  });

  final String id;
  final String commentText;
  final DateTime createdAt;
  final String userId;
  final String userName;
  final String? userAvatar;
  final String? parentCommentId;
  final int likesCount;
  final List<VideoCommentModel> replies;

  factory VideoCommentModel.fromJson(Map<String, dynamic> json) => VideoCommentModel(
    id: json['id']?.toString() ?? '',
    commentText: json['commentText']?.toString() ?? '',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    userId: json['userId']?.toString() ?? '',
    userName: json['userName']?.toString() ?? json['authorName']?.toString() ?? 'User',
    userAvatar: _sanitizeAvatarUrl(json['userAvatar'] ?? json['authorAvatar']),
    parentCommentId: json['parentCommentId']?.toString(),
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    replies: (json['replies'] as List<dynamic>?)
            ?.map((r) => VideoCommentModel.fromJson(r as Map<String, dynamic>))
            .toList() ??
        const [],
  );
}

class VideoResolutionModel {
  VideoResolutionModel({
    required this.quality,
    required this.url,
    required this.bitrateKbps,
    required this.resolution,
  });

  final String quality;
  final String url;
  final int bitrateKbps;
  final String resolution;

  factory VideoResolutionModel.fromJson(Map<String, dynamic> json) => VideoResolutionModel(
    quality: json['quality']?.toString() ?? '1080p',
    url: json['url']?.toString() ?? '',
    bitrateKbps: (json['bitrateKbps'] as num?)?.toInt() ?? 2500,
    resolution: json['resolution']?.toString() ?? '1920x1080',
  );
}

class CameraFilterPreset {
  CameraFilterPreset({
    required this.id,
    required this.name,
    required this.category,
    required this.matrixConfigJson,
    this.description = '',
  });

  final String id;
  final String name;
  final String category;
  final String matrixConfigJson;
  final String description;

  factory CameraFilterPreset.fromJson(Map<String, dynamic> json) => CameraFilterPreset(
    id: json['id']?.toString() ?? 'original',
    name: json['name']?.toString() ?? 'Original',
    category: json['category']?.toString() ?? 'Basic',
    matrixConfigJson: json['matrixConfigJson']?.toString() ?? 'identity',
    description: json['description']?.toString() ?? '',
  );
}

class ExchangeWalletModel {
  ExchangeWalletModel({
    required this.id,
    required this.userId,
    required this.exchangeId,
    required this.totalBalance,
    required this.availableBalance,
    required this.pendingBalance,
    required this.rewardBalance,
    required this.lifetimeEarnings,
    this.currency = 'USD',
    this.verificationLevel = 'Level 2',
    this.isActive = true,
  });

  final String id;
  final String userId;
  final String exchangeId;
  final double totalBalance;
  final double availableBalance;
  final double pendingBalance;
  final double rewardBalance;
  final double lifetimeEarnings;
  final String currency;
  final String verificationLevel;
  final bool isActive;

  factory ExchangeWalletModel.fromJson(Map<String, dynamic> json) => ExchangeWalletModel(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    exchangeId: json['exchangeId']?.toString() ?? '',
    totalBalance: (json['totalBalance'] as num?)?.toDouble() ?? 0.0,
    availableBalance: (json['availableBalance'] as num?)?.toDouble() ?? 0.0,
    pendingBalance: (json['pendingBalance'] as num?)?.toDouble() ?? 0.0,
    rewardBalance: (json['rewardBalance'] as num?)?.toDouble() ?? 0.0,
    lifetimeEarnings: (json['lifetimeEarnings'] as num?)?.toDouble() ?? 0.0,
    currency: json['currency']?.toString() ?? 'USD',
    verificationLevel: json['verificationLevel']?.toString() ?? 'Unverified',
    isActive: json['isActive'] == true || json['isActive'] == 1,
  );
}

class ExchangeAgentModel {
  ExchangeAgentModel({
    required this.id,
    required this.agentCode,
    required this.displayName,
    this.countryCode = 'BD',
    this.currency = 'BDT',
    this.tier = 'Standard',
    this.rating = 0.0,
    this.reviewCount = 0,
    this.totalOrders = 0,
    this.successRate = 0.0,
    this.avgResponseTime = '—',
    this.availableLiquidityBdt = 0.0,
    this.supportedMethods = const [],
    this.minTradeLimitBdt = 0.0,
    this.maxTradeLimitBdt = 0.0,
    this.pricePerUsdtBdt = 0.0,
    this.isOnline = false,
  });

  final String id;
  final String agentCode;
  final String displayName;
  final String countryCode;
  final String currency;
  final String tier;
  final double rating;
  final int reviewCount;
  final int totalOrders;
  final double successRate;
  final String avgResponseTime;
  final double availableLiquidityBdt;
  final List<String> supportedMethods;
  final double minTradeLimitBdt;
  final double maxTradeLimitBdt;
  final double pricePerUsdtBdt;
  final bool isOnline;

  factory ExchangeAgentModel.fromJson(Map<String, dynamic> json) => ExchangeAgentModel(
    id: json['id']?.toString() ?? '',
    agentCode: json['agentCode']?.toString() ?? '',
    displayName: json['displayName']?.toString() ?? '',
    countryCode: json['countryCode']?.toString() ?? 'BD',
    currency: json['currency']?.toString() ?? 'BDT',
    tier: json['tier']?.toString() ?? 'Standard',
    rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
    successRate: (json['successRate'] as num?)?.toDouble() ?? 0.0,
    avgResponseTime: json['avgResponseTime']?.toString() ?? '—',
    availableLiquidityBdt: (json['availableLiquidityBdt'] as num?)?.toDouble() ?? 0.0,
    supportedMethods: (json['supportedMethods'] as List<dynamic>?)?.map((x) => x.toString()).toList() ?? const [],
    minTradeLimitBdt: (json['minTradeLimitBdt'] as num?)?.toDouble() ?? 0.0,
    maxTradeLimitBdt: (json['maxTradeLimitBdt'] as num?)?.toDouble() ?? 0.0,
    pricePerUsdtBdt: (json['pricePerUsdtBdt'] as num?)?.toDouble() ?? 0.0,
    isOnline: json['isOnline'] == true || json['isOnline'] == 1,
  );
}

class FeePreviewModel {
  FeePreviewModel({
    required this.amountUsd,
    required this.ratePerUsd,
    required this.grossAmountBdt,
    required this.companyFeeBdt,
    required this.agentFeeBdt,
    required this.totalFeesBdt,
    required this.netPayoutBdt,
    this.currency = 'BDT',
  });

  final double amountUsd;
  final double ratePerUsd;
  final double grossAmountBdt;
  final double companyFeeBdt;
  final double agentFeeBdt;
  final double totalFeesBdt;
  final double netPayoutBdt;
  final String currency;

  factory FeePreviewModel.fromJson(Map<String, dynamic> json) => FeePreviewModel(
    amountUsd: (json['amountUSD'] as num?)?.toDouble() ?? 0.0,
    ratePerUsd: (json['ratePerUSD'] as num?)?.toDouble() ?? 0.0,
    grossAmountBdt: (json['grossAmountBDT'] as num?)?.toDouble() ?? 0.0,
    companyFeeBdt: (json['companyFeeBDT'] as num?)?.toDouble() ?? 0.0,
    agentFeeBdt: (json['agentFeeBDT'] as num?)?.toDouble() ?? 0.0,
    totalFeesBdt: (json['totalFeesBDT'] as num?)?.toDouble() ?? 0.0,
    netPayoutBdt: (json['netPayoutBDT'] as num?)?.toDouble() ?? 0.0,
    currency: json['currency']?.toString() ?? 'BDT',
  );
}

class EscrowOrderModel {
  EscrowOrderModel({
    required this.orderId,
    required this.creatorExchangeId,
    required this.agentCode,
    required this.orderType,
    required this.amountUsd,
    required this.exchangeRate,
    required this.grossAmountBdt,
    required this.companyFeeBdt,
    required this.agentFeeBdt,
    required this.totalFeesBdt,
    required this.netPayoutBdt,
    required this.paymentMethod,
    required this.recipientAccountNo,
    this.agentTrxId,
    required this.status,
    required this.escrowLockedAt,
    this.agentSentAt,
    this.completedAt,
  });

  final String orderId;
  final String creatorExchangeId;
  final String agentCode;
  final String orderType;
  final double amountUsd;
  final double exchangeRate;
  final double grossAmountBdt;
  final double companyFeeBdt;
  final double agentFeeBdt;
  final double totalFeesBdt;
  final double netPayoutBdt;
  final String paymentMethod;
  final String recipientAccountNo;
  final String? agentTrxId;
  final String status;
  final String escrowLockedAt;
  final String? agentSentAt;
  final String? completedAt;

  factory EscrowOrderModel.fromJson(Map<String, dynamic> json) => EscrowOrderModel(
    orderId: json['orderId']?.toString() ?? '',
    creatorExchangeId: json['creatorExchangeId']?.toString() ?? '',
    agentCode: json['agentCode']?.toString() ?? '',
    orderType: json['orderType']?.toString() ?? 'Withdraw',
    amountUsd: (json['amountUSD'] as num?)?.toDouble() ?? 0.0,
    exchangeRate: (json['exchangeRate'] as num?)?.toDouble() ?? 0.0,
    grossAmountBdt: (json['grossAmountBDT'] as num?)?.toDouble() ?? 0.0,
    companyFeeBdt: (json['companyFeeBDT'] as num?)?.toDouble() ?? 0.0,
    agentFeeBdt: (json['agentFeeBDT'] as num?)?.toDouble() ?? 0.0,
    totalFeesBdt: (json['totalFeesBDT'] as num?)?.toDouble() ?? 0.0,
    netPayoutBdt: (json['netPayoutBDT'] as num?)?.toDouble() ?? 0.0,
    paymentMethod: json['paymentMethod']?.toString() ?? 'bKash',
    recipientAccountNo: json['recipientAccountNo']?.toString() ?? '',
    agentTrxId: json['agentTrxId']?.toString(),
    status: json['status']?.toString() ?? 'EscrowLocked',
    escrowLockedAt: json['escrowLockedAt']?.toString() ?? '',
    agentSentAt: json['agentSentAt']?.toString(),
    completedAt: json['completedAt']?.toString(),
  );
}

class AdminExchangeDashboardModel {
  AdminExchangeDashboardModel({
    required this.totalTransactions,
    required this.totalVolumeUsd,
    required this.totalFeesEarnedBdt,
    required this.activeAgentsCount,
    required this.companyProcessingFeePercent,
    required this.agentFeeFixedBdt,
    required this.exchangeRateMarginPercent,
    required this.autoRateUpdate,
    required this.rateSource,
    required this.suspiciousActivityCount,
    required this.blockedAccountsCount,
    required this.riskLevel,
  });

  final int totalTransactions;
  final double totalVolumeUsd;
  final double totalFeesEarnedBdt;
  final int activeAgentsCount;
  final double companyProcessingFeePercent;
  final double agentFeeFixedBdt;
  final double exchangeRateMarginPercent;
  final bool autoRateUpdate;
  final String rateSource;
  final int suspiciousActivityCount;
  final int blockedAccountsCount;
  final String riskLevel;

  factory AdminExchangeDashboardModel.fromJson(Map<String, dynamic> json) => AdminExchangeDashboardModel(
    totalTransactions: (json['totalTransactions'] as num?)?.toInt() ?? 0,
    totalVolumeUsd: (json['totalVolumeUSD'] as num?)?.toDouble() ?? 0.0,
    totalFeesEarnedBdt: (json['totalFeesEarnedBDT'] as num?)?.toDouble() ?? 0.0,
    activeAgentsCount: (json['activeAgentsCount'] as num?)?.toInt() ?? 0,
    companyProcessingFeePercent: (json['companyProcessingFeePercent'] as num?)?.toDouble() ?? 0.0,
    agentFeeFixedBdt: (json['agentFeeFixedBDT'] as num?)?.toDouble() ?? 0.0,
    exchangeRateMarginPercent: (json['exchangeRateMarginPercent'] as num?)?.toDouble() ?? 0.0,
    autoRateUpdate: json['autoRateUpdate'] == true,
    rateSource: json['rateSource']?.toString() ?? 'Real-time Market',
    suspiciousActivityCount: (json['suspiciousActivityCount'] as num?)?.toInt() ?? 0,
    blockedAccountsCount: (json['blockedAccountsCount'] as num?)?.toInt() ?? 0,
    riskLevel: json['riskLevel']?.toString() ?? 'Optimal',
  );
}

class EscrowOrderMessageModel {
  EscrowOrderMessageModel({
    required this.id,
    required this.orderId,
    required this.senderType,
    required this.senderName,
    required this.message,
    this.attachmentUrl,
    required this.sentAt,
  });

  final String id;
  final String orderId;
  final String senderType;
  final String senderName;
  final String message;
  final String? attachmentUrl;
  final String sentAt;

  factory EscrowOrderMessageModel.fromJson(Map<String, dynamic> json) => EscrowOrderMessageModel(
    id: json['id']?.toString() ?? '',
    orderId: json['orderId']?.toString() ?? '',
    senderType: json['senderType']?.toString() ?? 'Me',
    senderName: json['senderName']?.toString() ?? 'User',
    message: json['message']?.toString() ?? '',
    attachmentUrl: json['attachmentUrl']?.toString(),
    sentAt: json['sentAt']?.toString() ?? '',
  );
}

class StoryItemModel {
  StoryItemModel({
    required this.id,
    required this.authorId,
    required this.authorName,
    this.authorAvatar,
    required this.mediaUrl,
    required this.mediaType,
    this.musicTitle,
    this.musicArtist,
    this.caption,
    required this.durationSeconds,
    required this.viewsCount,
    this.likesCount = 0,
    this.isLiked = false,
    this.repliesCount = 0,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final String mediaUrl;
  final String mediaType;
  final String? musicTitle;
  final String? musicArtist;
  final String? caption;
  final int durationSeconds;
  final int viewsCount;
  final int likesCount;
  final bool isLiked;
  final int repliesCount;
  final DateTime createdAt;
  final DateTime expiresAt;

  factory StoryItemModel.fromJson(Map<String, dynamic> json) => StoryItemModel(
    id: json['id']?.toString() ?? '',
    authorId: json['authorId']?.toString() ?? '',
    authorName: json['authorName']?.toString() ?? 'Creator',
    authorAvatar: _sanitizeAvatarUrl(json['authorAvatar']),
    mediaUrl: json['mediaUrl']?.toString() ?? '',
    mediaType: json['mediaType']?.toString() ?? 'image',
    musicTitle: json['musicTitle']?.toString(),
    musicArtist: json['musicArtist']?.toString(),
    caption: json['caption']?.toString(),
    durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 5,
    viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
    likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
    isLiked: json['isLiked'] == true,
    repliesCount: (json['repliesCount'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ?? DateTime.now().add(const Duration(hours: 24)),
  );
}

class UserNoteModel {
  UserNoteModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.noteText,
    this.emojiTag,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String userId;
  final String userName;
  final String? userAvatar;
  final String noteText;
  final String? emojiTag;
  final DateTime createdAt;
  final DateTime expiresAt;

  factory UserNoteModel.fromJson(Map<String, dynamic> json) => UserNoteModel(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    userName: json['userName']?.toString() ?? 'User',
    userAvatar: json['userAvatar']?.toString(),
    noteText: json['noteText']?.toString() ?? '',
    emojiTag: json['emojiTag']?.toString(),
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ?? DateTime.now().add(const Duration(hours: 24)),
  );
}


