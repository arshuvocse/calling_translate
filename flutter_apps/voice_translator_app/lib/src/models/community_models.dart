class CommunitySummaryModel {
  final String id;
  final String name;
  final String? description;
  final String? coverImageUrl;
  final String? iconUrl;
  final int groupLimit; // 10 to 15
  final int currentGroupsCount;
  final int totalMembersCount;
  final String creatorName;
  final String? creatorAvatar;
  final bool isMember;
  final DateTime createdAt;

  CommunitySummaryModel({
    required this.id,
    required this.name,
    this.description,
    this.coverImageUrl,
    this.iconUrl,
    required this.groupLimit,
    required this.currentGroupsCount,
    required this.totalMembersCount,
    required this.creatorName,
    this.creatorAvatar,
    required this.isMember,
    required this.createdAt,
  });

  factory CommunitySummaryModel.fromJson(Map<String, dynamic> json) {
    return CommunitySummaryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      iconUrl: json['iconUrl']?.toString(),
      groupLimit: (json['groupLimit'] as num?)?.toInt() ?? 12,
      currentGroupsCount: (json['currentGroupsCount'] as num?)?.toInt() ?? 0,
      totalMembersCount: (json['totalMembersCount'] as num?)?.toInt() ?? 1,
      creatorName: json['creatorName']?.toString() ?? 'Rafiqul Hasan',
      creatorAvatar: json['creatorAvatar']?.toString(),
      isMember: json['isMember'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CommunityDetailModel {
  final String id;
  final String name;
  final String? description;
  final String? coverImageUrl;
  final String? iconUrl;
  final int groupLimit;
  final int currentGroupsCount;
  final int adminsCount;
  final int totalMembersCount;
  final String creatorName;
  final String? creatorAvatar;
  final bool isMember;
  final String userRole; // Creator, Admin, Moderator, Member, None
  final DateTime createdAt;

  CommunityDetailModel({
    required this.id,
    required this.name,
    this.description,
    this.coverImageUrl,
    this.iconUrl,
    required this.groupLimit,
    required this.currentGroupsCount,
    required this.adminsCount,
    required this.totalMembersCount,
    required this.creatorName,
    this.creatorAvatar,
    required this.isMember,
    required this.userRole,
    required this.createdAt,
  });

  factory CommunityDetailModel.fromJson(Map<String, dynamic> json) {
    return CommunityDetailModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      iconUrl: json['iconUrl']?.toString(),
      groupLimit: (json['groupLimit'] as num?)?.toInt() ?? 12,
      currentGroupsCount: (json['currentGroupsCount'] as num?)?.toInt() ?? 0,
      adminsCount: (json['adminsCount'] as num?)?.toInt() ?? 1,
      totalMembersCount: (json['totalMembersCount'] as num?)?.toInt() ?? 1,
      creatorName: json['creatorName']?.toString() ?? 'Rafiqul Hasan',
      creatorAvatar: json['creatorAvatar']?.toString(),
      isMember: json['isMember'] == true,
      userRole: json['userRole']?.toString() ?? 'Member',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CommunityGroupModel {
  final String id;
  final String communityId;
  final String groupName;
  final String? description;
  final String? iconUrl;
  final bool isPublic;
  final int orderIndex;
  final int membersCount;
  final DateTime createdAt;

  CommunityGroupModel({
    required this.id,
    required this.communityId,
    required this.groupName,
    this.description,
    this.iconUrl,
    required this.isPublic,
    required this.orderIndex,
    required this.membersCount,
    required this.createdAt,
  });

  factory CommunityGroupModel.fromJson(Map<String, dynamic> json) {
    return CommunityGroupModel(
      id: json['id']?.toString() ?? '',
      communityId: json['communityId']?.toString() ?? '',
      groupName: json['groupName']?.toString() ?? '',
      description: json['description']?.toString(),
      iconUrl: json['iconUrl']?.toString(),
      isPublic: json['isPublic'] == true,
      orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 1,
      membersCount: (json['membersCount'] as num?)?.toInt() ?? 100,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CommunityMemberModel {
  final String id;
  final String communityId;
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final String role; // Creator, Admin, Moderator, Member
  final bool isOnline;
  final DateTime joinedAt;

  CommunityMemberModel({
    required this.id,
    required this.communityId,
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.role,
    required this.isOnline,
    required this.joinedAt,
  });

  factory CommunityMemberModel.fromJson(Map<String, dynamic> json) {
    return CommunityMemberModel(
      id: json['id']?.toString() ?? '',
      communityId: json['communityId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? 'User',
      avatarUrl: json['avatarUrl']?.toString(),
      role: json['role']?.toString() ?? 'Member',
      isOnline: json['isOnline'] == true,
      joinedAt: json['joinedAt'] != null
          ? DateTime.tryParse(json['joinedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class CommunityAnnouncementModel {
  final String id;
  final String communityId;
  final String authorUserId;
  final String authorName;
  final String? authorAvatar;
  final String authorRole;
  final String? title;
  final String content;
  final String? imageUrl;
  final int likesCount;
  final int heartsCount;
  final int commentsCount;
  final DateTime createdAt;

  CommunityAnnouncementModel({
    required this.id,
    required this.communityId,
    required this.authorUserId,
    required this.authorName,
    this.authorAvatar,
    required this.authorRole,
    this.title,
    required this.content,
    this.imageUrl,
    required this.likesCount,
    required this.heartsCount,
    required this.commentsCount,
    required this.createdAt,
  });

  factory CommunityAnnouncementModel.fromJson(Map<String, dynamic> json) {
    return CommunityAnnouncementModel(
      id: json['id']?.toString() ?? '',
      communityId: json['communityId']?.toString() ?? '',
      authorUserId: json['authorUserId']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'Community Creator',
      authorAvatar: json['authorAvatar']?.toString(),
      authorRole: json['authorRole']?.toString() ?? 'Community Creator',
      title: json['title']?.toString(),
      content: json['content']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      heartsCount: (json['heartsCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

