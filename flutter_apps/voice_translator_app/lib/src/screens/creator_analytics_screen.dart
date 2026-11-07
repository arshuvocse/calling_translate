import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class CreatorAnalyticsScreen extends StatefulWidget {
  const CreatorAnalyticsScreen({super.key});

  @override
  State<CreatorAnalyticsScreen> createState() => _CreatorAnalyticsScreenState();
}

class _CreatorAnalyticsScreenState extends State<CreatorAnalyticsScreen> {
  final ApiClient _api = ApiClient();
  CreatorAnalyticsModel? _analytics;
  bool _isLoading = true;
  String _timeframe = '28d';

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      final res = await _api.fetchCreatorAnalytics(token, timeframe: _timeframe);
      if (res != null && mounted) {
        setState(() {
          _analytics = res;
          _isLoading = false;
        });
        return;
      }
    }

    // Fallback analytics model
    if (mounted) {
      setState(() {
        _analytics = CreatorAnalyticsModel(
          totalViews: 148500,
          totalWatchTimeHours: 5820,
          totalSubscribers: 24500,
          totalFollowers: 14200,
          totalLikes: 38400,
          totalComments: 3200,
          totalShares: 1850,
          totalVideos: 68,
          totalShorts: 42,
          peakLiveViewers: 1420,
          averageWatchDurationSeconds: 38.5,
          dailyTrend: [
            DailyTrendModel(date: 'Day 1', views: 3200, watchTimeMinutes: 420, subscribersGained: 45),
            DailyTrendModel(date: 'Day 5', views: 5400, watchTimeMinutes: 680, subscribersGained: 68),
            DailyTrendModel(date: 'Day 10', views: 7200, watchTimeMinutes: 910, subscribersGained: 82),
            DailyTrendModel(date: 'Day 15', views: 8900, watchTimeMinutes: 1120, subscribersGained: 110),
            DailyTrendModel(date: 'Day 20', views: 12400, watchTimeMinutes: 1450, subscribersGained: 145),
            DailyTrendModel(date: 'Day 28', views: 16800, watchTimeMinutes: 1980, subscribersGained: 210),
          ],
        );
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: const Text('Creator Studio Analytics', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          DropdownButton<String>(
            value: _timeframe,
            dropdownColor: AppTheme.cosmicCardBg,
            underline: const SizedBox(),
            style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12, fontWeight: FontWeight.bold),
            items: const [
              DropdownMenuItem(value: '7d', child: Text('Last 7 Days')),
              DropdownMenuItem(value: '28d', child: Text('Last 28 Days')),
              DropdownMenuItem(value: '90d', child: Text('Last 90 Days')),
              DropdownMenuItem(value: '1y', child: Text('Last 365 Days')),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() => _timeframe = val);
                _loadAnalytics();
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Top Big Highlight Cards
                Row(
                  children: [
                    Expanded(child: _buildMetricCard('Total Views', '${_analytics!.totalViews}', Icons.visibility, Colors.cyanAccent)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMetricCard('Watch Time', '${_analytics!.totalWatchTimeHours} hrs', Icons.timer, AppTheme.cosmicAccentPurple)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildMetricCard('Subscribers', '${_analytics!.totalSubscribers}', Icons.subscriptions, Colors.redAccent)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMetricCard('Live Peak', '${_analytics!.peakLiveViewers}', Icons.sensors, Colors.orangeAccent)),
                  ],
                ),
                const SizedBox(height: 20),

                // Engagement Grid
                const Text('Audience Engagement & Growth', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cosmicCardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.cosmicCardBorder),
                  ),
                  child: Column(
                    children: [
                      _buildEngagementRow('Total Likes', '${_analytics!.totalLikes}', '❤️'),
                      const Divider(color: AppTheme.cosmicCardBorder),
                      _buildEngagementRow('Total Comments', '${_analytics!.totalComments}', '💬'),
                      const Divider(color: AppTheme.cosmicCardBorder),
                      _buildEngagementRow('Total Shares', '${_analytics!.totalShares}', '🚀'),
                      const Divider(color: AppTheme.cosmicCardBorder),
                      _buildEngagementRow('Published Videos', '${_analytics!.totalVideos} Full / ${_analytics!.totalShorts} Shorts', '🎥'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Performance Growth Trends
                const Text('Daily Growth Trends', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                ..._analytics!.dailyTrend.map((trend) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.cosmicCardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.cosmicCardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(trend.date, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        Text('${trend.views} views', style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)),
                        Text('+${trend.subscribersGained} subs', style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildEngagementRow(String label, String value, String emoji) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ],
          ),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}
