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
    this.bio = 'Big dreams • Kind heart • Always learning',
    this.gender = 'Female',
    this.birthday = '12 Jan 2000',
    this.relationshipStatus = 'Single',
    this.profileCategory = 'Student',
    this.work = 'Not working',
    this.workNote = 'But always open to new opportunities and learning experiences.',
    this.education = 'Dhaka University',
    this.educationDegree = 'Bachelor of Science in Computer Science (2020 - Present)',
    this.phone = '+880 1XXX XXXXX',
    this.email = 'youremail@example.com',
    this.website = 'www.yourwebsite.com',
    this.currentAddress = 'Mirpur 11, Dhaka, Bangladesh',
    this.permanentAddress = 'House 12, Road 8, Block A, Mirpur, Dhaka, Bangladesh',
    this.forumLive = 'Dhaka, Bangladesh',
    this.aboutMeStory = "I love to explore new things and meet new people. Let's create something beautiful together!",
    Map<String, String>? socialLinks,
    this.avatarUrl = 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
    this.coverPhotoUrl = 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
    this.subscribedCount = 12500,
    this.subscribersCount = 1800,
    this.friendsCount = 850,
  }) : socialLinks = socialLinks ?? {
          'facebook': 'facebook.com/yourname',
          'instagram': 'instagram.com/yourname',
          'youtube': 'youtube.com/@yourname',
          'tiktok': 'tiktok.com/@yourname',
          'linkedin': 'linkedin.com/in/yourname',
          'twitter': 'x.com/yourname',
          'pinterest': 'pinterest.com/yourname',
          'telegram': 't.me/yourname',
          'whatsapp': 'wa.me/yournumber',
          'website': 'www.yourwebsite.com',
        };

  static const String _prefKeyPrefix = 'fb_profile_details_';

  static UserProfileDetails fromAuthUser(AuthUser? authUser) {
    if (authUser == null) {
      return UserProfileDetails(name: 'Your Name');
    }
    return UserProfileDetails(
      name: authUser.displayName.isNotEmpty ? authUser.displayName : 'Your Name',
      email: authUser.email.isNotEmpty ? authUser.email : 'youremail@example.com',
      avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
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
      name: user.displayName.isNotEmpty ? user.displayName : 'Your Name',
      bio: (user.bio != null && user.bio!.isNotEmpty)
          ? user.bio!
          : 'Big dreams • Kind heart • Always learning',
      gender: extraData['gender']?.toString() ?? 'Female',
      birthday: extraData['birthday']?.toString() ?? '12 Jan 2000',
      relationshipStatus: extraData['relationshipStatus']?.toString() ?? 'Single',
      profileCategory: user.profession?.isNotEmpty == true
          ? user.profession!
          : (extraData['profileCategory']?.toString() ?? 'Student'),
      work: user.company?.isNotEmpty == true
          ? user.company!
          : (extraData['work']?.toString() ?? 'Not working'),
      workNote: extraData['workNote']?.toString() ??
          'But always open to new opportunities and learning experiences.',
      education: extraData['education']?.toString() ?? 'Dhaka University',
      educationDegree: extraData['educationDegree']?.toString() ??
          'Bachelor of Science in Computer Science (2020 - Present)',
      phone: extraData['phone']?.toString() ?? '+880 1XXX XXXXX',
      email: user.email.isNotEmpty ? user.email : 'youremail@example.com',
      website: user.websiteUrl?.isNotEmpty == true
          ? user.websiteUrl!
          : 'www.yourwebsite.com',
      currentAddress: extraData['currentAddress']?.toString() ??
          (user.country?.isNotEmpty == true
              ? user.country!
              : 'Mirpur 11, Dhaka, Bangladesh'),
      permanentAddress: extraData['permanentAddress']?.toString() ??
          'House 12, Road 8, Block A, Mirpur, Dhaka, Bangladesh',
      forumLive: extraData['forumLive']?.toString() ?? 'Dhaka, Bangladesh',
      aboutMeStory: extraData['aboutMeStory']?.toString() ??
          "I love to explore new things and meet new people. Let's create something beautiful together!",
      socialLinks: links.isNotEmpty ? links : null,
      avatarUrl: (user.avatarUrl != null && user.avatarUrl!.isNotEmpty)
          ? user.avatarUrl!
          : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
      coverPhotoUrl: (user.coverPhotoUrl != null && user.coverPhotoUrl!.isNotEmpty)
          ? user.coverPhotoUrl!
          : 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
      subscribedCount: user.followingCount > 0 ? user.followingCount : 12500,
      subscribersCount: user.followersCount > 0 ? user.followersCount : 1800,
      friendsCount: user.friendsCount > 0 ? user.friendsCount : 850,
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
