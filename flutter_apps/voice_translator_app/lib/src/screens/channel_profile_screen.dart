import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class ChannelProfileScreen extends StatefulWidget {
  final String? channelId;

  const ChannelProfileScreen({super.key, this.channelId});

  @override
  State<ChannelProfileScreen> createState() => _ChannelProfileScreenState();
}

class _ChannelProfileScreenState extends State<ChannelProfileScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;
  ChannelModel? _channel;
  bool _isLoading = true;
  bool _isSubscribed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    _loadChannel();
  }

  Future<void> _loadChannel() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      if (widget.channelId == null) {
        _channel = await _api.fetchMyChannel(token);
      } else {
        _channel = await _api.fetchChannelDetails(widget.channelId!, token: token);
      }
      if (mounted) {
        setState(() {
          _isSubscribed = _channel?.isSubscribed ?? false;
          _isLoading = false;
        });
      }
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  String _bellPreference = 'ALL';

  void _showBellPreferenceSheet() {
    final name = _channel?.name ?? 'Channel';
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active, color: Colors.amber, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$name - Notifications',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active, color: Colors.amber),
                title: const Text('All (Every Video)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                subtitle: const Text('Automatically receive notifications whenever a new video is posted', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellPreference == 'ALL' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellPreference = 'ALL');
                  final tok = Provider.of<AppState>(context, listen: false).currentUser?.token;
                  if (tok != null && !tok.startsWith('demo-') && _channel != null) {
                    _api.setBellPreference(channelId: _channel!.id, bellPreference: 'ALL', token: tok);
                  }
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: const Color(0xFF10B981), content: Text('🔔 All video notifications enabled for $name!')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_none, color: Colors.white70),
                title: const Text('Personalized', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Occasional notifications based on recommendations', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellPreference == 'PERSONALIZED' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellPreference = 'PERSONALIZED');
                  final tok = Provider.of<AppState>(context, listen: false).currentUser?.token;
                  if (tok != null && !tok.startsWith('demo-') && _channel != null) {
                    _api.setBellPreference(channelId: _channel!.id, bellPreference: 'PERSONALIZED', token: tok);
                  }
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Notifications set to Personalized for $name')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_off_outlined, color: Colors.white54),
                title: const Text('None', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Turn off all video notifications from this channel', style: TextStyle(color: Colors.white54, fontSize: 12)),
                trailing: _bellPreference == 'NONE' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  setState(() => _bellPreference = 'NONE');
                  final tok = Provider.of<AppState>(context, listen: false).currentUser?.token;
                  if (tok != null && !tok.startsWith('demo-') && _channel != null) {
                    _api.setBellPreference(channelId: _channel!.id, bellPreference: 'NONE', token: tok);
                  }
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('🔕 Notifications turned off for $name')),
                  );
                },
              ),
              const Divider(color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.person_remove_outlined, color: Colors.redAccent),
                title: const Text('Stop Supporting Channel', style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  _toggleSubscription();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSubscription() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    final becomingSubscribed = !_isSubscribed;
    setState(() {
      _isSubscribed = becomingSubscribed;
      if (becomingSubscribed) {
        _bellPreference = 'ALL';
      }
    });

    if (becomingSubscribed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF10B981),
          content: Text('🔔 Supporting ${_channel?.name ?? "Channel"}! You will automatically receive notifications for every new video.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stopped supporting ${_channel?.name ?? "Channel"}')),
      );
    }

    if (token != null && _channel != null) {
      final res = await _api.toggleSubscribe(token, _channel!.id);
      if (res == null && mounted) {
        setState(() => _isSubscribed = !_isSubscribed);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update subscription status')),
        );
      } else if (res != null && mounted && res['isSubscribed'] != null) {
        setState(() => _isSubscribed = res['isSubscribed'] == true);
      }
    }
  }

  void _showMembershipDialog(String channelName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Join $channelName', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Support this creator and get exclusive perks & live badges', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cosmicAccentCyan.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars, color: AppTheme.cosmicAccentCyan, size: 28),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Cosmic VIP Tier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          Text('Custom badges, members-only live chat & priority translation', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text('\$2.99/mo', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cosmicAccentCyan,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Joined $channelName VIP Tier! Welcome 🎉')),
                    );
                  },
                  child: const Text('Join Membership', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _channel == null) {
      return const Scaffold(
        backgroundColor: AppTheme.cosmicBackground,
        body: Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple)),
      );
    }
    final channel = _channel ??
        ChannelModel(
          id: 'sample-ch-1',
          userId: 'user-1',
          name: 'Creator Channel',
          handle: '@channel',
          description: 'Channel details unavailable offline.',
          avatarUrl: '',
          coverPhotoUrl: '',
          category: 'General',
          isVerified: false,
          subscribersCount: 0,
          videosCount: 0,
          shortsCount: 0,
          liveCount: 0,
          createdAt: DateTime.now(),
        );

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(channel.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Channel Banner
                  (channel.coverPhotoUrl != null && channel.coverPhotoUrl!.isNotEmpty)
                      ? Image.network(
                          channel.coverPhotoUrl!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(height: 140, color: AppTheme.cosmicCardBg),
                        )
                      : Container(
                          height: 140,
                          width: double.infinity,
                          decoration: const BoxDecoration(gradient: AppTheme.purpleGradient),
                        ),
                  const SizedBox(height: 12),

                  // Channel Avatar, Name, Handle, Subscribers
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Builder(builder: (_) {
                          final av = (channel.avatarUrl ?? '').trim();
                          final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
                          final initial = channel.name.trim().isNotEmpty ? channel.name.trim()[0].toUpperCase() : 'C';
                          return CircleAvatar(
                            radius: 36,
                            backgroundColor: AppTheme.cosmicAccentPurple,
                            backgroundImage: validAv ? NetworkImage(av) : null,
                            onBackgroundImageError: validAv ? (_, __) {} : null,
                            child: validAv ? null : Text(initial, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                          );
                        }),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      channel.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  if (channel.isVerified) ...[
                                    const SizedBox(width: 4),
                                    const Icon(Icons.verified, color: AppTheme.cosmicAccentCyan, size: 16),
                                  ],
                                ],
                              ),
                              Text(channel.handle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              Text(
                                '${channel.subscribersCount} subscribers • ${channel.videosCount} videos',
                                style: const TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Description snippet
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      channel.description ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Subscribe & Join Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isSubscribed ? Colors.white24 : AppTheme.cosmicAccentPurple,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                            onPressed: _toggleSubscription,
                            child: Text(
                              _isSubscribed ? 'Supporting' : 'Support',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ),
                        if (_isSubscribed) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: _showBellPreferenceSheet,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Icon(
                                _bellPreference == 'NONE'
                                    ? Icons.notifications_off_outlined
                                    : Icons.notifications_active,
                                color: _bellPreference == 'NONE' ? Colors.white54 : Colors.amber,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.cosmicAccentCyan),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () => _showMembershipDialog(channel.name),
                          child: const Text('Join', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _ChannelTabDelegate(
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  indicatorColor: AppTheme.cosmicAccentPurple,
                  labelColor: AppTheme.cosmicAccentPurple,
                  unselectedLabelColor: Colors.white54,
                  tabs: const [
                    Tab(text: 'Home'),
                    Tab(text: 'Videos'),
                    Tab(text: 'Shorts'),
                    Tab(text: 'Live'),
                    Tab(text: 'Posts'),
                    Tab(text: 'Playlists'),
                    Tab(text: 'About'),
                  ],
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // 1. Home Tab
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Featured Video', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80',
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('How Gemini Live Real-Time Voice Translation Works', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),

            // 2. Videos Tab
            ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: 4,
              itemBuilder: (context, index) {
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network('https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=600&q=80', width: 100, height: 60, fit: BoxFit.cover),
                  ),
                  title: Text('Voice Translation Tutorial #$index', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  subtitle: const Text('14K views • 2 weeks ago', style: TextStyle(color: Colors.white54, fontSize: 10)),
                );
              },
            ),

            // 3. Shorts Tab
            GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.6, crossAxisSpacing: 8, mainAxisSpacing: 8),
              itemCount: 6,
              itemBuilder: (context, index) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network('https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80', fit: BoxFit.cover),
                );
              },
            ),

            // 4. Live Tab
            const Center(child: Text('Live streams from this creator will appear here.', style: TextStyle(color: Colors.white54, fontSize: 12))),

            // 5. Posts Tab
            const Center(child: Text('Community posts from this channel.', style: TextStyle(color: Colors.white54, fontSize: 12))),

            // 6. Playlists Tab
            const Center(child: Text('Created playlists will appear here.', style: TextStyle(color: Colors.white54, fontSize: 12))),

            // 7. About Tab
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Channel Details', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 12),
                  Text('Category: ${channel.category}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('Joined: ${channel.createdAt.year}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('Verified Creator: ${channel.isVerified ? "Yes" : "No"}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChannelTabDelegate extends SliverPersistentHeaderDelegate {
  _ChannelTabDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppTheme.cosmicBackground,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_ChannelTabDelegate oldDelegate) {
    return false;
  }
}
