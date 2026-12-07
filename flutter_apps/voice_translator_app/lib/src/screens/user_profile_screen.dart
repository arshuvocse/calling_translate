import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../models/user_profile_details.dart';
import '../services/platform_audio_bridge.dart';
import 'app_settings_screen.dart';
import 'chat_screen.dart';
import 'creator_dashboard_screen.dart';
import 'creator_hub_screen.dart';
import 'create_unified_post_screen.dart';
import 'full_video_player_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'live_hub_screen.dart';
import 'mesh/mesh_nearby_radar_screen.dart';
import 'profile/about_me_bottom_sheet.dart';
import 'profile/contact_basic_info_screen.dart';
import 'profile/detailed_about_screen.dart';
import 'profile/edit_profile_screen.dart';
import 'profile/social_links_screen.dart';
import 'settings/followers_following_screen.dart';
import 'call_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String? userId;

  const UserProfileScreen({super.key, this.userId});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  AppUser? _user;
  UserProfileDetails? _profileDetails;
  List<PostModel> _userPosts = [];
  int _activePostTab = 0; // 0: All Posts, 1: Photos, 2: Videos, 3: Reels, 4: Saved
  final int _likesCount = 245;
  bool _isSubscribed = false;
  bool _friendRequestSent = false;
  int _subscribersCount = 0;
  int _subscribedCount = 0;

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  UserProfileDetails _getDetails() {
    if (_profileDetails != null) return _profileDetails!;
    final appState = Provider.of<AppState>(context, listen: false);
    _profileDetails = UserProfileDetails.fromAppUser(_user, authUser: appState.currentUser);
    return _profileDetails!;
  }

  void _handleProfileSaved(UserProfileDetails updated) {
    setState(() {
      _profileDetails = updated;
      _subscribersCount = updated.subscribersCount;
      _subscribedCount = updated.subscribedCount;
    });
    final appState = Provider.of<AppState>(context, listen: false);
    final uId = widget.userId ?? appState.currentUser?.userId ?? 'me';
    updated.saveLocally(uId);
  }

  Future<void> _pickAndSaveProfilePhoto(UserProfileDetails details, {required bool isCover}) async {
    final messenger = ScaffoldMessenger.of(context);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token ?? '';

    final picked = await PlatformAudioBridge.pickAndUploadMediaFile(
      uploadUrl: AppConfig.api('/api/media/upload').toString(),
      token: token,
      accept: 'image/*',
    );
    if (!mounted) return;
    if (picked == null || picked.dataUrl.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not upload photo from gallery. Please try again.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (isCover) {
      details.coverPhotoUrl = picked.dataUrl;
    } else {
      details.avatarUrl = picked.dataUrl;
    }
    _handleProfileSaved(details);

    if (!isCover) {
      await appState.updateCurrentUserProfile(avatarUrl: picked.dataUrl);
    }
    bool ok = true;
    if (token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await appState.api.updateProfile(
        token,
        avatarUrl: isCover ? null : picked.dataUrl,
        coverPhotoUrl: isCover ? picked.dataUrl : null,
      );
    }
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (isCover ? 'Cover photo updated! ✨' : 'Profile photo updated! ✨')
              : 'Saved locally, but failed to sync with server.',
        ),
        backgroundColor: ok ? const Color(0xFF10B981) : const Color(0xFFEF4444),
      ),
    );
  }

  void _showQuickPhotoActionSheet(UserProfileDetails details, {required bool isCover}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF2563EB)),
                title: Text(
                  isCover ? 'Upload Cover Photo from Gallery' : 'Upload Profile Photo from Gallery',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndSaveProfilePhoto(details, isCover: isCover);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: Color(0xFF7C3AED)),
                title: const Text('Open Edit Profile'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(
                        profile: details,
                        onSaved: _handleProfileSaved,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMediaOptions({required String title}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.bookmark_border_rounded, color: Color(0xFF6366F1)),
                title: const Text('Save Post'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Saved to your collections')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Color(0xFF6366F1)),
                title: const Text('Share Link'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied to clipboard')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.report_problem_outlined, color: Colors.amber),
                title: const Text('Report Content'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report submitted for review')),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      if (widget.userId == null || widget.userId == appState.currentUser?.userId) {
        _user = await _api.fetchMyProfile(token);
      } else {
        _user = await _api.fetchUserProfile(token, widget.userId!);
      }
      if (_user != null) {
        _subscribersCount = _user!.followersCount;
        _subscribedCount = _user!.followingCount;
        _isSubscribed = _user!.isFollowing;
      }
      final targetId = widget.userId ?? appState.currentUser?.userId ?? '';
      if (targetId.isNotEmpty) {
        final allPosts = await _api.fetchPosts(token: token);
        _userPosts = allPosts.where((p) => p.authorId == targetId).toList();
      }
    }
    final uId = widget.userId ?? appState.currentUser?.userId ?? 'me';
    final saved = await UserProfileDetails.loadLocally(uId);
    if (saved != null) {
      _profileDetails = saved;
    } else {
      _profileDetails = UserProfileDetails.fromAppUser(_user, authUser: appState.currentUser);
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final currentUser = appState.currentUser;
    final isMe = widget.userId == null || widget.userId == currentUser?.userId;
    final details = _getDetails();

    final displayName = details.name.isNotEmpty
        ? details.name
        : (_user?.displayName.isNotEmpty == true
            ? _user!.displayName
            : (isMe ? (currentUser?.displayName ?? 'Your Name') : 'Your Name'));

    final avatarUrl = details.avatarUrl.isNotEmpty
        ? details.avatarUrl
        : (_user?.avatarUrl?.isNotEmpty == true
            ? _user!.avatarUrl!
            : 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          displayName,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Color(0xFF0F172A)),
            onPressed: () async {
              final uid = _user?.id ?? AppState().currentUser?.userId ?? '';
              final link = uid.isNotEmpty
                  ? 'https://livetracking.amarthikanaa.com/profile/$uid'
                  : 'https://livetracking.amarthikanaa.com/';
              await Clipboard.setData(ClipboardData(text: link));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profile link copied to clipboard!')),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF0F172A)),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF0F172A)),
            onPressed: () => _showProfileSettingsMenu(context),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)))
          : RefreshIndicator(
              onRefresh: _loadProfile,
              color: const Color(0xFF7C3AED),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                child: Column(
                  children: [
                    // 1. Profile Top Card: Avatar, Bio & Galaxy Level Card
                    _buildProfileHeaderCard(context, displayName, avatarUrl),

                    const SizedBox(height: 12),

                    // 2. Stats Metrics Row (6 Cards: Post, Likes, Followers, Following, Connections, Nearby Galaxy)
                    _buildStatsRow(),

                    const SizedBox(height: 12),

                    // 3. Middle Section: "About Me" & "Nearby Galaxy" Radar Cards
                    _buildMiddleSection(context, avatarUrl),

                    const SizedBox(height: 12),

                    // 4. "What's on your mind?" Composer Card
                    _buildPostComposerBar(context, avatarUrl),

                    const SizedBox(height: 12),

                    // 5. Post Category Tabs (All Posts, Photos, Videos, Reels, Saved)
                    _buildPostTabs(),

                    // 6. User Posts Feed
                    _buildUserPostsFeed(displayName, avatarUrl),

                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP HEADER: AVATAR, BADGE, DETAILS & GALAXY LEVEL CARD
  // ---------------------------------------------------------------------------
  Widget _buildProfileHeaderCard(BuildContext context, String displayName, String avatarUrl) {
    final appState = Provider.of<AppState>(context, listen: false);
    final currentUser = appState.currentUser;
    final isMe = widget.userId == null || widget.userId == currentUser?.userId;
    final details = _getDetails();
    final coverUrl = details.coverPhotoUrl.isNotEmpty
        ? details.coverPhotoUrl
        : 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Cover Photo + Overlapping Centered Avatar Stack (Screen 1 exact design)
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Cover Photo with rounded top
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFF1E293B),
                      child: const Center(
                        child: Icon(Icons.landscape_rounded, color: Colors.white24, size: 40),
                      ),
                    ),
                  ),
                ),
              ),

              // Edit Cover button on top-right of cover
              if (isMe)
                Positioned(
                  top: 12,
                  right: 12,
                  child: InkWell(
                    onTap: () => _showQuickPhotoActionSheet(details, isCover: true),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                          SizedBox(width: 4),
                          Text('Edit Cover', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),

              // Centered Avatar overlapping Cover Photo (Screen 1 & 2 exact)
              Positioned(
                bottom: -46,
                child: InkWell(
                  onTap: () {
                    if (isMe) {
                      _showQuickPhotoActionSheet(details, isCover: false);
                    }
                  },
                  borderRadius: BorderRadius.circular(50),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1F000000),
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 50, color: Colors.grey),
                          ),
                        ),
                      ),
                      // Camera Icon Badge on Avatar (Bottom-Right, Screen 1 & 2 exact)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Color(0x332563EB), blurRadius: 4),
                            ],
                          ),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Spacing for overlapping avatar
          const SizedBox(height: 52),

          // CIRCULAR SOCIAL ICONS ROW (Item 9 & Screenshot media_1794168249304_648d4998.jpg)
          _buildCircularSocialIconsBar(details, isMe, context),
          const SizedBox(height: 10),

          // User Details: Name, Verified Badge, Category, Bio, Location (Screen 1 exact)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (_user?.isVerified == true || (widget.userId == null && Provider.of<AppState>(context, listen: false).currentUser?.isVerified == true)) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified, color: Color(0xFF2563EB), size: 18),
                    ],
                  ],
                ),
                const SizedBox(height: 4),

                // Explorer / Category Role Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    details.profileCategory.isNotEmpty ? details.profileCategory : 'Explorer',
                    style: const TextStyle(
                      color: Color(0xFF7C3AED),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Bio
                Text(
                  details.bio.isNotEmpty ? details.bio : 'No bio added yet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),

                // Location
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 13, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Text(
                      details.currentAddress.isNotEmpty ? details.currentAddress : (_user?.country ?? 'Global'),
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3 Stats Metrics matching User Requirement (Supporting, Supporters, Friends)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildFbHeaderStat(
                      icon: Icons.volunteer_activism_rounded,
                      color: const Color(0xFF7C3AED),
                      count: _formatCount(details.subscribedCount),
                      label: 'Supporting',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FollowersFollowingScreen(initialTabIndex: 1),
                          ),
                        );
                      },
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                    _buildFbHeaderStat(
                      icon: Icons.people_alt_rounded,
                      color: const Color(0xFF2563EB),
                      count: _formatCount(details.subscribersCount),
                      label: 'Supporters',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FollowersFollowingScreen(initialTabIndex: 0),
                          ),
                        );
                      },
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                    _buildFbHeaderStat(
                      icon: Icons.handshake_rounded,
                      color: const Color(0xFF10B981),
                      count: _formatCount(details.friendsCount),
                      label: 'Friends',
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${details.friendsCount} Friends connected on SkayHigh!'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Action Buttons Row: Support / Message / Connect / Dropdown
                Row(
                  children: [
                    if (!isMe) ...[
                      // Support / Supporting Toggle Button (User Request: Support replaces Follow/Subscribe)
                      InkWell(
                        onTap: () async {
                          setState(() {
                            _isSubscribed = !_isSubscribed;
                            if (_isSubscribed) {
                              _subscribersCount++;
                            } else {
                              _subscribersCount = (_subscribersCount > 0) ? _subscribersCount - 1 : 0;
                            }
                          });
                          final token = appState.currentUser?.token;
                          if (token != null && widget.userId != null) {
                            await _api.toggleFollow(token, widget.userId!);
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: _isSubscribed ? const Color(0xFFDC2626) : const Color(0xFF334155),
                                content: Text(
                                  _isSubscribed
                                      ? 'Supporting! 🔔 You will receive notifications for all new posts and videos.'
                                      : 'Stopped supporting creator.',
                                ),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: _isSubscribed ? const Color(0xFFE2E8F0) : const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isSubscribed ? Icons.notifications_active_rounded : Icons.volunteer_activism_rounded,
                                color: _isSubscribed ? const Color(0xFF334155) : Colors.white,
                                size: 15,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _isSubscribed ? 'Supporting' : 'Support',
                                style: TextStyle(
                                  color: _isSubscribed ? const Color(0xFF334155) : Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    // Gradient Message / Edit Profile Button
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (isMe) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => EditProfileScreen(
                                  profile: _getDetails(),
                                  onSaved: _handleProfileSaved,
                                ),
                              ),
                            );
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  remoteUser: AppUser(
                                    id: widget.userId ?? 'babu-sarder',
                                    displayName: displayName,
                                    email: 'babu@skayhigh.com',
                                    preferredSourceLanguage: 'bn-BD',
                                    preferredTargetLanguage: 'en-US',
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isMe
                                  ? [const Color(0xFF2563EB), const Color(0xFF0284C7)]
                                  : [const Color(0xFF7C3AED), const Color(0xFF6366F1)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: (isMe ? const Color(0xFF2563EB) : const Color(0xFF7C3AED)).withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(isMe ? Icons.edit_note_rounded : Icons.chat_bubble_rounded, color: Colors.white, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                isMe ? 'Edit Profile' : 'Message',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    if (!isMe) ...[
                      // Voice / Video Call Quick Button
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Call User',
                          icon: const Icon(Icons.phone_in_talk_rounded, size: 19, color: Color(0xFF10B981)),
                          onPressed: () => _showCallPicker(context, details),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    // Connect / Add Friend Icon Button
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: !isMe && _friendRequestSent
                            ? const Color(0xFFE7F3FF)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: !isMe && _friendRequestSent
                              ? const Color(0xFF93C5FD)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: isMe
                            ? 'Settings'
                            : (_friendRequestSent ? 'Request Sent (Tap to Cancel)' : 'Add Friend'),
                        icon: Icon(
                          isMe
                              ? Icons.qr_code_rounded
                              : (_friendRequestSent ? Icons.how_to_reg_rounded : Icons.person_add_outlined),
                          size: 19,
                          color: !isMe && _friendRequestSent
                              ? const Color(0xFF1877F2)
                              : const Color(0xFF475569),
                        ),
                        onPressed: () async {
                          if (isMe) {
                            _showProfileSettingsMenu(context);
                          } else {
                            final becomingSent = !_friendRequestSent;
                            setState(() => _friendRequestSent = becomingSent);
                            final appState = Provider.of<AppState>(context, listen: false);
                            final token = appState.currentUser?.token;
                            final targetId = widget.userId;
                            if (becomingSent && token != null && targetId != null && targetId.isNotEmpty) {
                              await appState.api.sendFriendRequest(token, targetId);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: becomingSent ? const Color(0xFF1877F2) : null,
                                  content: Text(
                                    becomingSent ? 'Friend request sent!' : 'Friend request cancelled.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Dropdown More Button
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 21, color: Color(0xFF475569)),
                        onPressed: () => _showProfileActionsSheet(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // International KYC Verification Banner
                _buildKycVerificationBanner(),

                // Galaxy Level Card
                _buildGalaxyLevelCard(),

                const SizedBox(height: 12),

                // PUBLIC SOCIAL MEDIA PERSONA LINKS (Item 9: Facebook, Twitter/X, Instagram, YouTube, WhatsApp)
                _buildPublicSocialPersonaCard(details, isMe, context),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFbHeaderStat({
    required IconData icon,
    required Color color,
    required String count,
    required String label,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 4),
                Text(
                  count,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CIRCULAR SOCIAL BRAND ICONS (Item 9 & Screenshot media_1794168249304_648d4998.jpg)
  // ---------------------------------------------------------------------------
  Widget _buildCircularSocialIconsBar(UserProfileDetails details, bool isMe, BuildContext context) {
    final username = (_user?.username != null && _user!.username!.isNotEmpty)
        ? _user!.username!
        : (details.name.isNotEmpty ? details.name.replaceAll(' ', '').toLowerCase() : 'babu');
    final rawPhone = (details.phone.isNotEmpty) ? details.phone : '+8801700000000';
    final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');

    final List<Map<String, dynamic>> icons = [
      {
        'platform': 'Facebook',
        'key': 'facebook',
        'icon': Icons.facebook,
        'color': const Color(0xFF1877F2),
        'bgColor': const Color(0xFF1877F2),
        'url': details.socialLinks['facebook'] ?? 'https://facebook.com/$username',
        'handle': details.socialLinks['facebook'] ?? '@$username',
      },
      {
        'platform': 'YouTube',
        'key': 'youtube',
        'icon': Icons.play_arrow_rounded,
        'color': const Color(0xFFFF0000),
        'bgColor': const Color(0xFFFF0000),
        'url': details.socialLinks['youtube'] ?? 'https://youtube.com/@$username',
        'handle': details.socialLinks['youtube'] ?? '@$username',
      },
      {
        'platform': 'Instagram',
        'key': 'instagram',
        'icon': Icons.camera_alt_rounded,
        'color': const Color(0xFFE1306C),
        'gradient': const LinearGradient(
          colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        'url': details.socialLinks['instagram'] ?? 'https://instagram.com/$username',
        'handle': details.socialLinks['instagram'] ?? '@$username',
      },
      {
        'platform': 'Twitter / X',
        'key': 'twitter',
        'icon': Icons.close_rounded,
        'isX': true,
        'color': const Color(0xFF0F172A),
        'bgColor': const Color(0xFF000000),
        'url': details.socialLinks['twitter'] ?? 'https://x.com/$username',
        'handle': details.socialLinks['twitter'] ?? '@$username',
      },
      {
        'platform': 'WhatsApp',
        'key': 'whatsapp',
        'icon': Icons.chat_rounded,
        'color': const Color(0xFF25D366),
        'bgColor': const Color(0xFF25D366),
        'url': details.socialLinks['whatsapp'] ?? 'https://wa.me/$cleanPhone',
        'handle': details.socialLinks['whatsapp'] ?? cleanPhone,
      },
    ];

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x18000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: icons.map((item) {
            final isX = item['isX'] == true;
            final gradient = item['gradient'] as Gradient?;
            final bgColor = item['bgColor'] as Color?;
            final color = item['color'] as Color;
            final icon = item['icon'] as IconData;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Tooltip(
                message: '${item['platform']}: ${item['url']}',
                child: InkWell(
                  onTap: () => _showSocialLinkActionSheet(context, item),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: gradient == null ? (bgColor ?? color) : null,
                      gradient: gradient,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: (bgColor ?? color).withValues(alpha: 0.35),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: isX
                          ? const Text(
                              '𝕏',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : Icon(icon, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PUBLIC SOCIAL PERSONA LINKS (Item 9: Facebook, Twitter/X, Instagram, YouTube, WhatsApp)
  // ---------------------------------------------------------------------------
  Widget _buildPublicSocialPersonaCard(UserProfileDetails details, bool isMe, BuildContext context) {
    final username = (_user?.username != null && _user!.username!.isNotEmpty)
        ? _user!.username!
        : (details.name.isNotEmpty ? details.name.replaceAll(' ', '').toLowerCase() : 'creator');
    final rawPhone = (details.phone.isNotEmpty) ? details.phone : '+8801700000000';
    final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');

    final List<Map<String, dynamic>> socialItems = [
      {
        'platform': 'Facebook',
        'key': 'facebook',
        'icon': Icons.facebook,
        'color': const Color(0xFF1877F2),
        'bgColor': const Color(0xFFE7F3FF),
        'url': details.socialLinks['facebook'] ?? 'facebook.com/$username',
        'handle': details.socialLinks['facebook'] != null && details.socialLinks['facebook']!.isNotEmpty
            ? details.socialLinks['facebook']!.replaceAll(RegExp(r'^https?:\/\/(www\.)?facebook\.com\/'), '')
            : '@$username',
      },
      {
        'platform': 'Twitter / X',
        'key': 'twitter',
        'icon': Icons.alternate_email_rounded,
        'color': const Color(0xFF0F172A),
        'bgColor': const Color(0xFFF1F5F9),
        'url': details.socialLinks['twitter'] ?? 'x.com/$username',
        'handle': details.socialLinks['twitter'] != null && details.socialLinks['twitter']!.isNotEmpty
            ? details.socialLinks['twitter']!.replaceAll(RegExp(r'^https?:\/\/(www\.)?x\.com\/'), '')
            : '@$username',
      },
      {
        'platform': 'Instagram',
        'key': 'instagram',
        'icon': Icons.camera_alt_rounded,
        'color': const Color(0xFFE1306C),
        'bgColor': const Color(0xFFFDE8E8),
        'url': details.socialLinks['instagram'] ?? 'instagram.com/$username',
        'handle': details.socialLinks['instagram'] != null && details.socialLinks['instagram']!.isNotEmpty
            ? details.socialLinks['instagram']!.replaceAll(RegExp(r'^https?:\/\/(www\.)?instagram\.com\/'), '')
            : '@$username',
      },
      {
        'platform': 'YouTube',
        'key': 'youtube',
        'icon': Icons.play_circle_fill_rounded,
        'color': const Color(0xFFFF0000),
        'bgColor': const Color(0xFFFFEBEB),
        'url': details.socialLinks['youtube'] ?? 'youtube.com/@$username',
        'handle': details.socialLinks['youtube'] != null && details.socialLinks['youtube']!.isNotEmpty
            ? details.socialLinks['youtube']!.replaceAll(RegExp(r'^https?:\/\/(www\.)?youtube\.com\/'), '')
            : '@$username',
      },
      {
        'platform': 'WhatsApp',
        'key': 'whatsapp',
        'icon': Icons.chat_rounded,
        'color': const Color(0xFF25D366),
        'bgColor': const Color(0xFFE7F9EE),
        'url': details.socialLinks['whatsapp'] ?? 'wa.me/$cleanPhone',
        'handle': details.socialLinks['whatsapp'] != null && details.socialLinks['whatsapp']!.isNotEmpty
            ? details.socialLinks['whatsapp']!
            : cleanPhone,
      },
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.public_rounded, color: Colors.white, size: 14),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Public Social Presence',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isMe)
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SocialLinksScreen(
                          profile: details,
                          onSaved: _handleProfileSaved,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_rounded, color: Color(0xFF7C3AED), size: 12),
                        SizedBox(width: 4),
                        Text(
                          'Edit',
                          style: TextStyle(
                            color: Color(0xFF7C3AED),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: socialItems.map((item) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      _showSocialLinkActionSheet(context, item);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: item['bgColor'] as Color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (item['color'] as Color).withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item['icon'] as IconData, color: item['color'] as Color, size: 16),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item['platform'] as String,
                                style: TextStyle(
                                  color: item['color'] as Color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 85),
                                child: Text(
                                  item['handle'] as String,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: (item['color'] as Color).withValues(alpha: 0.8),
                                    fontSize: 9.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showSocialLinkActionSheet(BuildContext context, Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final platform = item['platform'] as String;
        final url = item['url'] as String;
        final color = item['color'] as Color;
        final icon = item['icon'] as IconData;

        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: item['bgColor'] as Color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$platform Profile',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: const Icon(Icons.open_in_browser_rounded, color: Color(0xFF2563EB)),
                title: Text('Open $platform'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Opening $platform ($url)...')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded, color: Color(0xFF10B981)),
                title: const Text('Copy Profile Link'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$platform link copied to clipboard: $url')),
                  );
                },
              ),
              if (item['key'] == 'whatsapp')
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF25D366)),
                  title: const Text('Direct WhatsApp Chat'),
                  onTap: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Opening direct WhatsApp chat with $url...')),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKycVerificationBanner() {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const KycIntroLandingScreen()),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F1738), Color(0xFF1E2958)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB).withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_user_rounded, color: Color(0xFF38BDF8), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'SkayHigh International KYC',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '100% Secure • Passport, Passkey & Biometrics',
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
                  ),
                ],
              ),
            ),
            Builder(builder: (_) {
              final appState = Provider.of<AppState>(context, listen: false);
              final isSelf = _user == null || _user?.id == appState.currentUser?.userId;
              final verified = _user?.isVerified == true || (isSelf && appState.currentUser?.isVerified == true);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: (verified ? const Color(0xFF10B981) : const Color(0xFF38BDF8)).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: verified ? const Color(0xFF10B981) : const Color(0xFF38BDF8), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(verified ? Icons.check_circle : Icons.verified_user_outlined,
                        color: verified ? const Color(0xFF10B981) : const Color(0xFF38BDF8), size: 12),
                    const SizedBox(width: 4),
                    Text(
                      verified ? 'Verified' : 'Verify Now',
                      style: TextStyle(
                        color: verified ? const Color(0xFF10B981) : const Color(0xFF38BDF8),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildGalaxyLevelCard() {
    return InkWell(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen()));
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF1E1035), Color(0xFF2E1065)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 0: CreatorHub & Leaderboard Navigation Banner
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: const [
                      Icon(Icons.workspace_premium_rounded, color: Colors.amberAccent, size: 16),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'CreatorHub & Leaderboard',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: const [
                    Text('View Rankings', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 10.5, fontWeight: FontWeight.bold)),
                    SizedBox(width: 2),
                    Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF38BDF8), size: 10),
                  ],
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 16),

            // Row 1: Galaxy Level & Star Icon
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Galaxy Level',
                      style: TextStyle(color: Colors.white70, fontSize: 10.5, letterSpacing: 0.5),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Explorer',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Colors.white24,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star_rounded, color: Colors.white, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Row 2: Experience XP & Progress Bar (real derived progress)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Experience', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                Text(
                  '${((_user?.postsCount ?? 0) * 50) + (_subscribersCount * 10)} XP',
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (((_user?.postsCount ?? 0) * 0.05) + (_subscribersCount * 0.01)).clamp(0.05, 1.0),
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF06B6D4)),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 12),

            // Row 3: Active Status & Spline Wave Graph
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Active Status', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                    const SizedBox(height: 2),
                    Text(
                      (_user?.showOnlineStatus ?? true) ? 'Online' : 'Offline',
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                // Glowing Spline Wave Curve
                SizedBox(
                  width: 140,
                  height: 32,
                  child: CustomPaint(
                    painter: _SplineWavePainter(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. STATS ROW (6 METRICS: POST, LIKES, FOLLOWERS, FOLLOWING, CONNECTIONS, NEARBY)
  // ---------------------------------------------------------------------------
  Widget _buildStatsRow() {
    final subFormatted = _formatCount(_subscribersCount);
    final subbedFormatted = '$_subscribedCount';

    final stats = [
      {'icon': Icons.article_outlined, 'color': const Color(0xFF7C3AED), 'count': _formatCount(_user?.postsCount ?? 0), 'label': 'Post', 'active': true},
      {'icon': Icons.favorite_rounded, 'color': const Color(0xFFEF4444), 'count': _formatCount(_likesCount), 'label': 'Likes', 'active': false},
      {'icon': Icons.people_alt_rounded, 'color': const Color(0xFFDC2626), 'count': subFormatted, 'label': 'Supporters', 'active': false},
      {'icon': Icons.volunteer_activism_rounded, 'color': const Color(0xFF0284C7), 'count': subbedFormatted, 'label': 'Supporting', 'active': false},
      {'icon': Icons.handshake_rounded, 'color': const Color(0xFF10B981), 'count': _formatCount(_user?.friendsCount ?? 0), 'label': 'Friends', 'active': false},
      {'icon': Icons.public_rounded, 'color': const Color(0xFFF59E0B), 'count': _formatCount(_user?.videosCount ?? 0), 'label': 'Videos', 'active': false},
    ];

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: stats.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = stats[index];
          final isActive = item['active'] == true;

          return Container(
            width: 86,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item['icon'] as IconData, color: item['color'] as Color, size: 20),
                const SizedBox(height: 4),
                Text(
                  item['count'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A)),
                ),
                Text(
                  item['label'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                ),
                if (isActive)
                  Container(
                    margin: const EdgeInsets.only(top: 3),
                    width: 16,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. MIDDLE SECTION: "ABOUT ME" & "NEARBY GALAXY" RADAR
  // ---------------------------------------------------------------------------
  Widget _buildMiddleSection(BuildContext context, String userAvatar) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 600;
          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildAboutMeCard()),
                const SizedBox(width: 12),
                Expanded(child: _buildNearbyGalaxyCard(context, userAvatar)),
              ],
            );
          } else {
            return Column(
              children: [
                _buildAboutMeCard(),
                const SizedBox(height: 12),
                _buildNearbyGalaxyCard(context, userAvatar),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildAboutMeCard() {
    final details = _getDetails();
    return InkWell(
      onTap: () {
        AboutMeBottomSheet.show(
          context,
          profile: details,
          onUpdated: _handleProfileSaved,
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.person_outline_rounded, color: Color(0xFF7C3AED), size: 18),
                          SizedBox(width: 6),
                          Text(
                            'About Me',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                          ),
                        ],
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF7C3AED), size: 22),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    details.aboutMeStory.isNotEmpty
                        ? details.aboutMeStory
                        : "I love to explore new things and meet new people. Let's create something beautiful together!",
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text(
                            'Quick Info',
                            style: TextStyle(color: Color(0xFF7C3AED), fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, color: Color(0xFF7C3AED), size: 16),
                        ],
                      ),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DetailedAboutScreen(
                                profile: details,
                                onSaved: _handleProfileSaved,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Full About Tab',
                            style: TextStyle(color: Color(0xFF7C3AED), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Artistic Lavender Mountain Illustration
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              child: SizedBox(
                width: double.infinity,
                height: 90,
                child: CustomPaint(
                  painter: _MountainLandscapePainter(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNearbyGalaxyCard(BuildContext context, String userAvatar) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: "Nearby Galaxy" with "View All"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.location_on_rounded, color: Color(0xFF7C3AED), size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Nearby Galaxy',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MeshNearbyRadarScreen()),
                  );
                },
                child: const Text(
                  'View All',
                  style: TextStyle(color: Color(0xFF7C3AED), fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Radar Orbit Widget
          Center(
            child: SizedBox(
              width: 280,
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Concentric Orbital Radar Circles
                  CustomPaint(
                    size: const Size(280, 230),
                    painter: _RadarOrbitsPainter(),
                  ),

                  // Center Babu Sarder Avatar with Glowing Purple Ring
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF8B5CF6), width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: (userAvatar.trim().isNotEmpty && !userAvatar.contains('pravatar.cc'))
                          ? Image.network(
                              userAvatar,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const ColoredBox(
                                color: Color(0xFFEDE9FE),
                                child: Icon(Icons.person_rounded, color: Color(0xFF7C3AED), size: 28),
                              ),
                            )
                          : const ColoredBox(
                              color: Color(0xFFEDE9FE),
                              child: Icon(Icons.person_rounded, color: Color(0xFF7C3AED), size: 28),
                            ),
                    ),
                  ),

                  // Orbiting Radar Nodes (neutral icon avatars — no hardcoded pravatar URLs)
                  Positioned(
                    top: 10,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF2563EB),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    right: 20,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF2563EB),
                    ),
                  ),
                  Positioned(
                    bottom: 25,
                    right: 35,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF10B981),
                      secondaryStatusColor: const Color(0xFFF59E0B),
                    ),
                  ),
                  Positioned(
                    bottom: 2,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF8B5CF6),
                    ),
                  ),
                  Positioned(
                    bottom: 35,
                    left: 20,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF10B981),
                    ),
                  ),
                  Positioned(
                    top: 45,
                    left: 20,
                    child: _buildRadarNode(
                      avatarUrl: '',
                      statusColor: const Color(0xFF2563EB),
                    ),
                  ),

                  // Status Indicator Legend on Bottom Right:
                  // Online (Green), Nearby (Purple), Mutual (Blue), Verified (Amber)
                  Positioned(
                    bottom: 6,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x08000000), blurRadius: 4),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLegendDot(const Color(0xFF10B981), 'Online'),
                          const SizedBox(height: 2.5),
                          _buildLegendDot(const Color(0xFF8B5CF6), 'Nearby'),
                          const SizedBox(height: 2.5),
                          _buildLegendDot(const Color(0xFF2563EB), 'Mutual'),
                          const SizedBox(height: 2.5),
                          _buildLegendDot(const Color(0xFFF59E0B), 'Verified'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // "Explore Galaxy" Gradient Button
          SizedBox(
            width: double.infinity,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MeshNearbyRadarScreen()),
                );
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF6366F1)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.explore_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Explore Galaxy',
                      style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarNode({
    required String avatarUrl,
    String? distance,
    required Color statusColor,
    Color? secondaryStatusColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: const Color(0xFFF1F5F9),
              backgroundImage: (avatarUrl.trim().isNotEmpty && !avatarUrl.contains('pravatar.cc'))
                  ? NetworkImage(avatarUrl)
                  : null,
              child: (avatarUrl.trim().isEmpty || avatarUrl.contains('pravatar.cc'))
                  ? const Icon(Icons.person_rounded, size: 15, color: Color(0xFF64748B))
                  : null,
            ),
            // Primary colored status dot
            Positioned(
              bottom: -1,
              right: -1,
              child: Container(
                width: 7.5,
                height: 7.5,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
            if (secondaryStatusColor != null)
              Positioned(
                top: -1,
                right: -1,
                child: Container(
                  width: 6.5,
                  height: 6.5,
                  decoration: BoxDecoration(
                    color: secondaryStatusColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                ),
              ),
          ],
        ),
        if (distance != null) ...[
          const SizedBox(height: 2),
          Text(
            distance,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
          ),
        ],
      ],
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 8.5, color: Color(0xFF475569), fontWeight: FontWeight.w500)),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 4. "WHAT'S ON YOUR MIND?" POST COMPOSER BAR (Normal Post or Video with Thumbnail)
  // ---------------------------------------------------------------------------
  Widget _buildPostComposerBar(BuildContext context, String userAvatar) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundImage: NetworkImage(userAvatar),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 0)),
                  ),
                  child: const Text(
                    "What's on your mind? Post or Video...",
                    style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildComposerAction(
                  Icons.edit_note_rounded,
                  const Color(0xFF7C3AED),
                  'Post',
                  () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 0)),
                  ),
                ),
                _buildComposerAction(
                  Icons.image_outlined,
                  const Color(0xFF10B981),
                  'Photo',
                  () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 0)),
                  ),
                ),
                _buildComposerAction(
                  Icons.video_call_rounded,
                  const Color(0xFF00C6FF),
                  'Video (Thumbnail)',
                  () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 1)),
                  ),
                ),
                _buildComposerAction(
                  Icons.sensors_rounded,
                  const Color(0xFFEF4444),
                  'Live',
                  () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LiveHubScreen())),
                ),
                _buildComposerAction(
                  Icons.poll_outlined,
                  const Color(0xFFFBBF24),
                  'Poll',
                  () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 0)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposerAction(IconData icon, Color color, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. POST CATEGORIES TABS: Posts, Videos, Shorts, Playlists, About
  // ---------------------------------------------------------------------------
  Widget _buildPostTabs() {
    final tabs = ['Posts', 'Videos', 'Shorts', 'Playlists', 'About'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(tabs.length, (index) {
                  final isSelected = _activePostTab == index;
                  return InkWell(
                    onTap: () => setState(() => _activePostTab = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      margin: const EdgeInsets.only(right: 6),
                      child: Column(
                        children: [
                          Text(
                            tabs[index],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? const Color(0xFF7C3AED) : const Color(0xFF64748B),
                            ),
                          ),
                          if (isSelected)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              width: 22,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: const Color(0xFF7C3AED),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Upload Video with Thumbnail',
            icon: const Icon(Icons.video_call_rounded, color: Color(0xFF00C6FF), size: 22),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 1)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6. DYNAMIC PROFILE CONTENT FEED (Posts, Videos, Playlists, About)
  // ---------------------------------------------------------------------------
  Widget _buildUserPostsFeed(String displayName, String avatarUrl) {
    if (_activePostTab == 1) {
      return _buildUserVideosTab(context, displayName, avatarUrl);
    } else if (_activePostTab == 2) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(
          child: Text(
            'No short videos uploaded yet.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ),
      );
    } else if (_activePostTab == 3) {
      return _buildUserPlaylistsTab(context, displayName, avatarUrl);
    } else if (_activePostTab == 4) {
      return _buildUserAboutTab();
    }

    if (_userPosts.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(
          child: Text(
            'No posts published yet.',
            style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
        ),
      );
    }

    final isVerified = _user?.isVerified == true;
    return Column(
      children: _userPosts.map((post) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: const [
              BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFDBEAFE),
                    backgroundImage: avatarUrl.startsWith('http') && !avatarUrl.contains('pravatar.cc') ? NetworkImage(avatarUrl) : null,
                    child: (!avatarUrl.startsWith('http') || avatarUrl.contains('pravatar.cc'))
                        ? Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U', style: const TextStyle(fontWeight: FontWeight.bold))
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
                            if (isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, color: Color(0xFF2563EB), size: 14),
                            ],
                          ],
                        ),
                        const SizedBox(height: 1),
                        Row(
                          children: [
                            Text('${post.createdAt.toLocal().toString().substring(0, 16)} • ', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                            Icon(post.privacy == 'Friends' ? Icons.group : Icons.public, size: 11, color: const Color(0xFF64748B)),
                            const SizedBox(width: 6),
                            const Icon(Icons.remove_red_eye_outlined, size: 11, color: Color(0xFF64748B)),
                            const SizedBox(width: 2),
                            Text('${post.viewsCount}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF94A3B8)),
                    onPressed: () => _showMediaOptions(title: 'Post Options'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(post.content, style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B), height: 1.4)),
              if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(post.imageUrl!, height: 190, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.favorite_border, color: Color(0xFFEF4444), size: 18),
                  const SizedBox(width: 4),
                  Text('${post.likesCount} Like', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  const SizedBox(width: 14),
                  const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF64748B), size: 17),
                  const SizedBox(width: 4),
                  Text('${post.commentsCount} Comment', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                  const SizedBox(width: 14),
                  const Icon(Icons.remove_red_eye_outlined, color: Color(0xFF64748B), size: 16),
                  const SizedBox(width: 4),
                  Text('${post.viewsCount} Views', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // 6b. UNIFIED VIDEOS TAB: All videos shown in one place per single profile
  // ---------------------------------------------------------------------------
  Widget _buildUserVideosTab(BuildContext context, String displayName, String avatarUrl) {
    final appState = Provider.of<AppState>(context);
    final uploadedList = appState.uploadedVideos;

    // Default Drama Series Catalog
    final List<FullVideoModel> defaultCatalog = [
      FullVideoModel(
        id: 'drama-ep-1',
        authorId: 'drama-hub-01',
        authorName: displayName,
        authorAvatar: avatarUrl,
        title: 'World of Fortune | Episode 1',
        seriesName: 'World of Fortune',
        episodeNumber: 1,
        episodeLabel: 'Episode 1',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1518173946687-a4c8a383392e?auto=format&fit=crop&w=800&q=80',
        duration: '18:42',
        viewsCount: 1200000,
        likesCount: 125000,
        commentsCount: 2400,
        sharesCount: 1200,
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      FullVideoModel(
        id: 'drama-ep-2',
        authorId: 'drama-hub-01',
        authorName: displayName,
        authorAvatar: avatarUrl,
        title: 'World of Fortune | Episode 2',
        seriesName: 'World of Fortune',
        episodeNumber: 2,
        episodeLabel: 'Episode 2',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?auto=format&fit=crop&w=800&q=80',
        duration: '16:42',
        viewsCount: 980000,
        likesCount: 98000,
        commentsCount: 1800,
        sharesCount: 850,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      FullVideoModel(
        id: 'drama-ep-3',
        authorId: 'drama-hub-01',
        authorName: displayName,
        authorAvatar: avatarUrl,
        title: 'World of Fortune | Episode 3',
        seriesName: 'World of Fortune',
        episodeNumber: 3,
        episodeLabel: 'Episode 3',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?auto=format&fit=crop&w=800&q=80',
        duration: '17:56',
        viewsCount: 856000,
        likesCount: 76000,
        commentsCount: 1400,
        sharesCount: 620,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      FullVideoModel(
        id: 'drama-ep-4',
        authorId: 'drama-hub-01',
        authorName: displayName,
        authorAvatar: avatarUrl,
        title: 'World of Fortune | Episode 4',
        seriesName: 'World of Fortune',
        episodeNumber: 4,
        episodeLabel: 'Episode 4',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800&q=80',
        duration: '15:20',
        viewsCount: 742000,
        likesCount: 65000,
        commentsCount: 1100,
        sharesCount: 450,
        createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      ),
    ];

    final allVideos = [...uploadedList, ...defaultCatalog];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner bar: Upload Video with Custom Thumbnail
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.video_call_rounded, color: Color(0xFF00C6FF), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Upload Video with Custom Thumbnail',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        'Upload episodes or standalone videos with 16:9 thumbnails',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CreateUnifiedPostScreen(initialTabIndex: 1)),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C6FF),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Upload', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'All Videos (${allVideos.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
              ),
              const Text(
                'Recently Uploaded',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // List of Video Cards
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: allVideos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final vid = allVideos[index];
              return InkWell(
                onTap: () {
                  final queue = allVideos.skip(index + 1).toList();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FullVideoPlayerScreen(video: vid, playlistQueue: queue),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 16:9 Thumbnail with Duration & Episode Badge
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: Image.network(
                                vid.thumbnailUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFF1E293B),
                                  child: const Center(child: Icon(Icons.movie_rounded, color: Colors.white38, size: 40)),
                                ),
                              ),
                            ),
                          ),
                          // Episode Badge
                          if (vid.episodeLabel != null || vid.episodeNumber != null)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  vid.episodeLabel ?? 'Episode ${vid.episodeNumber}',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          // Automatic TV-Channel-Style Watermark (SkayHigh logo with channel branding)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white24, width: 0.8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 5,
                                    height: 5,
                                    margin: const EdgeInsets.only(right: 4.5),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEF4444),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      vid.authorAvatar,
                                      width: 14,
                                      height: 14,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(Icons.tv_rounded, color: Colors.white, size: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    vid.channelName ?? vid.authorName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Duration Badge
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                vid.duration,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          // Play Overlay Icon
                          const Positioned.fill(
                            child: Center(
                              child: CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.black45,
                                child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Video Info
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vid.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFF0F172A),
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (vid.seriesName != null) ...[
                                        Text(
                                          '${vid.seriesName} • ',
                                          style: const TextStyle(color: Color(0xFFEF4444), fontSize: 12, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                      Text(
                                        '${_formatViews(vid.viewsCount)} views • ${_timeAgo(vid.createdAt)}',
                                        style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF94A3B8), size: 20),
                              onPressed: () => _showMediaOptions(title: 'Video Options'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6c. PLAYLISTS TAB: Shows drama series albums (Matching Screen 9 mockup)
  // ---------------------------------------------------------------------------
  Widget _buildUserPlaylistsTab(BuildContext context, String displayName, String avatarUrl) {
    final playlists = [
      {
        'title': 'World of Fortune',
        'episodes': '10 videos',
        'thumb': 'https://images.unsplash.com/photo-1518173946687-a4c8a383392e?auto=format&fit=crop&w=800&q=80',
        'isSeries': true,
      },
      {
        'title': 'Love Story',
        'episodes': '8 videos',
        'thumb': 'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?auto=format&fit=crop&w=800&q=80',
        'isSeries': false,
      },
      {
        'title': 'Comedy Natok',
        'episodes': '12 videos',
        'thumb': 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?auto=format&fit=crop&w=800&q=80',
        'isSeries': false,
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Created Playlists',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: playlists.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final pl = playlists[index];
              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        pl['thumb'] as String,
                        width: 90,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pl['title'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pl['episodes'] as String,
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        final dummyVid = FullVideoModel(
                          id: 'drama-ep-1',
                          authorId: 'drama-hub-01',
                          authorName: displayName,
                          authorAvatar: avatarUrl,
                          title: '${pl['title']} | Episode 1',
                          seriesName: pl['title'] as String,
                          episodeNumber: 1,
                          episodeLabel: 'Episode 1',
                          category: 'Drama',
                          videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                          thumbnailUrl: pl['thumb'] as String,
                          duration: '18:42',
                          viewsCount: 1200000,
                          likesCount: 125000,
                          commentsCount: 2400,
                          sharesCount: 1200,
                          createdAt: DateTime.now(),
                        );
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FullVideoPlayerScreen(video: dummyVid),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Play All', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6d. ABOUT TAB: Profile bio, stats & links
  // ---------------------------------------------------------------------------
  // ---------------------------------------------------------------------------
  // 6d. ABOUT TAB: Full Facebook-style About Section (Screens 5, 6, 7)
  // ---------------------------------------------------------------------------
  Widget _buildUserAboutTab() {
    final details = _getDetails();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner button to open Detailed About Screen
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DetailedAboutScreen(
                    profile: details,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF4F46E5), Color(0xFF7C3AED)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Color(0x2E4F46E5), blurRadius: 10, offset: Offset(0, 3)),
                ],
              ),
              child: Row(
                children: const [
                  Icon(Icons.badge_rounded, color: Colors.white, size: 24),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Detailed About Info', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5)),
                        SizedBox(height: 2),
                        Text('Browse Overview, Work, Education, Places & Social', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 14),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Overview card: Personal Information (with [Edit] button)
          _buildFbAboutCard(
            title: 'Personal information',
            icon: Icons.person_outline_rounded,
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    profile: details,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            items: [
              {'label': 'Name', 'value': details.name},
              {'label': 'Gender', 'value': details.gender},
              {'label': 'Birthday', 'value': details.birthday},
              {'label': 'Relationship', 'value': details.relationshipStatus},
            ],
          ),
          const SizedBox(height: 12),

          // Work and Education card (with [Edit] button)
          _buildFbAboutCard(
            title: 'Work and education',
            icon: Icons.school_outlined,
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DetailedAboutScreen(
                    profile: details,
                    initialTabIndex: 1,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            items: [
              {'label': 'Profile category', 'value': details.profileCategory},
              {'label': 'Work', 'value': details.work},
              {'label': 'Education', 'value': details.education},
            ],
          ),
          const SizedBox(height: 12),

          // Places lived card (with [Edit] button)
          _buildFbAboutCard(
            title: 'Places lived',
            icon: Icons.location_on_outlined,
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DetailedAboutScreen(
                    profile: details,
                    initialTabIndex: 2,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            items: [
              {'label': 'Current address', 'value': details.currentAddress},
              {'label': 'Permanent address', 'value': details.permanentAddress},
              {'label': 'Forum live', 'value': details.forumLive},
            ],
          ),
          const SizedBox(height: 12),

          // Contact and Basic info card (with [Edit] button)
          _buildFbAboutCard(
            title: 'Contact and basic info',
            icon: Icons.call_outlined,
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ContactBasicInfoScreen(
                    profile: details,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            items: [
              {'label': 'Phone', 'value': details.phone},
              {'label': 'Email', 'value': details.email},
              {'label': 'Website', 'value': details.website},
            ],
          ),
          const SizedBox(height: 12),

          // Social Links Card (with [Edit] button)
          _buildFbAboutCard(
            title: 'Social links',
            icon: Icons.share_outlined,
            onEdit: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SocialLinksScreen(
                    profile: details,
                    onSaved: _handleProfileSaved,
                  ),
                ),
              );
            },
            items: details.socialLinks.entries
                .take(4)
                .map((e) => {'label': e.key.toUpperCase(), 'value': e.value})
                .toList(),
          ),
          const SizedBox(height: 16),

          // Big Button to open full detailed about screen
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DetailedAboutScreen(
                      profile: details,
                      onSaved: _handleProfileSaved,
                    ),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2563EB),
                side: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('See All Detailed About Info', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFbAboutCard({
    required String title,
    required IconData icon,
    required VoidCallback onEdit,
    required List<Map<String, String>> items,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: const Color(0xFF2563EB), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      color: Color(0xFF2563EB),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          ...items.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      item['label'] ?? '',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item['value'] ?? '',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String _formatViews(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(0)}K';
    }
    return views.toString();
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays} days ago';
    if (diff.inHours > 0) return '${diff.inHours} hours ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes} mins ago';
    return 'Just now';
  }

  void _showProfileSettingsMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 10),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF2575FC), Color(0xFF0E4CE4)]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 20),
                ),
                title: const Text('SkayHigh Creator Dashboard 📊', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Time Spent, Stars, Live Summary & Gifts'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorDashboardScreen()));
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star_rounded, color: Colors.white, size: 20),
                ),
                title: const Text('CreatorHub & Leaderboard 🏆', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Earnings, Leaderboard & Trending Topics'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen()));
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF38BDF8), Color(0xFF2563EB)]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                ),
                title: const Text('International KYC Verification 🛡️', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Passport, Passkey & Biometric Liveness Verification'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const KycIntroLandingScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: Color(0xFF2563EB)),
                title: const Text('Edit Profile', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Basic info, avatar, category & bio'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(
                        profile: _getDetails(),
                        onSaved: _handleProfileSaved,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: Color(0xFF4F46E5)),
                title: const Text('About Me Summary'),
                subtitle: const Text('Quick overview & navigation sheet'),
                onTap: () {
                  Navigator.pop(context);
                  AboutMeBottomSheet.show(
                    context,
                    profile: _getDetails(),
                    onUpdated: _handleProfileSaved,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.badge_outlined, color: Color(0xFF7C3AED)),
                title: const Text('Detailed About Info'),
                subtitle: const Text('Work, education, places lived & contact'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DetailedAboutScreen(
                        profile: _getDetails(),
                        onSaved: _handleProfileSaved,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.contact_mail_outlined, color: Color(0xFF0284C7)),
                title: const Text('Contact & Basic Info'),
                subtitle: const Text('Phone, email, addresses'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ContactBasicInfoScreen(
                        profile: _getDetails(),
                        onSaved: _handleProfileSaved,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Color(0xFFEC4899)),
                title: const Text('Social Links'),
                subtitle: const Text('Facebook, Instagram, YouTube, TikTok etc.'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SocialLinksScreen(
                        profile: _getDetails(),
                        onSaved: _handleProfileSaved,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.qr_code_rounded, color: Color(0xFF2563EB)),
                title: const Text('My SkayHigh QR Code'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.settings_suggest_rounded, color: Color(0xFF2563EB)),
                title: const Text('All Settings & Control Hub'),
                subtitle: const Text('Quick Settings, Privacy, Security, Monetization'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.security_outlined, color: Color(0xFF10B981)),
                title: const Text('Privacy & Security'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen()));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCallPicker(BuildContext context, UserProfileDetails details) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_forwarded_rounded, color: Color(0xFF10B981)),
                      const SizedBox(width: 8),
                      Text(
                        'Call ${details.name.isNotEmpty ? details.name : "User"}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
                    child: const Icon(Icons.phone_rounded, color: Color(0xFF10B981), size: 22),
                  ),
                  title: const Text('Voice Call (Speech-to-Speech)', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Full-screen live voice translation with visualizer', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.black38),
                  onTap: () {
                    Navigator.pop(ctx);
                    final remoteUser = AppUser(
                      id: widget.userId ?? 'user-${details.name.hashCode.abs()}',
                      displayName: details.name.isNotEmpty ? details.name : 'Creator',
                      email: '${details.name.replaceAll(' ', '').toLowerCase()}@skayhigh.net',
                      preferredSourceLanguage: 'bn-BD',
                      preferredTargetLanguage: 'en-US',
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        fullscreenDialog: true,
                        builder: (_) => CallScreen.outgoing(remoteUser: remoteUser, isVideo: false),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(color: Color(0xFFDBEAFE), shape: BoxShape.circle),
                    child: const Icon(Icons.videocam_rounded, color: Color(0xFF2563EB), size: 22),
                  ),
                  title: const Text('Video Call (Full-Screen HD)', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Live camera video call with real-time subtitles', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.black38),
                  onTap: () {
                    Navigator.pop(ctx);
                    final remoteUser = AppUser(
                      id: widget.userId ?? 'user-${details.name.hashCode.abs()}',
                      displayName: details.name.isNotEmpty ? details.name : 'Creator',
                      email: '${details.name.replaceAll(' ', '').toLowerCase()}@skayhigh.net',
                      preferredSourceLanguage: 'bn-BD',
                      preferredTargetLanguage: 'en-US',
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        fullscreenDialog: true,
                        builder: (_) => CallScreen.outgoing(remoteUser: remoteUser, isVideo: true),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showProfileActionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 10),
              if (_profileDetails != null) ...[
                ListTile(
                  leading: const Icon(Icons.phone_rounded, color: Color(0xFF10B981)),
                  title: const Text('Voice Call', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Live speech translator voice call', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  onTap: () {
                    Navigator.pop(context);
                    _showCallPicker(context, _profileDetails!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.videocam_rounded, color: Color(0xFF2563EB)),
                  title: const Text('Video Call', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Live HD video call with subtitles', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  onTap: () {
                    Navigator.pop(context);
                    _showCallPicker(context, _profileDetails!);
                  },
                ),
                const Divider(),
              ],
              ListTile(
                leading: const Icon(Icons.block_outlined, color: Colors.redAccent),
                title: const Text('Block User', style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  Navigator.pop(context);
                  final targetId = widget.userId ?? _user?.id ?? '';
                  final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                  final messenger = ScaffoldMessenger.of(context);
                  if (targetId.isNotEmpty && token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                    final ok = await _api.toggleBlockUser(token, targetId);
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text(ok ? 'User block status updated.' : 'Could not update block status.')),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Colors.orangeAccent),
                title: const Text('Report Account'),
                onTap: () async {
                  Navigator.pop(context);
                  final targetId = widget.userId ?? _user?.id ?? '';
                  final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                  final messenger = ScaffoldMessenger.of(context);
                  if (targetId.isNotEmpty && token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                    final ok = await _api.submitReport(
                      token,
                      targetType: 'User',
                      targetId: targetId,
                      reason: 'Profile Report',
                    );
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text(ok ? 'Account reported for review.' : 'Could not submit report.')),
                    );
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// CUSTOM PAINTERS: SPLINE WAVE, RADAR ORBITS, MOUNTAIN LANDSCAPE
// -----------------------------------------------------------------------------
class _SplineWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, h * 0.75);
    path.quadraticBezierTo(w * 0.15, h * 0.90, w * 0.30, h * 0.70);
    path.quadraticBezierTo(w * 0.45, h * 0.50, w * 0.60, h * 0.75);
    path.quadraticBezierTo(w * 0.75, h * 1.00, w * 0.88, h * 0.35);
    path.quadraticBezierTo(w * 0.94, h * 0.10, w, h * 0.20);

    canvas.drawPath(path, paint);

    // Glowing endpoint dot
    final dotPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(w, h * 0.20), 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RadarOrbitsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final orbitPaint = Paint()
      ..color = const Color(0xFFE0E7FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 3 concentric orbit rings
    canvas.drawCircle(center, 38, orbitPaint);
    canvas.drawCircle(center, 72, orbitPaint);
    canvas.drawCircle(center, 105, orbitPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MountainLandscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft morning sun
    final sunPaint = Paint()
      ..color = const Color(0xFFFDE8E8)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.65, h * 0.38), 20, sunPaint);

    // Layer 1: Distant lavender mountains
    final mountain1 = Paint()..color = const Color(0xFFEDE9FE);
    final p1 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.68)
      ..lineTo(w * 0.32, h * 0.42)
      ..lineTo(w * 0.62, h * 0.62)
      ..lineTo(w * 0.85, h * 0.48)
      ..lineTo(w, h * 0.58)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p1, mountain1);

    // Layer 2: Mid-ground purple mountains
    final mountain2 = Paint()..color = const Color(0xFFDDD6FE);
    final p2 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.78)
      ..lineTo(w * 0.22, h * 0.58)
      ..lineTo(w * 0.52, h * 0.72)
      ..lineTo(w * 0.78, h * 0.52)
      ..lineTo(w, h * 0.68)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p2, mountain2);

    // Layer 3: Foreground deep purple pine hills
    final mountain3 = Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.8);
    final p3 = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.65)
      ..lineTo(w * 0.15, h * 0.72)
      ..lineTo(w * 0.28, h * 0.85)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.85, h * 0.88)
      ..lineTo(w, h * 0.80)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(p3, mountain3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
