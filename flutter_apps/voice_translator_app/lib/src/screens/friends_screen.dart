import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets/floating_mini_player_overlay.dart';
import 'chat_screen.dart';
import 'call_screen.dart';
import 'marketplace/marketplace_shell_screen.dart';
import 'mesh/mesh_nearby_radar_screen.dart';
import 'notifications_screen.dart';
import 'signal_chat_list_screen.dart';
import 'user_profile_screen.dart';
import 'video_feed_screen.dart';

enum FriendsTabFilter { requests, active, yourFriends, suggestions, nearby }

class FriendsScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? initialSuggestions;

  const FriendsScreen({super.key, this.initialSuggestions});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  FriendsTabFilter _currentTab = FriendsTabFilter.requests;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  // Requests state
  late List<Map<String, dynamic>> _requests;
  // Accepted state
  final Set<String> _acceptedRequestIds = <String>{};
  // Deleted state
  final Set<String> _deletedRequestIds = <String>{};
  // Sent friend request suggestion IDs
  final Set<String> _sentSuggestionIds = <String>{};
  // Unfriended user IDs
  final Set<String> _unfriendedIds = <String>{};
  // Live friends & active users fetched from API
  List<AppUser> _apiFriends = <AppUser>[];
  List<AppUser> _apiActiveFriends = <AppUser>[];
  List<Map<String, dynamic>> _apiNearbyFriends = <Map<String, dynamic>>[];
  bool _loadedFromApi = false;

  // Friend requests loaded strictly from API
  final List<Map<String, dynamic>> _initialRequests = [];

  // Suggestions loaded from API
  final List<Map<String, dynamic>> _suggestions = [];

  String _friendsSortOrder = 'Default';

  @override
  void initState() {
    super.initState();
    _requests = List<Map<String, dynamic>>.from(_initialRequests);
    if (widget.initialSuggestions != null) {
      _suggestions.addAll(widget.initialSuggestions!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFriendsFromApi());
  }

  Future<void> _loadFriendsFromApi() async {
    final appState = context.read<AppState>();
    final token = appState.currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;
    try {
      final results = await Future.wait([
        appState.api.fetchFriendRequests(token),
        appState.api.fetchFriendSuggestions(token),
        appState.api.fetchFriendsList(token),
        appState.api.fetchActiveFriends(token),
        appState.api.fetchNearbyFriends(token),
      ]);
      final liveRequests = results[0];
      final liveSuggestions = results[1];
      final liveFriendsRaw = results[2];
      final liveActiveRaw = results[3];
      final liveNearbyRaw = results[4];

      AppUser mapUser(Map<String, dynamic> raw) => AppUser(
            id: (raw['id'] ?? raw['userId'] ?? '').toString(),
            displayName: (raw['displayName'] ?? raw['name'] ?? 'User').toString(),
            email: (raw['email'] ?? '').toString(),
            preferredSourceLanguage: (raw['preferredSourceLanguage'] ?? 'bn-BD').toString(),
            preferredTargetLanguage: (raw['preferredTargetLanguage'] ?? 'en-US').toString(),
            avatarUrl: raw['avatarUrl']?.toString(),
          );

      if (mounted) {
        setState(() {
          _loadedFromApi = true;
          if (liveRequests.isNotEmpty) {
            _requests = liveRequests;
          }
          if (liveSuggestions.isNotEmpty) {
            _suggestions
              ..clear()
              ..addAll(liveSuggestions);
          }
          if (liveNearbyRaw.isNotEmpty) {
            _apiNearbyFriends = liveNearbyRaw;
          }
          _apiFriends = liveFriendsRaw.map(mapUser).where((u) => u.id.isNotEmpty).toList();
          _apiActiveFriends = liveActiveRaw.map(mapUser).where((u) => u.id.isNotEmpty).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleSuggestionRequest(String sugId, String name) async {
    final alreadySent = _sentSuggestionIds.contains(sugId);
    final appState = context.read<AppState>();
    final token = appState.currentUser?.token;
    final isRealGuid = sugId.isNotEmpty && !sugId.startsWith('sug-');

    if (alreadySent) {
      var cancelledOk = true;
      if (token != null && token.isNotEmpty && !token.startsWith('demo-') && isRealGuid) {
        cancelledOk = await appState.api.cancelFriendRequest(token, sugId);
      }
      if (!mounted) return;
      if (cancelledOk) {
        setState(() => _sentSuggestionIds.remove(sugId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Friend request to $name cancelled'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    setState(() => _sentSuggestionIds.add(sugId));

    var ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-') && isRealGuid) {
      ok = await appState.api.sendFriendRequest(token, sugId);
    }

    if (!mounted) return;
    if (!ok) {
      setState(() => _sentSuggestionIds.remove(sugId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('Could not send request to $name. Please try again.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1877F2),
        content: Text('Friend request sent to $name'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmRequest(String id, String name) async {
    final appState = context.read<AppState>();
    final token = appState.currentUser?.token;
    setState(() => _acceptedRequestIds.add(id));

    bool ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await appState.api.acceptFriendRequest(token, id);
    }
    if (!mounted) return;
    if (!ok) {
      setState(() => _acceptedRequestIds.remove(id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Colors.redAccent, content: Text('Could not confirm request from $name')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1877F2),
        content: Text('You are now friends with $name'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteRequest(String id, String name) async {
    final removedIndex = _requests.indexWhere((r) => (r['id'] ?? r['senderUserId']) == id);
    final removedItem = removedIndex >= 0 ? _requests[removedIndex] : null;
    setState(() {
      _deletedRequestIds.add(id);
      _requests.removeWhere((r) => (r['id'] ?? r['senderUserId']) == id);
    });

    final token = context.read<AppState>().currentUser?.token;
    bool ok = true;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      ok = await context.read<AppState>().api.rejectFriendRequest(token, id);
    }
    if (!mounted) return;
    if (!ok && removedItem != null) {
      setState(() {
        _deletedRequestIds.remove(id);
        _requests.insert(removedIndex.clamp(0, _requests.length), removedItem);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.redAccent, content: Text('Could not reject request.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Request from $name removed'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final activeRequests = _requests
        .where((r) => !_deletedRequestIds.contains((r['senderUserId'] ?? r['id'])?.toString()))
        .where((r) => query.isEmpty || ((r['name'] ?? r['displayName'])?.toString() ?? '').toLowerCase().contains(query))
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. TOP FACEBOOK 6-TAB NAVIGATION BAR (Home, Friends, Messenger, Video, Notifications, Marketplace)
                _buildTopFacebookNavBar(),

                // 2. HEADER BAR: < Friends and Search Icon
                _buildFriendsHeaderBar(),

                // 3. HORIZONTAL FILTER PILLS (228 active, Your friends, Suggestions, Friend Near By)
                _buildFilterPillsBar(),
                const SizedBox(height: 6),

                // 4. MAIN CONTENT AREA
                Expanded(
                  child: _buildCurrentTabContent(activeRequests),
                ),
              ],
            ),
            const FloatingMiniPlayerOverlay(),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP FACEBOOK 6-TAB NAVIGATION BAR
  // ---------------------------------------------------------------------------
  Widget _buildTopFacebookNavBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE4E6EB), width: 0.8)),
      ),
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 1. Home
          _buildTopNavTab(
            icon: Icons.home_outlined,
            isSelected: false,
            onTap: () => Navigator.of(context).pop(),
          ),
          // 2. Friends (Active Tab with Blue Color and Blue Indicator Line)
          _buildTopNavTab(
            icon: Icons.people_alt,
            isSelected: true,
            onTap: () {},
          ),
          // 3. Messenger
          _buildTopNavTab(
            icon: Icons.chat_bubble_outline_rounded,
            isSelected: false,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SignalChatListScreen()),
              );
            },
          ),
          // 4. Video / Watch
          _buildTopNavTab(
            icon: Icons.ondemand_video_outlined,
            isSelected: false,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VideoFeedScreen()),
              );
            },
          ),
          // 5. Notifications
          _buildTopNavTab(
            icon: Icons.notifications_none_rounded,
            isSelected: false,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          // 6. Marketplace
          _buildTopNavTab(
            icon: Icons.storefront_outlined,
            badgeCount: null,
            isSelected: false,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MarketPlaceShellScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTopNavTab({
    required IconData icon,
    bool isSelected = false,
    int? badgeCount,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF1877F2) : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              icon,
              size: 27,
              color: isSelected ? const Color(0xFF1877F2) : const Color(0xFF65676B),
            ),
            if (badgeCount != null)
              Positioned(
                top: -5,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE41E3F),
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    '$badgeCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. HEADER BAR: < Friends and Search Icon
  // ---------------------------------------------------------------------------
  Widget _buildFriendsHeaderBar() {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: EdgeInsets.fromLTRB(canPop ? 8 : 16, 6, 16, 6),
      child: Row(
        children: [
          if (canPop) ...[
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF050505), size: 20),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: _isSearching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: const TextStyle(fontSize: 16, color: Color(0xFF050505)),
                    decoration: const InputDecoration(
                      hintText: 'Search friends & connections...',
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.black38, fontSize: 14),
                    ),
                    onChanged: (_) => setState(() {}),
                  )
                : const Text(
                    'Friends',
                    style: TextStyle(
                      color: Color(0xFF050505),
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
          ),
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: const Color(0xFF050505),
              size: 25,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. HORIZONTAL FILTER PILLS
  // ---------------------------------------------------------------------------
  Widget _buildFilterPillsBar() {
    final state = context.watch<AppState>();
    final activeCount = _apiActiveFriends.isNotEmpty
        ? _apiActiveFriends.where((u) => !_unfriendedIds.contains(u.id)).length
        : (state.users.isNotEmpty
            ? state.users.where((u) => !_unfriendedIds.contains(u.id)).length
            : _fallbackFriends.where((u) => !_unfriendedIds.contains(u.id)).length);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // 1. Online active pill
          _buildPillItem(
            tab: FriendsTabFilter.active,
            label: '$activeCount active',
            prefix: Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(right: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF22C55E),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 2. 👥 Your friends
          _buildPillItem(
            tab: FriendsTabFilter.yourFriends,
            label: 'Your friends',
            prefix: const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.people_alt, size: 16, color: Color(0xFF050505)),
            ),
          ),
          const SizedBox(width: 8),

          // 3. 💡 Suggestions
          _buildPillItem(
            tab: FriendsTabFilter.suggestions,
            label: 'Suggestions',
            prefix: const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.lightbulb_outline, size: 16, color: Color(0xFF050505)),
            ),
          ),
          const SizedBox(width: 8),

          // 4. 📍 Friend Near By (Special gradient badge with NEW tag)
          _buildNearbySpecialPill(),
        ],
      ),
    );
  }

  Widget _buildPillItem({
    required FriendsTabFilter tab,
    required String label,
    Widget? prefix,
  }) {
    final isSelected = _currentTab == tab;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_currentTab == tab) {
            _currentTab = FriendsTabFilter.requests; // Toggle back to requests
          } else {
            _currentTab = tab;
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE7F3FF) : const Color(0xFFF0F2F5),
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? Border.all(color: const Color(0xFF1877F2), width: 1.2) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (prefix != null) prefix,
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF1877F2) : const Color(0xFF050505),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 📍 Friend Near By Special Pill with NEW tag
  Widget _buildNearbySpecialPill() {
    final isSelected = _currentTab == FriendsTabFilter.nearby;

    return GestureDetector(
      onTap: () {
        setState(() {
          if (_currentTab == FriendsTabFilter.nearby) {
            _currentTab = FriendsTabFilter.requests;
          } else {
            _currentTab = FriendsTabFilter.nearby;
          }
        });
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isSelected
                    ? [const Color(0xFF00C6FF), const Color(0xFF0072FF)]
                    : [const Color(0xFF0072FF), const Color(0xFF7A22FF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0072FF).withValues(alpha: isSelected ? 0.6 : 0.3),
                  blurRadius: isSelected ? 12 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.white),
                SizedBox(width: 4),
                Text(
                  'Friend Near By',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: -6,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Text(
                'NEW',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. MAIN CONTENT AREA
  // ---------------------------------------------------------------------------
  Widget _buildCurrentTabContent(List<Map<String, dynamic>> activeRequests) {
    switch (_currentTab) {
      case FriendsTabFilter.active:
        return _buildActiveFriendsView();
      case FriendsTabFilter.yourFriends:
        return _buildYourFriendsView();
      case FriendsTabFilter.suggestions:
        return _buildSuggestionsView();
      case FriendsTabFilter.nearby:
        return _buildNearbyFriendsView();
      case FriendsTabFilter.requests:
        return _buildRequestsListView(activeRequests);
    }
  }

  // View 5: Nearby Friends View
  Widget _buildNearbyFriendsView() {
    final query = _searchController.text.trim().toLowerCase();
    final items = _apiNearbyFriends.isNotEmpty
        ? _apiNearbyFriends
        : _suggestions.map((s) => {
              ...s,
              'distanceKm': 2.4,
              'country': 'Bangladesh',
              'isOnline': true,
            }).toList();

    final filtered = items.where((u) {
      if (query.isEmpty) return true;
      final name = ((u['displayName'] ?? u['name'])?.toString() ?? '').toLowerCase();
      final country = (u['country']?.toString() ?? '').toLowerCase();
      return name.contains(query) || country.contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        // Radar Banner
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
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
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.radar_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nearby Discovery Radar',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Find and connect with people near your location in real-time',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFF38BDF8),
                  foregroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MeshNearbyRadarScreen()),
                  );
                },
                child: const Text('Live Map', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ],
          ),
        ),

        const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Text(
            'People Near You',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF050505)),
          ),
        ),

        if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                'No nearby people found within 50 km',
                style: TextStyle(color: Colors.black45, fontSize: 15),
              ),
            ),
          )
        else
          ...filtered.map((u) {
            final id = (u['id'] ?? u['userId'])?.toString() ?? '';
            final name = (u['displayName'] ?? u['name'])?.toString() ?? 'Nearby User';
            final avatar = (u['avatarUrl'] ?? u['avatar'])?.toString() ?? '';
            final distance = u['distanceKm'] != null ? '${u['distanceKm']} km away' : 'Nearby';
            final country = (u['country'] ?? 'Bangladesh').toString();
            final isOnline = u['isOnline'] == true;
            final isVerified = u['isVerified'] == true;
            final reqStatus = (u['friendRequestStatus'] ?? 'None').toString();
            final isSent = _sentSuggestionIds.contains(id) || reqStatus == 'Sent';

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (id.isNotEmpty) {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => UserProfileScreen(userId: id)),
                              );
                            }
                          },
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: const Color(0xFFE2E8F0),
                            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                            child: avatar.isEmpty ? const Icon(Icons.person, color: Color(0xFF64748B)) : null,
                          ),
                        ),
                        if (isOnline)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                      ],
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
                                  name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.verified, color: Color(0xFF1877F2), size: 14),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on, color: Color(0xFF059669), size: 11),
                                    const SizedBox(width: 2),
                                    Text(
                                      distance,
                                      style: const TextStyle(
                                        color: Color(0xFF059669),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                country,
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isSent)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF1877F2),
                          side: const BorderSide(color: Color(0xFF1877F2)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        onPressed: () => _toggleSuggestionRequest(id, name),
                        child: const Text('Requested', style: TextStyle(fontSize: 12)),
                      )
                    else
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1877F2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        onPressed: () => _toggleSuggestionRequest(id, name),
                        icon: const Icon(Icons.person_add, size: 15),
                        label: const Text('Add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // View 1: Default Friend Requests
  Widget _buildRequestsListView(List<Map<String, dynamic>> activeRequests) {
    final baseCount = _loadedFromApi ? _requests.length : _requests.length;
    final pendingCount = (baseCount - _acceptedRequestIds.length - _deletedRequestIds.length)
        .clamp(0, 9999);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Section Title: Friend requests (N)   Suggestions
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Friend requests ($pendingCount)',
                  style: const TextStyle(
                    color: Color(0xFF050505),
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (_searchController.text.isNotEmpty) {
                      _searchController.clear();
                      _isSearching = false;
                    } else {
                      _currentTab = FriendsTabFilter.suggestions;
                    }
                  });
                },
                child: Text(
                  _searchController.text.isNotEmpty ? 'Show all' : 'Suggestions',
                  style: const TextStyle(
                    color: Color(0xFF1877F2),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (activeRequests.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No pending friend requests',
                style: TextStyle(color: Colors.black45, fontSize: 15),
              ),
            ),
          )
        else
          ...activeRequests.map((request) => _buildRequestItem(request)),
      ],
    );
  }

  Widget _buildRequestItem(Map<String, dynamic> req) {
    final id = (req['senderUserId'] ?? req['id'])?.toString() ?? '';
    final name = (req['name'] ?? req['displayName'])?.toString() ?? 'User';
    final time = req['time']?.toString() ?? 'Recent';
    final rawAvatar = (req['avatar'] ?? req['avatarUrl'])?.toString() ?? '';
    final avatar = rawAvatar.contains('pravatar.cc') ? '' : rawAvatar;
    final mutualCount = (req['mutualCount'] ?? req['mutualFriendsCount'] as num?)?.toInt() ?? 0;
    final mutualAvatars = (req['mutualAvatars'] is List)
        ? (req['mutualAvatars'] as List).map((x) => x.toString()).toList()
        : <String>[];
    final hasStoryRing = req['hasStoryRing'] == true;
    final isAccepted = _acceptedRequestIds.contains(id);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UserProfileScreen(userId: id),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar (with colorful story ring if hasStoryRing, like Alteen Islam)
            if (hasStoryRing)
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF1877F2), Color(0xFFE1306C), Color(0xFFF77737)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 35.5,
                    backgroundColor: const Color(0xFFE4E6EB),
                    backgroundImage: avatar.trim().isNotEmpty ? NetworkImage(avatar) : null,
                    child: avatar.trim().isEmpty
                        ? const Icon(Icons.person_rounded, color: Color(0xFF64748B), size: 32)
                        : null,
                  ),
                ),
              )
            else
              CircleAvatar(
                radius: 40,
                backgroundColor: const Color(0xFFE4E6EB),
                backgroundImage: avatar.trim().isNotEmpty ? NetworkImage(avatar) : null,
                child: avatar.trim().isEmpty
                    ? const Icon(Icons.person_rounded, color: Color(0xFF64748B), size: 36)
                    : null,
              ),
            const SizedBox(width: 14),

            // User Info & Action Buttons
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and Timestamp Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Color(0xFF050505),
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Color(0xFF65676B),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Mutual Friends Row
                  if (mutualCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          if (mutualAvatars.isNotEmpty)
                            SizedBox(
                              width: 32,
                              height: 18,
                              child: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 9,
                                    backgroundImage: NetworkImage(mutualAvatars[0]),
                                  ),
                                  if (mutualAvatars.length > 1)
                                    Positioned(
                                      left: 10,
                                      child: CircleAvatar(
                                        radius: 9,
                                        backgroundColor: Colors.white,
                                        child: CircleAvatar(
                                          radius: 8,
                                          backgroundImage: NetworkImage(mutualAvatars[1]),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          const SizedBox(width: 4),
                          Text(
                            '$mutualCount mutual friends',
                            style: const TextStyle(
                              color: Color(0xFF65676B),
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const SizedBox(height: 6),

                  // Action Buttons: Confirm & Delete (or Request Accepted)
                  if (isAccepted)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F3FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check, color: Color(0xFF1877F2), size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Request accepted',
                              style: TextStyle(
                                color: Color(0xFF1877F2),
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        // Confirm Button (Blue)
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1877F2),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => _confirmRequest(id, name),
                              child: const Text(
                                'Confirm',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Delete Button (Light Grey)
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFE4E6EB),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => _deleteRequest(id, name),
                              child: const Text(
                                'Delete',
                                style: TextStyle(
                                  color: Color(0xFF050505),
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // View 2: Active / Online Friends
  Widget _buildActiveFriendsView() {
    final state = context.watch<AppState>();
    final query = _searchController.text.trim().toLowerCase();
    final sourceUsers = _apiActiveFriends.isNotEmpty
        ? _apiActiveFriends
        : (state.users.isNotEmpty ? state.users : _fallbackFriends);
    final users = sourceUsers
        .where((u) => !_unfriendedIds.contains(u.id))
        .where((u) => query.isEmpty || u.displayName.toLowerCase().contains(query))
        .toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Online Friends (Active Now)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF050505)),
          ),
        ),
        ...users.map((u) => ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundImage: NetworkImage(u.avatarUrl ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80'),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              title: Text(u.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              subtitle: const Text('Active now', style: TextStyle(color: Color(0xFF22C55E), fontSize: 13)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF1877F2)),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(remoteUser: u)));
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.call_outlined, color: Color(0xFF1877F2)),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen.outgoing(remoteUser: u, isVideo: false)));
                    },
                  ),
                ],
              ),
            )),
      ],
    );
  }

  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Sort Friends By', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.sort, color: Color(0xFF1877F2)),
                title: const Text('Default Order'),
                trailing: _friendsSortOrder == 'Default' ? const Icon(Icons.check, color: Color(0xFF1877F2)) : null,
                onTap: () {
                  setState(() => _friendsSortOrder = 'Default');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.schedule, color: Color(0xFF1877F2)),
                title: const Text('Recently Added'),
                trailing: _friendsSortOrder == 'Recently Added' ? const Icon(Icons.check, color: Color(0xFF1877F2)) : null,
                onTap: () {
                  setState(() => _friendsSortOrder = 'Recently Added');
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.sort_by_alpha, color: Color(0xFF1877F2)),
                title: const Text('Name (A-Z)'),
                trailing: _friendsSortOrder == 'Name (A-Z)' ? const Icon(Icons.check, color: Color(0xFF1877F2)) : null,
                onTap: () {
                  setState(() => _friendsSortOrder = 'Name (A-Z)');
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // View 3: Your Friends List
  Widget _buildYourFriendsView() {
    final state = context.watch<AppState>();
    final query = _searchController.text.trim().toLowerCase();
    final sourceUsers = _apiFriends.isNotEmpty
        ? _apiFriends
        : (state.users.isNotEmpty ? state.users : _fallbackFriends);
    var users = List<AppUser>.from(
      sourceUsers
          .where((u) => !_unfriendedIds.contains(u.id))
          .where((u) => query.isEmpty || u.displayName.toLowerCase().contains(query)),
    );
    if (_friendsSortOrder == 'Recently Added') {
      users = users.reversed.toList();
    } else if (_friendsSortOrder == 'Name (A-Z)') {
      users.sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Your Friends (${users.length + _acceptedRequestIds.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF050505)),
            ),
            TextButton(
              onPressed: _showSortDialog,
              child: Text('Sort by: $_friendsSortOrder', style: const TextStyle(color: Color(0xFF1877F2))),
            ),
          ],
        ),
        ...users.map((u) => ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
              leading: CircleAvatar(
                radius: 26,
                backgroundImage: NetworkImage(u.avatarUrl ?? 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80'),
              ),
              title: Text(u.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              subtitle: const Text('Friends', style: TextStyle(color: Color(0xFF65676B), fontSize: 13)),
              trailing: IconButton(
                icon: const Icon(Icons.more_horiz, color: Color(0xFF65676B)),
                onPressed: () {
                  _showFriendOptionsModal(u);
                },
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => UserProfileScreen(userId: u.id)),
                );
              },
            )),
      ],
    );
  }

  // View 4: Suggestions View
  Widget _buildSuggestionsView() {
    final query = _searchController.text.trim().toLowerCase();
    final filteredSuggestions = _suggestions.where((sug) {
      if (query.isEmpty) return true;
      final name = ((sug['name'] ?? sug['displayName'])?.toString() ?? '').toLowerCase();
      return name.contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'People you may know',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF050505)),
          ),
        ),
        if (filteredSuggestions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                'No suggestions found',
                style: TextStyle(color: Colors.black45, fontSize: 15),
              ),
            ),
          )
        else
          ...filteredSuggestions.map((sug) {
              final avatar = (sug['avatar'] ?? sug['avatarUrl'])?.toString() ?? 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=200&q=80';
              final name = (sug['name'] ?? sug['displayName'])?.toString() ?? 'User';
              final mutualCount = (sug['mutualCount'] ?? sug['mutualFriendsCount'] as num?)?.toInt() ?? 0;
              final sugId = (sug['id'])?.toString() ?? name;
              final isRequestSent = _sentSuggestionIds.contains(sugId);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: const Color(0xFFE4E6EB),
                      backgroundImage: avatar.trim().isNotEmpty ? NetworkImage(avatar) : null,
                      child: avatar.trim().isEmpty
                          ? const Icon(Icons.person_rounded, color: Color(0xFF64748B), size: 32)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isRequestSent ? 'Friend request sent' : '$mutualCount mutual friends',
                            style: TextStyle(
                              color: isRequestSent ? const Color(0xFF1877F2) : const Color(0xFF65676B),
                              fontSize: 13,
                              fontWeight: isRequestSent ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isRequestSent)
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE7F3FF),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF93C5FD)),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.check_circle_rounded, color: Color(0xFF1877F2), size: 17),
                                        SizedBox(width: 6),
                                        Text(
                                          'Request sent',
                                          style: TextStyle(
                                            color: Color(0xFF1877F2),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 36,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFE4E6EB),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: () => _toggleSuggestionRequest(sugId, name),
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(color: Color(0xFF050505), fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF1877F2),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () => _toggleSuggestionRequest(sugId, name),
                                      child: const Text('Add friend', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 36,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFFE4E6EB),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _suggestions.removeWhere((x) => x['id'] == sug['id']);
                                        });
                                      },
                                      child: const Text('Remove', style: TextStyle(color: Color(0xFF050505), fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
      ],
    );
  }

  void _showFriendOptionsModal(AppUser user) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: Text('Message ${user.displayName}'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(remoteUser: user)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('View profile'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(userId: user.id)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove_outlined, color: Colors.red),
              title: Text('Unfriend ${user.displayName}', style: const TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(ctx);
                final appState = context.read<AppState>();
                final token = appState.currentUser?.token;
                setState(() => _unfriendedIds.add(user.id));
                bool ok = true;
                if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                  ok = await appState.api.unfriend(token, user.id);
                }
                if (!mounted) return;
                if (!ok) {
                  setState(() => _unfriendedIds.remove(user.id));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(backgroundColor: Colors.redAccent, content: Text('Could not unfriend right now.')),
                  );
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Unfriended ${user.displayName}')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static final List<AppUser> _fallbackFriends = [];
}
