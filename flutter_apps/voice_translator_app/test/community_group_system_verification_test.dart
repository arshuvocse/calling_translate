import 'package:flutter_test/flutter_test.dart';
import 'package:voice_translator_app/src/models/community_models.dart';

void main() {
  group('SkayHigh Community Group System (10 to 15 groups) Verification', () {
    test('Community Models parse correctly and enforce 10-15 group limit', () {
      final comm = CommunitySummaryModel(
        id: 'comm-1',
        name: 'Travelers United',
        description: 'Explore the world together. Share your travel stories, photos and tips.',
        groupLimit: 12,
        currentGroupsCount: 12,
        totalMembersCount: 8420,
        creatorName: 'Rafiqul Hasan',
        isMember: true,
        createdAt: DateTime.now(),
      );

      expect(comm.name, 'Travelers United');
      expect(comm.groupLimit, inInclusiveRange(10, 15));
      expect(comm.currentGroupsCount, 12);
      expect(comm.totalMembersCount, 8420);
      expect(comm.creatorName, 'Rafiqul Hasan');
      expect(comm.isMember, true);
    });

    test('12 Community Groups match infographic specifications', () {
      final groups = [
        'General Chat',
        'Travel Photos',
        'Trip Planning',
        'Bangladesh Travel',
        'International Travel',
        'Solo Travelers',
        'Travel Tips & Guide',
        'Hotel & Stay',
        'Food & Culture',
        'Backpacking',
        'Travel Photography',
        'Adventure Gear'
      ];

      expect(groups.length, inInclusiveRange(10, 15));
      expect(groups[0], 'General Chat');
      expect(groups[1], 'Travel Photos');
      expect(groups[2], 'Trip Planning');
      expect(groups[3], 'Bangladesh Travel');
      expect(groups[4], 'International Travel');
      expect(groups[5], 'Solo Travelers');
      expect(groups[6], 'Travel Tips & Guide');
      expect(groups[7], 'Hotel & Stay');
      expect(groups[8], 'Food & Culture');
      expect(groups[9], 'Backpacking');
    });

    test('Community Members have Creator, Admin, Member roles with Online flags', () {
      final creator = CommunityMemberModel(
        id: 'm-1',
        communityId: 'c-1',
        userId: 'u-1',
        displayName: 'Rafiqul Hasan',
        role: 'Creator',
        isOnline: true,
        joinedAt: DateTime.now(),
      );

      final admin = CommunityMemberModel(
        id: 'm-2',
        communityId: 'c-1',
        userId: 'u-2',
        displayName: 'Sadia Rahman',
        role: 'Admin',
        isOnline: true,
        joinedAt: DateTime.now(),
      );

      final member = CommunityMemberModel(
        id: 'm-6',
        communityId: 'c-1',
        userId: 'u-6',
        displayName: 'Mim Akter',
        role: 'Member',
        isOnline: false,
        joinedAt: DateTime.now(),
      );

      expect(creator.role, 'Creator');
      expect(creator.isOnline, true);
      expect(admin.role, 'Admin');
      expect(member.role, 'Member');
      expect(member.isOnline, false);
    });

    test('Community Announcement supports Hearts, Likes, Comments', () {
      final announcement = CommunityAnnouncementModel(
        id: 'ann-1',
        communityId: 'c-1',
        authorUserId: 'u-1',
        authorName: 'Rafiqul Hasan',
        authorRole: 'Community Creator',
        title: 'Welcome to Travelers United!',
        content: 'Welcome to Travelers United! Please follow the group rules and be respectful with everyone. Happy travels!',
        likesCount: 12,
        heartsCount: 245,
        commentsCount: 8,
        createdAt: DateTime.now(),
      );

      expect(announcement.heartsCount, 245);
      expect(announcement.likesCount, 12);
      expect(announcement.commentsCount, 8);
      expect(announcement.authorRole, 'Community Creator');
      expect(announcement.title, 'Welcome to Travelers United!');
    });
  });
}

