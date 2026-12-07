import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import 'full_video_player_screen.dart';
import 'user_profile_screen.dart';
import 'shorts_feed_screen.dart';
import 'live_stream_viewer_screen.dart';
import 'channel_profile_screen.dart';
import 'chat_screen.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;
  SearchResultModel? _searchResult;
  bool _isLoading = false;
  final List<String> _trendingTags = ['#VoiceTranslator', '#GeminiLive', '#Bangladesh', '#TechLive', '#ShortsReels'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final res = await _api.searchGlobal(query.trim(), token: appState.currentUser?.token);
    if (mounted) {
      setState(() {
        _searchResult = res;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Search phone number, people, videos, posts...',
            hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
            border: InputBorder.none,
          ),
          onChanged: (val) {
            if (val.replaceAll(RegExp(r'\D'), '').length >= 6) {
              _performSearch(val);
            }
          },
          onSubmitted: _performSearch,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppTheme.cosmicAccentCyan),
            onPressed: () => _performSearch(_searchController.text),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.cosmicAccentPurple,
          labelColor: AppTheme.cosmicAccentPurple,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'People'),
            Tab(text: 'Channels'),
            Tab(text: 'Posts'),
            Tab(text: 'Shorts'),
            Tab(text: 'Videos'),
            Tab(text: 'Live'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
          : _searchResult == null
              ? _buildTrendingSection()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAllTab(),
                    _buildPeopleTab(),
                    _buildChannelsTab(),
                    _buildPostsTab(),
                    _buildShortsTab(),
                    _buildVideosTab(),
                    _buildLiveTab(),
                  ],
                ),
    );
  }

  Widget _buildTrendingSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🔥 Trending Searches & Hashtags', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _trendingTags.map((tag) {
              return ActionChip(
                backgroundColor: AppTheme.cosmicCardBg,
                label: Text(tag, style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
                onPressed: () {
                  _searchController.text = tag;
                  _performSearch(tag);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAllTab() {
    final rawQuery = _searchController.text.trim();
    final digitsOnly = rawQuery.replaceAll(RegExp(r'\D'), '');
    final isPhoneSearch = digitsOnly.length >= 6;
    final queryText = rawQuery.toLowerCase().replaceAll('@', '');
    AppUser? exactMatch;
    if (queryText.isNotEmpty && _searchResult!.people.isNotEmpty) {
      final first = _searchResult!.people.first;
      final handle = first.username?.toLowerCase().replaceAll('@', '') ?? '';
      if (handle == queryText) {
        exactMatch = first;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isPhoneSearch) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981), width: 1.3),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.phone_forwarded_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Direct Number Chat: $rawQuery',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Instant WhatsApp / Imo style direct messaging & calling',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  onPressed: () {
                    final targetUser = AppUser(
                      id: 'phone_$digitsOnly',
                      displayName: 'User ($rawQuery)',
                      email: '$digitsOnly@skayhigh.com',
                      username: rawQuery,
                      preferredSourceLanguage: 'en-US',
                      preferredTargetLanguage: 'en-US',
                    );
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatScreen(remoteUser: targetUser)),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 15),
                  label: const Text('Chat Now', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
        if (exactMatch != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF281353), Color(0xFF14112E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cosmicAccentCyan, width: 1.2),
            ),
            child: Row(
              children: [
                Builder(builder: (_) {
                  final av = (exactMatch!.avatarUrl ?? '').trim();
                  final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
                  final initChar = exactMatch.displayName.trim().isNotEmpty ? exactMatch.displayName.trim()[0].toUpperCase() : 'U';
                  return CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.cosmicAccentPurple,
                    backgroundImage: validAv ? NetworkImage(av) : null,
                    onBackgroundImageError: validAv ? (_, __) {} : null,
                    child: validAv ? null : Text(initChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  );
                }),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(exactMatch.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          if (exactMatch.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified, color: AppTheme.cosmicAccentCyan, size: 14),
                          ],
                        ],
                      ),
                      Text(exactMatch.username ?? '@$queryText', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12, fontWeight: FontWeight.bold)),
                      if (exactMatch.profession != null)
                        Text(exactMatch.profession!, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cosmicAccentPurple,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfileScreen(userId: exactMatch!.id)));
                  },
                  child: const Text('View', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
        if (_searchResult!.people.isNotEmpty) ...[
          const Text('People', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ..._searchResult!.people.take(3).map((u) => _buildUserTile(u)),
          const SizedBox(height: 16),
        ],
        if (_searchResult!.videos.isNotEmpty) ...[
          const Text('Videos', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 8),
          ..._searchResult!.videos.take(3).map((v) => _buildVideoTile(v)),
        ],
      ],
    );
  }

  Widget _buildPeopleTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResult!.people.length,
      itemBuilder: (context, index) => _buildUserTile(_searchResult!.people[index]),
    );
  }

  Widget _buildChannelsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResult!.channels.length,
      itemBuilder: (context, index) {
        final ch = _searchResult!.channels[index];
        return ListTile(
          leading: Builder(builder: (_) {
            final av = (ch.avatarUrl ?? '').trim();
            final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
            final initChar = ch.name.trim().isNotEmpty ? ch.name.trim()[0].toUpperCase() : 'C';
            return CircleAvatar(
              radius: 20,
              backgroundColor: AppTheme.cosmicAccentPurple,
              backgroundImage: validAv ? NetworkImage(av) : null,
              onBackgroundImageError: validAv ? (_, __) {} : null,
              child: validAv ? null : Text(initChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            );
          }),
          title: Text(ch.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          subtitle: Text('${ch.subscribersCount} subscribers • ${ch.handle}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
          trailing: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            onPressed: () async {
              final token = context.read<AppState>().currentUser?.token;
              if (token != null) {
                await _api.toggleSubscribe(token, ch.id);
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Support updated for ${ch.name}')),
                );
              }
            },
            child: const Text('Support', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ChannelProfileScreen(channelId: ch.id)),
            );
          },
        );
      },
    );
  }

  Widget _buildPostsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResult!.posts.length,
      itemBuilder: (context, index) {
        final p = _searchResult!.posts[index];
        return Card(
          color: AppTheme.cosmicCardBg,
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(p.content, style: const TextStyle(color: Colors.white, fontSize: 13)),
          ),
        );
      },
    );
  }

  Widget _buildShortsTab() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.6, crossAxisSpacing: 8, mainAxisSpacing: 8),
      itemCount: _searchResult!.shorts.length,
      itemBuilder: (context, index) {
        final s = _searchResult!.shorts[index];
        return InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ShortsFeedScreen(
                  initialIndex: index,
                  preloadedShorts: _searchResult!.shorts,
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(s.thumbnailUrl, fit: BoxFit.cover),
          ),
        );
      },
    );
  }

  Widget _buildVideosTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResult!.videos.length,
      itemBuilder: (context, index) => _buildVideoTile(_searchResult!.videos[index]),
    );
  }

  Widget _buildLiveTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _searchResult!.liveStreams.length,
      itemBuilder: (context, index) {
        final live = _searchResult!.liveStreams[index];
        return ListTile(
          leading: const Icon(Icons.sensors, color: Colors.redAccent),
          title: Text(live.title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          subtitle: Text('${live.viewersCount} watching • ${live.hostName}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => LiveStreamViewerScreen(liveStream: live)),
            );
          },
        );
      },
    );
  }

  Widget _buildUserTile(AppUser u) {
    return ListTile(
      leading: Builder(builder: (_) {
        final av = (u.avatarUrl ?? '').trim();
        final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
        final initChar = u.displayName.trim().isNotEmpty ? u.displayName.trim()[0].toUpperCase() : 'U';
        return CircleAvatar(
          radius: 20,
          backgroundColor: AppTheme.cosmicAccentPurple,
          backgroundImage: validAv ? NetworkImage(av) : null,
          onBackgroundImageError: validAv ? (_, __) {} : null,
          child: validAv ? null : Text(initChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        );
      }),
      title: Row(
        children: [
          Text(u.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          if (u.isVerified) ...[
            const SizedBox(width: 4),
            const Icon(Icons.verified, color: AppTheme.cosmicAccentCyan, size: 14),
          ],
        ],
      ),
      subtitle: Row(
        children: [
          Text(u.username ?? '', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Text('• ${u.followersCount} subscribers', style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ],
      ),
      trailing: u.profession != null
          ? Text(u.profession!, style: const TextStyle(color: Colors.white38, fontSize: 10))
          : null,
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfileScreen(userId: u.id)));
      },
    );
  }

  Widget _buildVideoTile(FullVideoModel v) {
    return ListTile(
      leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(v.thumbnailUrl, width: 90, height: 55, fit: BoxFit.cover)),
      title: Text(v.title, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      subtitle: Text('${v.viewsCount} views • ${v.duration}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => FullVideoPlayerScreen(video: v)));
      },
    );
  }
}
