import 'package:flutter/material.dart';
import '../api_client.dart';
import '../models.dart';
import 'facebook_style_menu_screen.dart';
import 'friends_screen.dart';
import 'live_stream_broadcast_screen.dart';
import 'live_stream_viewer_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'notifications_screen.dart';

/// Implements the 4-category Live Hub Screen (Friends, Following, Nearby, Worldwide)
/// exactly as designed in the Moodko mockups, strictly complying with the requirement:
/// "কতজন লাইভে আছে এটা দেখানো যাবে না" (No live viewer counts or stream count numbers shown).
class LiveHubScreen extends StatefulWidget {
  const LiveHubScreen({super.key});

  @override
  State<LiveHubScreen> createState() => _LiveHubScreenState();
}

class _LiveHubScreenState extends State<LiveHubScreen> {
  final ApiClient _api = ApiClient();
  int _selectedCategoryIndex = 0; // 0: Friends, 1: Following, 2: Nearby, 3: Worldwide
  List<LiveStreamModel> _remoteLiveStreams = [];
  bool _isLoadingRemoteStreams = false;

  @override
  void initState() {
    super.initState();
    _loadRemoteLiveStreams();
  }

  Future<void> _loadRemoteLiveStreams() async {
    if (_isLoadingRemoteStreams) return;
    setState(() => _isLoadingRemoteStreams = true);
    try {
      final live = await _api.fetchLiveStreams(status: 'Live');
      if (mounted) {
        setState(() => _remoteLiveStreams = live);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingRemoteStreams = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 1. DATA STREAMS FOR EACH OF THE 4 CATEGORIES (Exact from design screenshots)
  // ---------------------------------------------------------------------------
  final List<Map<String, dynamic>> _friendsStreams = [
    {
      'id': 'friend-1',
      'hostName': 'Rifat Hasan',
      'hostAvatar': 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=400&q=80',
      'isVerified': true,
      'title': 'Exploring nature 🌿',
      'timeAgo': '12 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=400&q=80',
      'location': 'Sajek, Bangladesh',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'friend-2',
      'hostName': 'Tania Akter',
      'hostAvatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
      'isVerified': true,
      'title': 'Evening vibes from Dhaka 🌆',
      'timeAgo': '18 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
      'location': 'Dhanmondi, Dhaka',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'friend-3',
      'hostName': 'Siam Ahmed',
      'hostAvatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Sunset view 🌅',
      'timeAgo': '25 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1495616811223-4d98c6e9c869?auto=format&fit=crop&w=600&q=80',
      'location': 'Hatirjheel, Dhaka',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'friend-4',
      'hostName': 'Nusrat Jahan',
      'hostAvatar': 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Chilling with friends 🎧',
      'timeAgo': '32 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=600&q=80',
      'location': 'Gulshan 2, Dhaka',
      'layoutType': 'thumbnail',
    },
  ];

  final List<Map<String, dynamic>> _followingStreams = [
    {
      'id': 'following-1',
      'hostName': 'Sakib Al Hasan',
      'hostAvatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Live Q&A | Ask me anything',
      'timeAgo': '8 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&w=600&q=80',
      'location': 'Dhaka, Bangladesh',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'following-2',
      'hostName': 'Travel With Me',
      'hostAvatar': 'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Beautiful places in Bangladesh',
      'timeAgo': '20 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?auto=format&fit=crop&w=600&q=80',
      'location': 'Sylhet, Bangladesh',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'following-3',
      'hostName': 'Tech World',
      'hostAvatar': 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Latest Tech Updates & Reviews',
      'timeAgo': '35 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1531482615713-2afd69097998?auto=format&fit=crop&w=600&q=80',
      'location': 'Tech Studio, Dhaka',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'following-4',
      'hostName': "Ruma's Kitchen",
      'hostAvatar': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Easy & Tasty Cooking at Home',
      'timeAgo': '52 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=600&q=80',
      'location': 'Kitchen Studio, Dhaka',
      'layoutType': 'thumbnail',
    },
  ];

  final List<Map<String, dynamic>> _nearbyStreams = [
    {
      'id': 'nearby-1',
      'hostName': 'Arif Hossain',
      'hostAvatar': 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Street Food Vlog',
      'location': 'Pallabi, Dhaka • 1.2 km',
      'timeAgo': '10 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'nearby-2',
      'hostName': 'Mahi Islam',
      'hostAvatar': 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Evening walk at Mirpur 10',
      'location': 'Mirpur, Dhaka • 2.5 km',
      'timeAgo': '22 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1517457373958-b7bdd4587205?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'nearby-3',
      'hostName': 'Nadim Rahman',
      'hostAvatar': 'https://images.unsplash.com/photo-1522075469751-3a6694fb2f61?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Cricket with friends',
      'location': 'Pallabi, Dhaka • 3.1 km',
      'timeAgo': '36 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1531415074968-036ba1b575da?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'nearby-4',
      'hostName': 'Tanjila Akter',
      'hostAvatar': 'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Cooking time 🍲',
      'location': 'Kafrul, Dhaka • 4.7 km',
      'timeAgo': '48 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1556910103-1c02745aae4d?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
  ];

  final List<Map<String, dynamic>> _worldwideStreams = [
    {
      'id': 'world-1',
      'hostName': '@AmazingNature',
      'hostAvatar': 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Nature is the best therapy 🌿',
      'location': 'Swiss Alps, Switzerland',
      'timeAgo': '5 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1530122037265-a5f1f91d3b99?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'world-2',
      'hostName': '@MusicVibes',
      'hostAvatar': 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Live Music Festival 🎵',
      'location': 'New York, USA',
      'timeAgo': '12 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'world-3',
      'hostName': '@FoodLovers',
      'hostAvatar': 'https://images.unsplash.com/photo-1555396273-367ea4eb4db5?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Japanese street food 🍱',
      'location': 'Tokyo, Japan',
      'timeAgo': '18 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1569718212165-3a8278d5f624?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
    {
      'id': 'world-4',
      'hostName': '@TravelWithUs',
      'hostAvatar': 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=200&q=80',
      'isVerified': true,
      'title': 'Bali sunrise view 🌅',
      'location': 'Bali, Indonesia',
      'timeAgo': '28 min ago',
      'thumbnail': 'https://images.unsplash.com/photo-1537996194471-e657df975ab4?auto=format&fit=crop&w=600&q=80',
      'layoutType': 'thumbnail',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const Text(
          'Live',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.videocam_rounded, size: 17),
              label: const Text(
                'Go Live',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LiveStreamBroadcastScreen(
                      title: 'Live Broadcast',
                    ),
                  ),
                );
                _loadRemoteLiveStreams();
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Horizontal Sub-Navigation Tab Pills: Friends, Following, Nearby, Worldwide
          _buildCategoryPillTabs(),

          // 2. Tab Content: Category Header Banner + Live Streams List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadRemoteLiveStreams,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                children: [
                  // Top Banner with Category Icon, Title, Subtitle, and Chevron Arrow
                  _buildActiveCategoryBanner(),

                  if (_remoteLiveStreams.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Live Broadcasts Now',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._remoteLiveStreams.map(_buildRemoteLiveCard),
                  ],

                  const SizedBox(height: 14),

                  // Curated Live Streams for the selected category
                  ..._getCurrentStreams().map((stream) => _buildLiveStreamCard(stream)),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildMoodkoBottomNav(),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. CATEGORY PILLS (Friends, Following, Nearby, Worldwide)
  // ---------------------------------------------------------------------------
  Widget _buildCategoryPillTabs() {
    final categories = ['Friends', 'Following', 'Nearby', 'Worldwide'];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(categories.length, (index) {
          final isSelected = _selectedCategoryIndex == index;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : 4,
                right: index == categories.length - 1 ? 0 : 4,
              ),
              child: InkWell(
                onTap: () => setState(() => _selectedCategoryIndex = index),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF2563EB) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      categories[index],
                      style: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF64748B),
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. ACTIVE CATEGORY HEADER BANNER
  // (Notice: strictly no count numbers like 12, 48, 8, 1.2M+ per instruction)
  // ---------------------------------------------------------------------------
  Widget _buildActiveCategoryBanner() {
    late final IconData iconData;
    late final Color iconColor;
    late final String title;
    late final String subtitle;

    switch (_selectedCategoryIndex) {
      case 0:
        iconData = Icons.people_alt_rounded;
        iconColor = const Color(0xFF2563EB);
        title = 'Friends Currently Live';
        subtitle = 'See who from your friend list is live right now.';
        break;
      case 1:
        iconData = Icons.person_rounded;
        iconColor = const Color(0xFF7C3AED);
        title = 'People You Follow Live';
        subtitle = 'See who you are following is live right now.';
        break;
      case 2:
        iconData = Icons.location_on_rounded;
        iconColor = const Color(0xFF10B981);
        title = 'People Near You Live';
        subtitle = 'Discover people in your area who are live now.';
        break;
      case 3:
      default:
        iconData = Icons.public_rounded;
        iconColor = const Color(0xFF0284C7);
        title = 'Global Live Now';
        subtitle = 'Explore live streams from around the world.';
        break;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          // Circular Category Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor,
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),

          // Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),

          // Chevron Arrow ONLY (No count numbers like 12, 48, 8, 1.2M+)
          const Icon(Icons.chevron_right_rounded, color: Color(0xFF2563EB), size: 22),
        ],
      ),
    );
  }

  Widget _buildRemoteLiveCard(LiveStreamModel stream) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.4)),
        boxShadow: const [
          BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LiveStreamViewerScreen(liveStream: stream),
            ),
          );
        },
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundImage: NetworkImage(
                stream.hostAvatar.isNotEmpty
                    ? stream.hostAvatar
                    : 'https://i.pravatar.cc/150?u=${stream.hostUserId}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          stream.hostName,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildCleanLiveBadge(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stream.title,
                    style: const TextStyle(color: Color(0xFF475569), fontSize: 12.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getCurrentStreams() {
    switch (_selectedCategoryIndex) {
      case 0:
        return _friendsStreams;
      case 1:
        return _followingStreams;
      case 2:
        return _nearbyStreams;
      case 3:
      default:
        return _worldwideStreams;
    }
  }

  // ---------------------------------------------------------------------------
  // 3. LIVE STREAM CARD
  // (Notice: Clean red LIVE badge without viewer numbers)
  // ---------------------------------------------------------------------------
  Widget _buildLiveStreamCard(Map<String, dynamic> stream) {
    final hasThumbnail = stream['thumbnail'] != null && stream['layoutType'] == 'thumbnail';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: InkWell(
        onTap: () {
          final liveModel = LiveStreamModel(
            id: stream['id'],
            hostUserId: 'host-${stream['id']}',
            hostName: stream['hostName'] ?? 'Live Broadcaster',
            hostAvatar: stream['hostAvatar'] ?? '',
            title: stream['title'] ?? '',
            category: 'Live',
            streamKey: 'key-${stream['id']}',
            status: 'Live',
            speakingLanguage: 'English & Bengali',
            viewersCount: 0,
            likesCount: 245,
            thumbnailUrl: stream['thumbnail'],
            startedAt: DateTime.now().subtract(const Duration(minutes: 15)),
          );

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LiveStreamViewerScreen(
                liveStream: liveModel,
                location: stream['location'],
              ),
            ),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Either Visual Thumbnail with LIVE badge, or User Avatar
            if (hasThumbnail)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    Image.network(
                      stream['thumbnail'],
                      width: 90,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 90,
                        height: 64,
                        color: const Color(0xFFF1F5F9),
                        child: const Icon(Icons.live_tv_rounded, color: Colors.grey),
                      ),
                    ),
                    // Pulsing Red LIVE Badge ONLY (No viewer count)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: _buildCleanLiveBadge(),
                    ),
                  ],
                ),
              )
            else
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFEF4444), width: 2),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: ClipOval(
                        child: Image.network(
                          stream['hostAvatar'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(width: 12),

            // Middle: Host Name (with verified), Location, Title, and Clean LIVE badge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          stream['hostName'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (stream['isVerified'] == true) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified, color: Color(0xFF2563EB), size: 14),
                      ],
                      if (!hasThumbnail) ...[
                        const SizedBox(width: 8),
                        _buildCleanLiveBadge(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Stream Title / Caption
                  Text(
                    stream['title'],
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 3),

                  // Location and Time
                  Row(
                    children: [
                      if (stream['location'] != null) ...[
                        const Icon(Icons.location_on_outlined, size: 11, color: Color(0xFF64748B)),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            stream['location'],
                            style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('•', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        stream['timeAgo'],
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Right: More Options
            IconButton(
              icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF94A3B8), size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Stream options: Share or Save stream')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Pure clean red LIVE badge without displaying any viewer count
  Widget _buildCleanLiveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Color(0x33EF4444), blurRadius: 4),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'LIVE',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. MOODKO 6-TAB BOTTOM NAVIGATION BAR (Home, Friends, Live, Marketplace, Notifications, Menu)
  // ---------------------------------------------------------------------------
  Widget _buildMoodkoBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildBottomNavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              isSelected: false,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            _buildBottomNavItem(
              icon: Icons.people_outline_rounded,
              label: 'Friends',
              isSelected: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FriendsScreen()),
                );
              },
            ),
            _buildBottomNavItem(
              icon: Icons.sensors_rounded,
              label: 'Live',
              isSelected: true,
              hasLiveBadge: true,
              onTap: () {},
            ),
            _buildBottomNavItem(
              icon: Icons.storefront_outlined,
              label: 'Marketplace',
              isSelected: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen()),
                );
              },
            ),
            _buildBottomNavItem(
              icon: Icons.notifications_none_rounded,
              label: 'Notifications',
              isSelected: false,
              badgeCount: '3',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            _buildBottomNavItem(
              icon: Icons.menu_rounded,
              label: 'Menu',
              isSelected: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FacebookStyleMenuScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    bool hasLiveBadge = false,
    String? badgeCount,
    required VoidCallback onTap,
  }) {
    const activeColor = Color(0xFF2563EB);
    const inactiveColor = Color(0xFF64748B);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                  if (hasLiveBadge)
                    Positioned(
                      top: -6,
                      right: -10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  if (badgeCount != null)
                    Positioned(
                      top: -4,
                      right: -6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                        child: Center(
                          child: Text(
                            badgeCount,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? activeColor : inactiveColor,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
