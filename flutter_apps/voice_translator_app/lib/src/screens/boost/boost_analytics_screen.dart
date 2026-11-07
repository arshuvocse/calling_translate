import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/boost_models.dart';

class BoostAnalyticsScreen extends StatefulWidget {
  final String? campaignId;

  const BoostAnalyticsScreen({super.key, this.campaignId});

  @override
  State<BoostAnalyticsScreen> createState() => _BoostAnalyticsScreenState();
}

class _BoostAnalyticsScreenState extends State<BoostAnalyticsScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  BoostAnalyticsModel? _analytics;
  List<BoostCampaignModel> _allCampaigns = [];
  String? _selectedCampaignId;

  @override
  void initState() {
    super.initState();
    _selectedCampaignId = widget.campaignId;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);

    // Load all user campaigns
    final campaigns = await _api.fetchUserBoostCampaigns(token: appState.currentUser?.token);
    _allCampaigns = campaigns;

    final targetId = _selectedCampaignId ?? (_allCampaigns.isNotEmpty ? _allCampaigns.first.id : 'demo-camp-1');
    _selectedCampaignId = targetId;

    final data = await _api.fetchBoostAnalytics(targetId, token: appState.currentUser?.token);

    if (mounted) {
      setState(() {
        _analytics = data ?? BoostAnalyticsModel(
          campaignId: targetId,
          postId: 'post-babu-1',
          postTitle: 'Beautiful place in Dubai 💙 #Travel #Dubai',
          campaignStatus: 'Active',
          budgetUsd: 5.00,
          spentUsd: 2.15,
          reach: 4820,
          impressions: 12450,
          engagement: 1640,
          clicks: 382,
          ctrPercent: 3.07,
          costPerResultUsd: 0.0013,
          targetLocation: 'Dhaka, Bangladesh',
          targetRadiusKm: 10,
          targetGender: 'All',
          targetAgeRange: '18 - 45',
          algorithmStatus: 'Optimized for Best Reach (Algorithm Step 4 Active)',
          dailyTrends: [
            BoostDailyMetricModel(date: 'Day 1', reach: 980, impressions: 2400, engagement: 310, clicks: 68),
            BoostDailyMetricModel(date: 'Day 2', reach: 1450, impressions: 3800, engagement: 520, clicks: 120),
            BoostDailyMetricModel(date: 'Day 3', reach: 1390, impressions: 3650, engagement: 480, clicks: 114),
            BoostDailyMetricModel(date: 'Day 4', reach: 1000, impressions: 2600, engagement: 330, clicks: 80),
          ],
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Ad Performance Metrics',
          style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF2563EB)),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
          : RefreshIndicator(
              onRefresh: _loadData,
              color: const Color(0xFF2563EB),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Campaign Switcher / Header Card
                    _buildCampaignHeaderCard(),

                    const SizedBox(height: 20),

                    // Section Title: Ad Performance Metrics
                    const Text(
                      'Ad Performance Metrics',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 12),

                    // 6 Key Performance Metric Cards Grid
                    _buildMetricsGrid(),

                    const SizedBox(height: 24),

                    // Daily Trends Chart
                    _buildDailyTrendsCard(),

                    const SizedBox(height: 24),

                    // Section: How the System Works (Algorithm)
                    _buildAlgorithmWorkflowCard(),

                    const SizedBox(height: 24),

                    // Target Area & Audience Summary Card
                    _buildAudienceBreakdownCard(),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // CAMPAIGN HEADER CARD
  // ---------------------------------------------------------------------------
  Widget _buildCampaignHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, size: 14, color: Color(0xFF16A34A)),
                    SizedBox(width: 4),
                    Text(
                      'Campaign Active',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                    ),
                  ],
                ),
              ),
              Text(
                'Budget: \$${_analytics?.budgetUsd.toStringAsFixed(2)} | Spent: \$${_analytics?.spentUsd.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _analytics?.postTitle ?? 'Post Boost Campaign',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF2563EB)),
              const SizedBox(width: 4),
              Text(
                '${_analytics?.targetLocation} (${_analytics?.targetRadiusKm} km)',
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.groups_rounded, size: 14, color: Color(0xFF2563EB)),
              const SizedBox(width: 4),
              Text(
                '${_analytics?.targetAgeRange} • ${_analytics?.targetGender}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 6 KEY METRICS GRID (from Infographic)
  // ---------------------------------------------------------------------------
  Widget _buildMetricsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'Reach',
                subtitle: 'Unique people',
                value: _formatNumber(_analytics?.reach ?? 4820),
                icon: Icons.groups_rounded,
                iconColor: const Color(0xFF2563EB),
                bgColor: const Color(0xFFEFF6FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'Impressions',
                subtitle: 'Total views',
                value: _formatNumber(_analytics?.impressions ?? 12450),
                icon: Icons.visibility_rounded,
                iconColor: const Color(0xFF0284C7),
                bgColor: const Color(0xFFF0F9FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'Engagement',
                subtitle: 'Likes, Comments, Shares',
                value: _formatNumber(_analytics?.engagement ?? 1640),
                icon: Icons.favorite_rounded,
                iconColor: const Color(0xFFE11D48),
                bgColor: const Color(0xFFFFF1F2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'Clicks',
                subtitle: 'Link & CTA clicks',
                value: _formatNumber(_analytics?.clicks ?? 382),
                icon: Icons.ads_click_rounded,
                iconColor: const Color(0xFF7C3AED),
                bgColor: const Color(0xFFF5F3FF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'CTR',
                subtitle: 'Click-through rate',
                value: '${_analytics?.ctrPercent.toStringAsFixed(2)}%',
                icon: Icons.trending_up_rounded,
                iconColor: const Color(0xFF16A34A),
                bgColor: const Color(0xFFF0FDF4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'Cost per Result',
                subtitle: 'Per engagement',
                value: '\$${_analytics?.costPerResultUsd.toStringAsFixed(4)}',
                icon: Icons.monetization_on_rounded,
                iconColor: const Color(0xFFD97706),
                bgColor: const Color(0xFFFFFBEB),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DAILY TRENDS CHART
  // ---------------------------------------------------------------------------
  Widget _buildDailyTrendsCard() {
    final trends = _analytics?.dailyTrends ?? [];
    if (trends.isEmpty) return const SizedBox.shrink();

    final maxReach = trends.map((t) => t.reach).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Reach & Engagement Trend',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              Icon(Icons.bar_chart_rounded, size: 20, color: Color(0xFF2563EB)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: trends.map((t) {
              final ratio = maxReach > 0 ? (t.reach / maxReach).clamp(0.15, 1.0) : 0.5;
              final barHeight = 90.0 * ratio;

              return Column(
                children: [
                  Text(
                    '${t.reach}',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 28,
                    height: barHeight,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.date,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HOW THE SYSTEM WORKS (ALGORITHM) - Infographic from bottom of image
  // ---------------------------------------------------------------------------
  Widget _buildAlgorithmWorkflowCard() {
    final steps = [
      {'num': '1', 'title': 'Analyze Post Quality', 'desc': 'Content, image/video, engagement potential', 'icon': Icons.image_search_rounded},
      {'num': '2', 'title': 'Match with Audience', 'desc': 'Location, interest, behavior, language, age, gender', 'icon': Icons.person_search_rounded},
      {'num': '3', 'title': 'Bidding & Budget Control', 'desc': 'Automatic optimization for best reach', 'icon': Icons.track_changes_rounded},
      {'num': '4', 'title': 'Ad Delivery', 'desc': 'Show to selected audience in real-time', 'icon': Icons.send_rounded},
      {'num': '5', 'title': 'Monitor & Optimize', 'desc': 'Adjust delivery based on performance', 'icon': Icons.tune_rounded},
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.hub_rounded, color: Color(0xFF2563EB), size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How the System Works (Algorithm)',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    Text(
                      'AI-driven auto matching & real-time ad delivery',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          ...steps.map((s) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      s['num'] as String,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s['title'] as String,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        Text(
                          s['desc'] as String,
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                      ],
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

  // ---------------------------------------------------------------------------
  // TARGET AREA & AUDIENCE BREAKDOWN
  // ---------------------------------------------------------------------------
  Widget _buildAudienceBreakdownCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Target Area & Audience Details',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 12),
          _buildDetailRow(Icons.place_outlined, 'Location', '${_analytics?.targetLocation} (${_analytics?.targetRadiusKm} km radius)'),
          _buildDetailRow(Icons.cake_outlined, 'Age Range', '${_analytics?.targetAgeRange} years'),
          _buildDetailRow(Icons.wc_outlined, 'Gender', _analytics?.targetGender ?? 'All'),
          _buildDetailRow(Icons.translate_outlined, 'Languages', 'English, Bengali (50+ available)'),
          _buildDetailRow(Icons.interests_outlined, 'Interests', 'Travel, Lifestyle, Photography'),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF2563EB)),
          const SizedBox(width: 8),
          SizedBox(
            width: 85,
            child: Text(title, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}
