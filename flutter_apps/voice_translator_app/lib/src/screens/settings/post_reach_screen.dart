import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';

class PostReachScreen extends StatefulWidget {
  const PostReachScreen({super.key});

  @override
  State<PostReachScreen> createState() => _PostReachScreenState();
}

class _PostReachScreenState extends State<PostReachScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  late TabController _tabController;
  CreatorAnalyticsModel? _analytics;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    final token = context.read<AppState>().currentUser?.token;
    CreatorAnalyticsModel? analytics;
    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      analytics = await _api.fetchCreatorAnalytics(token, timeframe: '7d');
    }
    if (mounted) {
      setState(() {
        _analytics = analytics;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final posts = context.watch<AppState>().channelPosts;
    final totalPostEngagement = posts.fold<int>(0, (acc, p) => acc + p.likesCount + p.commentsCount + p.sharesCount);
    final totalReach = (_analytics?.totalViews ?? 0) + totalPostEngagement;
    final impressions = _analytics?.totalViews ?? 0;
    final engagement = (_analytics?.totalLikes ?? 0) + (_analytics?.totalComments ?? 0) + (_analytics?.totalShares ?? 0) + totalPostEngagement;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Post Reach',
          style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: AppTheme.cardBg(context),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFF2563EB),
              indicatorWeight: 3,
              labelColor: const Color(0xFF2563EB),
              unselectedLabelColor: AppTheme.textSecondary(context),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Top Posts'),
                Tab(text: 'Audience'),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(totalReach, impressions, engagement, posts),
                _buildTopPostsTab(posts),
                _buildAudienceTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab(int totalReach, int impressions, int engagement, List<PostModel> posts) {
    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Reach', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textSecondary(context))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                      child: const Text('Last 7 days', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.bold, fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalReach',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context), letterSpacing: -0.5),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 130,
                  width: double.infinity,
                  child: CustomPaint(painter: _SmoothReachChartPainter(_analytics?.dailyTrend ?? const [])),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildMetricTile('Impressions', '$impressions', Icons.visibility_outlined, const Color(0xFF3B82F6))),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricTile('Engagement', '$engagement', Icons.thumb_up_alt_outlined, const Color(0xFF10B981))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMetricTile('Subscribers', '${_analytics?.totalSubscribers ?? 0}', Icons.people_outline, const Color(0xFFF59E0B))),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricTile('Followers', '${_analytics?.totalFollowers ?? 0}', Icons.person_add_outlined, const Color(0xFF8B5CF6))),
            ],
          ),
          const SizedBox(height: 20),
          Text('Top Posts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 10),
          if (posts.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardBg(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.cardBorderColor(context)),
              ),
              child: Text('No posts published yet.', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13)),
            )
          else
            ...posts.take(3).map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildPostPerformanceCard(
                    title: p.content.isNotEmpty ? p.content : 'Media Post',
                    category: p.postType,
                    reach: '${p.likesCount + p.commentsCount + p.sharesCount}',
                    comments: '${p.commentsCount}',
                    imageUrl: p.imageUrl ?? '',
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildTopPostsTab(List<PostModel> posts) {
    final sorted = List<PostModel>.from(posts)
      ..sort((a, b) => (b.likesCount + b.commentsCount + b.sharesCount).compareTo(a.likesCount + a.commentsCount + a.sharesCount));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Ranked by Engagement & Interactions', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13)),
        const SizedBox(height: 12),
        if (sorted.isEmpty)
          Text('Publish posts to see ranked reach metrics.', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13))
        else
          ...sorted.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildPostPerformanceCard(
                  title: p.content.isNotEmpty ? p.content : 'Media Post',
                  category: p.postType,
                  reach: '${p.likesCount + p.commentsCount + p.sharesCount}',
                  comments: '${p.commentsCount}',
                  imageUrl: p.imageUrl ?? '',
                ),
              )),
      ],
    );
  }

  Widget _buildAudienceTab() {
    final followers = _analytics?.totalFollowers ?? 0;
    final subscribers = _analytics?.totalSubscribers ?? 0;
    final total = followers + subscribers;
    final followerFrac = total > 0 ? followers / total : 0.0;
    final subFrac = total > 0 ? subscribers / total : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardBg(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cardBorderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Audience Breakdown', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary(context))),
              const SizedBox(height: 14),
              _buildBarRow('Followers', followerFrac, '$followers'),
              const SizedBox(height: 10),
              _buildBarRow('Channel Subscribers', subFrac, '$subscribers'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBarRow(String label, double fraction, String countText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context))),
            Text(countText, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.0, 1.0),
            backgroundColor: AppTheme.surfaceElevated(context),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
        ],
      ),
    );
  }

  Widget _buildPostPerformanceCard({
    required String title,
    required String category,
    required String reach,
    required String comments,
    required String imageUrl,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorderColor(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated(context),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.article_outlined))
                : const Icon(Icons.article_outlined, color: Color(0xFF2563EB)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary(context)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(category, style: TextStyle(color: AppTheme.textMuted(context), fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$reach interactions', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2563EB))),
              const SizedBox(height: 4),
              Text('$comments comments', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmoothReachChartPainter extends CustomPainter {
  final List<DailyTrendModel> pointsData;
  _SmoothReachChartPainter(this.pointsData);

  @override
  void paint(Canvas canvas, Size size) {
    final values = pointsData.isNotEmpty ? pointsData.map((p) => p.views.toDouble()).toList() : [0.0, 0.0, 0.0, 0.0];
    final maxVal = values.fold<double>(1.0, (m, v) => v > m ? v : m);
    final offsets = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final dx = values.length == 1 ? size.width : (size.width * i / (values.length - 1));
      final dy = size.height - (values[i] / maxVal) * (size.height * 0.8) - size.height * 0.1;
      offsets.add(Offset(dx, dy));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 1; i < offsets.length; i++) {
      path.lineTo(offsets[i].dx, offsets[i].dy);
    }

    final linePaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _SmoothReachChartPainter oldDelegate) => oldDelegate.pointsData != pointsData;
}
