import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import 'full_video_player_screen.dart';

class VideoSearchSeriesScreen extends StatefulWidget {
  final String? initialQuery;

  const VideoSearchSeriesScreen({super.key, this.initialQuery});

  @override
  State<VideoSearchSeriesScreen> createState() => _VideoSearchSeriesScreenState();
}

class _VideoSearchSeriesScreenState extends State<VideoSearchSeriesScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  String _selectedFilter = 'All'; // 'All', 'Videos', 'Series', 'Playlists'
  final List<String> _filters = ['All', 'Videos', 'Series', 'Playlists'];

  DramaSeriesModel? _dramaSeries;
  final List<String> _recentSearches = [
    'Money Rules the World',
    'Money Rules the World Episode 6',
    'Money Rules the World Drama',
    'Bachelor Point Season 4',
    'Action Thriller Series 2026',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _searchController.text = widget.initialQuery!;
      _performSearch(widget.initialQuery!);
    } else {
      // Default to search drama series matching user mockup
      _searchController.text = 'Money Rules the World';
      _performSearch('Money Rules the World');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;

    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);

    // Call backend API with tab=Videos to ensure ONLY video results return
    final res = await _api.searchGlobal(q, tab: 'Videos', token: appState.currentUser?.token);

    if (mounted) {
      if (res != null && res.seriesResult != null) {
        setState(() {
          _dramaSeries = res.seriesResult;
          _isLoading = false;
        });
      } else {
        // Fallback / High-Fidelity Drama Series Mock matching Screen 4 of user design
        final seriesEpisodes = _generateMockDramaEpisodes(q);
        final relatedVideos = _generateMockRelatedVideos(q);

        setState(() {
          _dramaSeries = DramaSeriesModel(
            seriesName: 'Money Rules the World',
            bannerUrl: 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80',
            creatorName: 'Drama Hub',
            creatorAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
            totalEpisodes: 10,
            episodes: seriesEpisodes,
            relatedVideos: relatedVideos,
          );
          _isLoading = false;
        });
      }
    }
  }

  List<FullVideoModel> _generateMockDramaEpisodes(String query) {
    const creatorName = 'Drama Hub';
    const creatorAvatar = 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80';

    final episodesData = [
      {'ep': 'Episode 1', 'dur': '16:42', 'views': '1.2M', 'time': '3 days ago', 'thumb': 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 2', 'dur': '17:56', 'views': '980K', 'time': '3 days ago', 'thumb': 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 3', 'dur': '15:32', 'views': '856K', 'time': '4 days ago', 'thumb': 'https://images.unsplash.com/photo-1475721027785-f74eccf877e2?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 4', 'dur': '15:20', 'views': '742K', 'time': '4 days ago', 'thumb': 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 5', 'dur': '18:10', 'views': '680K', 'time': '5 days ago', 'thumb': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 6', 'dur': '17:40', 'views': '610K', 'time': '6 days ago', 'thumb': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 7', 'dur': '16:15', 'views': '590K', 'time': '1 week ago', 'thumb': 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 8', 'dur': '18:05', 'views': '540K', 'time': '1 week ago', 'thumb': 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 9', 'dur': '19:20', 'views': '510K', 'time': '2 weeks ago', 'thumb': 'https://images.unsplash.com/photo-1524712245354-2c4e5e7121c0?auto=format&fit=crop&w=800&q=80'},
      {'ep': 'Episode 10', 'dur': '22:45', 'views': '890K', 'time': '2 weeks ago', 'thumb': 'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=800&q=80'},
    ];

    return List.generate(episodesData.length, (i) {
      final item = episodesData[i];
      return FullVideoModel(
        id: 'ep-${i + 1}',
        authorId: 'creator-drama-hub',
        authorName: creatorName,
        authorAvatar: creatorAvatar,
        channelName: creatorName,
        title: 'Money Rules the World | ${item['ep']}',
        description: 'Official ${item['ep']} of Money Rules the World drama series. Stream in 4K Ultra HD on SkayHigh.',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
        thumbnailUrl: item['thumb']!,
        duration: item['dur']!,
        viewsCount: int.tryParse(item['views']!.replaceAll(RegExp(r'[^0-9]'), '')) ?? 100000,
        likesCount: 45000,
        commentsCount: 1200,
        sharesCount: 850,
        createdAt: DateTime.now().subtract(Duration(days: i + 1)),
        seriesName: 'Money Rules the World',
        episodeNumber: i + 1,
        episodeLabel: item['ep'],
      );
    });
  }

  List<FullVideoModel> _generateMockRelatedVideos(String query) {
    const creatorName = 'Drama Hub';
    const creatorAvatar = 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80';

    return [
      FullVideoModel(
        id: 'rel-bts-1',
        authorId: 'creator-drama-hub',
        authorName: creatorName,
        authorAvatar: creatorAvatar,
        channelName: creatorName,
        title: 'Money Rules the World | Behind the Scenes',
        description: 'Exclusive backstage access and bloopers from the cast.',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1485846234645-a62644f84728?auto=format&fit=crop&w=800&q=80',
        duration: '04:22',
        viewsCount: 432000,
        likesCount: 32000,
        commentsCount: 890,
        sharesCount: 240,
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
      FullVideoModel(
        id: 'rel-trailer-2',
        authorId: 'creator-drama-hub',
        authorName: creatorName,
        authorAvatar: creatorAvatar,
        channelName: creatorName,
        title: 'Money Rules the World | Official Trailer',
        description: 'Official blockbuster trailer of Money Rules the World.',
        category: 'Drama',
        videoUrl: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4',
        thumbnailUrl: 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?auto=format&fit=crop&w=800&q=80',
        duration: '02:15',
        viewsCount: 520000,
        likesCount: 41000,
        commentsCount: 1120,
        sharesCount: 530,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];
  }

  void _playAllSeries() {
    if (_dramaSeries == null || _dramaSeries!.episodes.isEmpty) return;

    final firstEpisode = _dramaSeries!.episodes.first;
    final remainingEpisodes = _dramaSeries!.episodes.skip(1).toList();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullVideoPlayerScreen(
          video: firstEpisode,
          playlistQueue: remainingEpisodes,
        ),
      ),
    );
  }

  void _playEpisode(int index) {
    if (_dramaSeries == null || index >= _dramaSeries!.episodes.length) return;

    final targetEpisode = _dramaSeries!.episodes[index];
    final remainingEpisodes = _dramaSeries!.episodes.sublist(index + 1);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullVideoPlayerScreen(
          video: targetEpisode,
          playlistQueue: remainingEpisodes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark YouTube/Moodko Slate
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: Colors.white60, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  autofocus: false,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'Search series or episode title...',
                    hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onSubmitted: _performSearch,
                ),
              ),
              if (_searchController.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  child: const Icon(Icons.close, color: Colors.white60, size: 18),
                ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.mic, color: Color(0xFF00C6FF)),
            tooltip: 'Voice Search',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Voice search active: "Money Rules the World"')),
              );
              _performSearch('Money Rules the World');
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              itemBuilder: (context, idx) {
                final f = _filters[idx];
                final isSel = _selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f, style: TextStyle(color: isSel ? Colors.white : Colors.white70, fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                    selected: isSel,
                    selectedColor: const Color(0xFF2563EB),
                    backgroundColor: const Color(0xFF0F172A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: isSel ? const Color(0xFF2563EB) : Colors.white24)),
                    onSelected: (val) {
                      if (val) setState(() => _selectedFilter = f);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00C6FF)))
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: [
                // 1. Featured Drama Series Banner Card (Exact Screen 4)
                if (_dramaSeries != null) ...[
                  _buildDramaSeriesBannerCard(),
                  const SizedBox(height: 16),

                  // 2. Ordered Episodes List (পর্ব ১, পর্ব ২, পর্ব ৩...)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Episodes (${_dramaSeries!.episodes.length} Episodes)',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: _playAllSeries,
                        icon: const Icon(Icons.play_circle_fill, color: Color(0xFF00C6FF), size: 18),
                        label: const Text('Play All', style: TextStyle(color: Color(0xFF00C6FF), fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  ...List.generate(_dramaSeries!.episodes.length, (index) {
                    final ep = _dramaSeries!.episodes[index];
                    return _buildEpisodeListItem(ep, index);
                  }),

                  const SizedBox(height: 20),

                  // 3. Other Related Videos Section
                  if (_dramaSeries!.relatedVideos.isNotEmpty) ...[
                    const Text(
                      'Other Related Videos',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    ..._dramaSeries!.relatedVideos.map((rel) => _buildRelatedVideoTile(rel)),
                  ],
                ] else ...[
                  // Empty state / Search suggestions
                  _buildSearchSuggestionsView(),
                ],
                const SizedBox(height: 40),
              ],
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // DRAMA SERIES BANNER CARD (Screen 4 in Mockup)
  // ---------------------------------------------------------------------------
  Widget _buildDramaSeriesBannerCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner with Poster Artwork
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Image.network(
                  _dramaSeries!.bannerUrl,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Container(
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  gradient: LinearGradient(
                    colors: [Colors.black.withValues(alpha: 0.2), Colors.black.withValues(alpha: 0.85)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Positioned(
                bottom: 12,
                left: 14,
                right: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('SERIES', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _dramaSeries!.seriesName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Drama Series • ${_dramaSeries!.totalEpisodes} Episodes • ${_dramaSeries!.creatorName}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Big "Play All" Button
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                onPressed: _playAllSeries,
                icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                label: const Text('Play All', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // EPISODE LIST ITEM (e.g. পর্ব ১, পর্ব ২, পর্ব ৩...)
  // ---------------------------------------------------------------------------
  Widget _buildEpisodeListItem(FullVideoModel ep, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: InkWell(
        onTap: () => _playEpisode(index),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Episode Thumbnail with Duration Badge
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      ep.thumbnailUrl,
                      width: 120,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        ep.duration,
                        style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),

              // Title, Creator, Views, 3-dots
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ep.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold, height: 1.25),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ep.authorName,
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '1.2M views • 3 days ago',
                      style: const TextStyle(color: Colors.white38, fontSize: 10),
                    ),
                  ],
                ),
              ),

              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white60, size: 18),
                onPressed: () => _showEpisodeActionSheet(ep),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRelatedVideoTile(FullVideoModel rel) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(rel.thumbnailUrl, width: 90, height: 56, fit: BoxFit.cover),
        ),
        title: Text(rel.title, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
        subtitle: Text('${rel.authorName} • ${rel.viewsCount} views', style: const TextStyle(color: Colors.white54, fontSize: 10)),
        trailing: const Icon(Icons.play_circle_outline, color: Color(0xFF00C6FF), size: 22),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => FullVideoPlayerScreen(video: rel)),
          );
        },
      ),
    );
  }

  void _showEpisodeActionSheet(FullVideoModel ep) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.playlist_add, color: Colors.white),
                title: const Text('Add to Playlist', style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.download, color: Colors.white),
                title: const Text('Download Episode', style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx),
              ),
              ListTile(
                leading: const Icon(Icons.share, color: Colors.white),
                title: const Text('Share Video Link', style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchSuggestionsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Trending Video Searches', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ..._recentSearches.map((s) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history, color: Colors.white38),
            title: Text(s, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            trailing: const Icon(Icons.north_west, color: Colors.white38, size: 16),
            onTap: () {
              _searchController.text = s;
              _performSearch(s);
            },
          );
        }),
      ],
    );
  }
}
