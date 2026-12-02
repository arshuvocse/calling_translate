import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class UserProfileDetails {
  String name;
  String bio;
  String gender;
  String birthday;
  String relationshipStatus;
  String profileCategory;
  String work;
  String workNote;
  String education;
  String educationDegree;
  String phone;
  String email;
  String website;
  String currentAddress;
  String permanentAddress;
  String forumLive;
  String aboutMeStory;
  Map<String, String> socialLinks;
  String avatarUrl;
  String coverPhotoUrl;
  int subscribedCount;
  int subscribersCount;
  int friendsCount;

  UserProfileDetails({
    required this.name,
    this.bio = '',
    this.gender = 'Female',
    this.birthday = '',
    this.relationshipStatus = 'Single',
    this.profileCategory = 'Student',
    this.work = '',
    this.workNote = '',
    this.education = 'Dhaka University',
    this.educationDegree = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.currentAddress = '',
    this.permanentAddress = '',
    this.forumLive = '',
    this.aboutMeStory = '',
    Map<String, String>? socialLinks,
    this.avatarUrl = '',
    this.coverPhotoUrl = '',
    this.subscribedCount = 0,
    this.subscribersCount = 0,
    this.friendsCount = 0,
  }) : socialLinks = socialLinks ?? {
          'facebook': '',
          'instagram': '',
          'youtube': '',
          'twitter': '',
        };

  static const String _prefKeyPrefix = 'fb_profile_details_';

  static UserProfileDetails fromAuthUser(AuthUser? authUser) {
    if (authUser == null) {
      return UserProfileDetails(name: 'Member');
    }
    return UserProfileDetails(
      name: authUser.displayName.isNotEmpty ? authUser.displayName : 'Member',
      email: authUser.email,
      avatarUrl: authUser.avatarUrl ?? '',
    );
  }

  static UserProfileDetails fromAppUser(AppUser? user, {AuthUser? authUser}) {
    if (user == null) {
      return fromAuthUser(authUser);
    }

    Map<String, dynamic> extraData = {};
    if (user.skillsJson != null && user.skillsJson!.isNotEmpty) {
      try {
        final decoded = jsonDecode(user.skillsJson!);
        if (decoded is Map<String, dynamic>) {
          extraData = decoded;
        }
      } catch (_) {}
    }

    Map<String, String> links = {};
    if (user.socialLinksJson != null && user.socialLinksJson!.isNotEmpty) {
      try {
        final decoded = jsonDecode(user.socialLinksJson!);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            links[k.toString()] = v.toString();
          });
        }
      } catch (_) {}
    }

    return UserProfileDetails(
      name: user.displayName.isNotEmpty ? user.displayName : 'Member',
      bio: user.bio ?? '',
      gender: extraData['gender']?.toString() ?? '',
      birthday: extraData['birthday']?.toString() ?? '',
      relationshipStatus: extraData['relationshipStatus']?.toString() ?? '',
      profileCategory: user.profession?.isNotEmpty == true
          ? user.profession!
          : (extraData['profileCategory']?.toString() ?? ''),
      work: user.company?.isNotEmpty == true
          ? user.company!
          : (extraData['work']?.toString() ?? ''),
      workNote: extraData['workNote']?.toString() ?? '',
      education: extraData['education']?.toString() ?? '',
      educationDegree: extraData['educationDegree']?.toString() ?? '',
      phone: extraData['phone']?.toString() ?? '',
      email: user.email,
      website: user.websiteUrl ?? '',
      currentAddress: extraData['currentAddress']?.toString() ?? (user.country ?? ''),
      permanentAddress: extraData['permanentAddress']?.toString() ?? '',
      forumLive: extraData['forumLive']?.toString() ?? (user.country ?? ''),
      aboutMeStory: extraData['aboutMeStory']?.toString() ?? '',
      socialLinks: links.isNotEmpty ? links : null,
      avatarUrl: user.avatarUrl ?? '',
      coverPhotoUrl: user.coverPhotoUrl ?? '',
      subscribedCount: user.followingCount,
      subscribersCount: user.followersCount,
      friendsCount: user.friendsCount,
    );
  }

  Map<String, dynamic> toExtraDataJson() {
    return {
      'gender': gender,
      'birthday': birthday,
      'relationshipStatus': relationshipStatus,
      'profileCategory': profileCategory,
      'work': work,
      'workNote': workNote,
      'education': education,
      'educationDegree': educationDegree,
      'phone': phone,
      'currentAddress': currentAddress,
      'permanentAddress': permanentAddress,
      'forumLive': forumLive,
      'aboutMeStory': aboutMeStory,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'bio': bio,
      'gender': gender,
      'birthday': birthday,
      'relationshipStatus': relationshipStatus,
      'profileCategory': profileCategory,
      'work': work,
      'workNote': workNote,
      'education': education,
      'educationDegree': educationDegree,
      'phone': phone,
      'email': email,
      'website': website,
      'currentAddress': currentAddress,
      'permanentAddress': permanentAddress,
      'forumLive': forumLive,
      'aboutMeStory': aboutMeStory,
      'socialLinks': socialLinks,
      'avatarUrl': avatarUrl,
      'coverPhotoUrl': coverPhotoUrl,
      'subscribedCount': subscribedCount,
      'subscribersCount': subscribersCount,
      'friendsCount': friendsCount,
    };
  }

  Future<void> saveLocally(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefKeyPrefix$userId', jsonEncode(toJson()));
    } catch (_) {}
  }

  static Future<UserProfileDetails?> loadLocally(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString('$_prefKeyPrefix$userId');
      if (str != null) {
        final map = jsonDecode(str) as Map<String, dynamic>;
        return UserProfileDetails(
          name: map['name'] ?? 'Your Name',
          bio: map['bio'] ?? '',
          gender: map['gender'] ?? 'Female',
          birthday: map['birthday'] ?? '12 Jan 2000',
          relationshipStatus: map['relationshipStatus'] ?? 'Single',
          profileCategory: map['profileCategory'] ?? 'Student',
          work: map['work'] ?? 'Not working',
          workNote: map['workNote'] ?? '',
          education: map['education'] ?? 'Dhaka University',
          educationDegree: map['educationDegree'] ?? '',
          phone: map['phone'] ?? '',
          email: map['email'] ?? '',
          website: map['website'] ?? '',
          currentAddress: map['currentAddress'] ?? '',
          permanentAddress: map['permanentAddress'] ?? '',
          forumLive: map['forumLive'] ?? '',
          aboutMeStory: map['aboutMeStory'] ?? '',
          socialLinks: (map['socialLinks'] as Map?)?.map((k, v) => MapEntry(k.toString(), v.toString())),
          avatarUrl: map['avatarUrl'] ?? '',
          coverPhotoUrl: map['coverPhotoUrl'] ?? '',
          subscribedCount: (map['subscribedCount'] as num?)?.toInt() ?? 12500,
          subscribersCount: (map['subscribersCount'] as num?)?.toInt() ?? 1800,
          friendsCount: (map['friendsCount'] as num?)?.toInt() ?? 850,
        );
      }
    } catch (_) {}
    return null;
  }
}
