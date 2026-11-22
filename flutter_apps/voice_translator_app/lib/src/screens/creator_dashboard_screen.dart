import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models/creator_dashboard_models.dart';
import '../widgets/creator_dashboard_widgets.dart';
import '../widgets/moodko_bird_logo.dart';
import 'app_settings_screen.dart';
import 'boost/boost_wallet_screen.dart';
import 'create_composer_modal.dart';
import 'creator_analytics_screen.dart';
import 'creator_hub_screen.dart';
import 'kyc/kyc_intro_landing_screen.dart';
import 'live_hub_screen.dart';
import 'live_stream_broadcast_screen.dart';
import 'notifications_screen.dart';
import 'user_profile_screen.dart';
import 'video_feed_screen.dart';
import 'wallet_income_screen.dart';

class CreatorDashboardScreen extends StatefulWidget {
  final int initialCategoryIndex;
  final int initialInsightsSubTabIndex;

  const CreatorDashboardScreen({
    super.key,
    this.initialCategoryIndex = 0,
    this.initialInsightsSubTabIndex = 0,
  });

  @override
  State<CreatorDashboardScreen> createState() => _CreatorDashboardScreenState();
}

class _CreatorDashboardScreenState extends State<CreatorDashboardScreen> {
  final ApiClient _api = ApiClient();

  int _selectedCategoryIndex = 0; // 0: Insights, 1: Content, 2: Engagement, 3: Monetization
  int _selectedSubTabIndex = 0; // 0: Time, 1: Stars, 2: Live, 3: Gifts
  String _timeSpentTimeframe = '28d';
  String _starsTimeframe = '28d';
  int _selectedBarIndex = 13;

  bool _isLoading = true;
  bool _isDemoFallback = false;
  SkayHighCreatorDashboardModel? _dashboard;

  Timer? _usageHeartbeatTimer;
  DateTime _sessionStart = DateTime.now();
  String? _cachedToken;

  static const List<Map<String, dynamic>> _topCategories = [
    {'label': 'Insights', 'icon': Icons.bar_chart_rounded},
    {'label': 'Content', 'icon': Icons.play_arrow_rounded},
    {'label': 'Engagement', 'icon': Icons.groups_rounded},
    {'label': 'Monetization', 'icon': Icons.account_balance_wallet_rounded},
  ];

  static const List<Map<String, dynamic>> _insightsSubTabs = [
    {'label': 'Time', 'icon': Icons.access_time_filled_rounded, 'color': Color(0xFF1D4ED8)},
    {'label': 'Stars', 'icon': Icons.star_rounded, 'color': Color(0xFF0F172A)},
    {'label': 'Live', 'icon': Icons.sensors_rounded, 'color': Color(0xFFEF4444)},
    {'label': 'Gifts', 'icon': Icons.card_giftcard_rounded, 'color': Color(0xFF312E81)},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategoryIndex = widget.initialCategoryIndex;
    _selectedSubTabIndex = widget.initialInsightsSubTabIndex;
    _sessionStart = DateTime.now();
    _loadDashboard();
    _usageHeartbeatTimer = Timer.periodic(const Duration(seconds: 60), (_) => _flushHeartbeat());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedToken = Provider.of<AppState>(context, listen: false).currentUser?.token;
  }

  @override
  void dispose() {
    _usageHeartbeatTimer?.cancel();
    _flushHeartbeat();
    super.dispose();
  }

  Future<void> _flushHeartbeat() async {
    final token = _cachedToken;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;

    final elapsed = DateTime.now().difference(_sessionStart).inSeconds;
    if (elapsed >= 5) {
      _sessionStart = DateTime.now();
      unawaited(_api.recordUsageHeartbeat(token, durationSeconds: elapsed));
    }
  }

  Future<void> _loadDashboard() async {
    if (mounted) setState(() => _isLoading = true);

    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;

    SkayHighCreatorDashboardModel? result;
    bool usingDemo = false;

    if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
      result = await _api.fetchSkayHighCreatorDashboard(
        token,
        timeframe: _timeSpentTimeframe,
        starsTimeframe: _starsTimeframe,
      );
    }

    if (result == null) {
      usingDemo = true;
      result = SkayHighCreatorDashboardModel.demo(
        timeframe: _timeSpentTimeframe,
        starsTimeframe: _starsTimeframe,
      );
    }

    if (!mounted) return;
    final bars = result.timeSpent.dailyBars;
    int peakIdx = bars.indexWhere((b) => b.isPeak);
    if (peakIdx < 0 && bars.isNotEmpty) {
      peakIdx = bars.length - 1;
    }

    setState(() {
      _dashboard = result;
      _isDemoFallback = usingDemo;
      _selectedBarIndex = peakIdx.clamp(0, bars.isEmpty ? 0 : bars.length - 1);
      _isLoading = false;
    });
  }

  String _timeframeLabel(String code) {
    switch (code) {
      case '7d':
        return 'Last 7 days';
      case '90d':
        return 'Last 90 days';
      case '1y':
        return 'Last 365 days';
      default:
        return 'Last 28 days';
    }
  }

  String _formatNumber(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) buf.write(',');
    }
    return buf.toString().split('').reversed.join();
  }

  @override
  Widget build(BuildContext context) {
    final data = _dashboard ??
        SkayHighCreatorDashboardModel.demo(
          timeframe: _timeSpentTimeframe,
          starsTimeframe: _starsTimeframe,
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEEF3FD), Color(0xFFF7F9FE), Color(0xFFFFFFFF)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, data.unreadNotificationsCount),
              _buildPrimaryTabs(),
              if (_selectedCategoryIndex == 0) _buildInsightsSubTabs(),
              Expanded(
                child: _isLoading && _dashboard == null
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF1D6FF2)))
                    : RefreshIndicator(
                        onRefresh: _loadDashboard,
                        color: const Color(0xFF1D6FF2),
                        child: _buildActiveContent(data),
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(context, data.unreadNotificationsCount),
    );
  }

  Widget _buildHeader(BuildContext context, int unreadCount) {
    final canPop = Navigator.canPop(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(
        children: [
          if (canPop) ...[
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E293B), size: 18),
              ),
            ),
            const SizedBox(width: 6),
          ],
          const SkayHighAppLogo(size: 40, borderRadius: 11),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'SkayHigh',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.05,
                      ),
                    ),
                    if (_isDemoFallback) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0ECFF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Preview',
                          style: TextStyle(color: Color(0xFF1D4ED8), fontSize: 9.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                const Text(
                  'Creator Dashboard',
                  style: TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Bell icon with badge
          InkWell(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
              _loadDashboard();
            },
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none_rounded, color: Color(0xFF1E293B), size: 25),
                  if (unreadCount > 0)
                    Positioned(
                      top: -3,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Settings icon
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AppSettingsScreen())),
            borderRadius: BorderRadius.circular(20),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.settings_outlined, color: Color(0xFF1E293B), size: 23),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(_topCategories.length, (index) {
            final tab = _topCategories[index];
            final isSelected = _selectedCategoryIndex == index;
            return Padding(
              padding: EdgeInsets.only(right: index == _topCategories.length - 1 ? 0 : 6),
              child: GestureDetector(
                onTap: () => setState(() => _selectedCategoryIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(colors: [Color(0xFF2575FC), Color(0xFF0E4CE4)])
                        : null,
                    color: isSelected ? null : const Color(0xFFEEF2F9),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF1D6FF2).withValues(alpha: 0.28),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tab['icon'] as IconData,
                        size: 15,
                        color: isSelected ? Colors.white : const Color(0xFF1E293B),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        tab['label'] as String,
                        style: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF1E293B),
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildInsightsSubTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
      child: Row(
        children: List.generate(_insightsSubTabs.length, (index) {
          final sub = _insightsSubTabs[index];
          final isSelected = _selectedSubTabIndex == index;
          final inactiveColor = sub['color'] as Color;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index == _insightsSubTabs.length - 1 ? 0 : 8),
              child: GestureDetector(
                onTap: () => setState(() => _selectedSubTabIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(colors: [Color(0xFF2575FC), Color(0xFF0E4CE4)])
                        : null,
                    color: isSelected ? null : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? Colors.transparent : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF1D6FF2).withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        sub['icon'] as IconData,
                        size: 16,
                        color: isSelected ? Colors.white : inactiveColor,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          sub['label'] as String,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected ? Colors.white : const Color(0xFF1E293B),
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildActiveContent(SkayHighCreatorDashboardModel data) {
    if (_selectedCategoryIndex == 0) {
      switch (_selectedSubTabIndex) {
        case 1:
          return _buildStarsFocusedView(data);
        case 2:
          return _buildLiveFocusedView(data);
        case 3:
          return _buildGiftsFocusedView(data);
        default:
          return _buildTimeOverviewView(data);
      }
    } else if (_selectedCategoryIndex == 1) {
      return _buildContentTab(data);
    } else if (_selectedCategoryIndex == 2) {
      return _buildEngagementTab(data);
    } else {
      return _buildMonetizationTab(data);
    }
  }

  // ---------------------------------------------------------------------------
  // INSIGHTS -> TIME (Exact Match to Uploaded Screenshot)
  // ---------------------------------------------------------------------------
  Widget _buildTimeOverviewView(SkayHighCreatorDashboardModel data) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        _buildTimeSpentHeroCard(data.timeSpent),
        const SizedBox(height: 12),
        _buildMiniStatCardsRow(data.timeSpent),
        const SizedBox(height: 12),
        _buildStarsDashboardCard(data.stars),
        const SizedBox(height: 12),
        _buildLiveAndGiftsRow(data.liveSummary, data.giftsReceived),
        const SizedBox(height: 12),
        _buildMotivationalFooter(data),
      ],
    );
  }

  Widget _buildTimeSpentHeroCard(TimeSpentSummaryModel ts) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E53D6), Color(0xFF2177F5), Color(0xFF54A0FF)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D6FF2).withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: WaveBackdropPainter()),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.20),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: const Icon(Icons.access_time_filled_rounded, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Time Spent',
                            style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Your SkayHigh usage time',
                            style: TextStyle(color: Colors.white70, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    _buildTimeframeDropdown(
                      value: _timeSpentTimeframe,
                      darkGlass: true,
                      onChanged: (val) {
                        setState(() => _timeSpentTimeframe = val);
                        _loadDashboard();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Big metric + Growth + Daily Average
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  ts.formattedTotal,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 29,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ts.growthPercent >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${ts.growthPercent >= 0 ? '↑' : '↓'} ${ts.growthPercent.abs()}%',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'vs previous ${_timeSpentTimeframe == '7d' ? '7 days' : _timeSpentTimeframe == '90d' ? '90 days' : _timeSpentTimeframe == '1y' ? 'year' : '28 days'}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 44,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                    Expanded(
                      flex: 4,
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Average',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11),
                                ),
                                Text(
                                  ts.formattedDailyAverage,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Bar chart
                TimeSpentBarChart(
                  bars: ts.dailyBars,
                  selectedIndex: _selectedBarIndex,
                  onSelectBar: (idx) => setState(() => _selectedBarIndex = idx),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeframeDropdown({
    required String value,
    required bool darkGlass,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: darkGlass ? const Color(0xFF0C3EA8).withValues(alpha: 0.65) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: darkGlass ? Colors.white.withValues(alpha: 0.25) : const Color(0xFFE2E8F0),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          dropdownColor: darkGlass ? const Color(0xFF0F172A) : Colors.white,
          icon: Icon(
            Icons.arrow_drop_down_rounded,
            color: darkGlass ? Colors.white : const Color(0xFF334155),
            size: 18,
          ),
          style: TextStyle(
            color: darkGlass ? Colors.white : const Color(0xFF1E293B),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
          items: [
            DropdownMenuItem(value: '7d', child: Text(_timeframeLabel('7d'))),
            DropdownMenuItem(value: '28d', child: Text(_timeframeLabel('28d'))),
            DropdownMenuItem(value: '90d', child: Text(_timeframeLabel('90d'))),
            DropdownMenuItem(value: '1y', child: Text(_timeframeLabel('1y'))),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  Widget _buildMiniStatCardsRow(TimeSpentSummaryModel ts) {
    return Row(
      children: [
        Expanded(
          child: _buildMiniStatCard(
            title: 'Today',
            value: _formatMinsCompact(ts.todayMinutes),
            growth: ts.todayGrowthPercent,
            icon: Icons.access_time_filled_rounded,
            accentColor: const Color(0xFF7C3AED),
            bgTint: const Color(0xFFF5F3FF),
            sparkline: ts.todaySparkline,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _buildMiniStatCard(
            title: 'This Week',
            value: _formatMinsCompact(ts.weekMinutes),
            growth: ts.weekGrowthPercent,
            icon: Icons.calendar_today_rounded,
            accentColor: const Color(0xFF2563EB),
            bgTint: const Color(0xFFEFF6FF),
            sparkline: ts.weekSparkline,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _buildMiniStatCard(
            title: 'This Month',
            value: _formatMinsCompact(ts.monthMinutes),
            growth: ts.monthGrowthPercent,
            icon: Icons.event_available_rounded,
            accentColor: const Color(0xFF10B981),
            bgTint: const Color(0xFFECFDF5),
            sparkline: ts.monthSparkline,
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _buildMiniStatCard(
            title: 'Total Usage',
            value: ts.formattedTotalUsage,
            growth: null,
            icon: Icons.bar_chart_rounded,
            accentColor: const Color(0xFF8B5CF6),
            bgTint: const Color(0xFFF5F3FF),
            sparkline: ts.totalSparkline,
          ),
        ),
      ],
    );
  }

  String _formatMinsCompact(int mins) {
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h <= 0) return '${m}m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  Widget _buildMiniStatCard({
    required String title,
    required String value,
    required int? growth,
    required IconData icon,
    required Color accentColor,
    required Color bgTint,
    required List<double> sparkline,
  }) {
    return Container(
      height: 112,
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, bgTint],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 30,
            child: CustomPaint(
              painter: MiniSparklinePainter(points: sparkline, color: accentColor),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 9, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accentColor, size: 13),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                if (growth != null)
                  Text(
                    '${growth >= 0 ? '↑' : '↓'} ${growth.abs()}%',
                    style: TextStyle(
                      color: growth >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarsDashboardCard(StarsDashboardModel stars) {
    final progress = stars.levelTarget > 0
        ? (stars.levelCurrentProgress / stars.levelTarget).clamp(0.0, 1.0)
        : 0.5;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFEFA), Color(0xFFFFF8E1)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFDE68A).withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 28),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stars Dashboard',
                      style: TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Stars received from Live, Comments & Gifts',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              _buildTimeframeDropdown(
                value: _starsTimeframe,
                darkGlass: false,
                onChanged: (val) {
                  setState(() => _starsTimeframe = val);
                  _loadDashboard();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3-Column body
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left column: Total Stars + Estimated USD
              Expanded(
                flex: 11,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 24),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatNumber(stars.totalStars),
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 28),
                      child: Text(
                        '${stars.growthPercent >= 0 ? '↑' : '↓'} ${stars.growthPercent.abs()}%',
                        style: const TextStyle(color: Color(0xFF10B981), fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () => setState(() => _selectedSubTabIndex = 1),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFEF08A), Color(0xFFFDE047)]),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '≈ \$${stars.estimatedUsd.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Color(0xFF78350F),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              '(Estimated)',
                              style: TextStyle(color: Color(0xFF92400E), fontSize: 9.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                width: 1,
                height: 82,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: const Color(0xFFE5E7EB),
              ),

              // Middle column: Live / Comment / Gift Stars
              Expanded(
                flex: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStarSourceItem(
                      icon: Icons.sensors_rounded,
                      iconColor: const Color(0xFFEF4444),
                      label: 'Live Stars',
                      value: _formatNumber(stars.liveStars),
                    ),
                    const SizedBox(height: 6),
                    _buildStarSourceItem(
                      icon: Icons.chat_bubble_rounded,
                      iconColor: const Color(0xFF2563EB),
                      label: 'Comment Stars',
                      value: _formatNumber(stars.commentStars),
                    ),
                    const SizedBox(height: 6),
                    _buildStarSourceItem(
                      icon: Icons.card_giftcard_rounded,
                      iconColor: const Color(0xFF7C3AED),
                      label: 'Gift Stars',
                      value: stars.giftStars > 0 ? _formatNumber(stars.giftStars) : '—',
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Right column: Level card
              Expanded(
                flex: 10,
                child: InkWell(
                  onTap: () => setState(() => _selectedSubTabIndex = 1),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4CC).withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFCD34D).withValues(alpha: 0.6)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 22),
                        const SizedBox(height: 2),
                        const Text('Level', style: TextStyle(color: Color(0xFF64748B), fontSize: 10.5)),
                        Text(
                          stars.levelName,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: Colors.white,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_formatNumber(stars.levelCurrentProgress)} / ${_formatNumber(stars.levelTarget)} ⭐',
                            style: const TextStyle(
                              color: Color(0xFF334155),
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStarSourceItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: iconColor, size: 15),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10)),
              Text(
                value,
                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveAndGiftsRow(LiveSummaryModel live, GiftsReceivedModel gifts) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live Summary Card
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFFAFC), Color(0xFFFFF1F5)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFECDD3).withValues(alpha: 0.7)),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.sensors_rounded, color: Color(0xFFEF4444), size: 16),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Live Summary',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Color(0xFF0F172A), fontSize: 12.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _selectedSubTabIndex = 2),
                        child: const Text(
                          'See all →',
                          style: TextStyle(color: Color(0xFF2563EB), fontSize: 10.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFF43F5E), Color(0xFFE11D48)]),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      live.formattedTotalLiveTime,
                                      style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const Text('Total Live Time', style: TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${live.totalLives}',
                                  style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                                const Text('Total Lives', style: TextStyle(color: Color(0xFF64748B), fontSize: 9)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => setState(() => _selectedSubTabIndex = 2),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: Color(0xFFE11D48), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text(
                              'Live Today',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Color(0xFF881337), fontSize: 10.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            live.formattedTodayLiveTime,
                            style: const TextStyle(color: Color(0xFF0F172A), fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Color(0xFFE11D48), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Gifts Received Card
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFCFAFF), Color(0xFFF3EEFF)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFDDD6FE).withValues(alpha: 0.7)),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.card_giftcard_rounded, color: Color(0xFF7C3AED), size: 16),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Gifts Received',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Color(0xFF0F172A), fontSize: 12.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _selectedSubTabIndex = 3),
                        child: const Text(
                          'See all →',
                          style: TextStyle(color: Color(0xFF2563EB), fontSize: 10.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _formatNumber(gifts.totalGifts),
                                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 20, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const Text('Total Gifts', style: TextStyle(color: Color(0xFF64748B), fontSize: 10)),
                          ],
                        ),
                      ),
                      const GiftBoxBadge(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () => setState(() => _selectedSubTabIndex = 3),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF7C3AED), size: 16),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '≈ \$${gifts.estimatedEarningsUsd.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Color(0xFF0F172A), fontSize: 11.5, fontWeight: FontWeight.w800),
                                ),
                                const Text(
                                  'Estimated Earnings',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Color(0xFF7C3AED), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotivationalFooter(SkayHighCreatorDashboardModel data) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEAFBF0), Color(0xFFDDFBE7)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.trending_up_rounded, color: Color(0xFF16A34A), size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.motivationalTitle,
                  style: const TextStyle(color: Color(0xFF064E3B), fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                Text(
                  data.motivationalSubtitle,
                  style: const TextStyle(color: Color(0xFF047857), fontSize: 10.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF22C55E),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () => _showCreatorTipsSheet(context, data),
            child: const Text('View Tips →', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SUB-TAB VIEWS: STARS, LIVE, GIFTS
  // ---------------------------------------------------------------------------
  Widget _buildStarsFocusedView(SkayHighCreatorDashboardModel data) {
    final stars = data.stars;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        _buildStarsDashboardCard(stars),
        const SizedBox(height: 14),
        _buildSectionCard(
          title: 'Creator Star Milestones',
          subtitle: 'Unlock higher revenue share & verified badges',
          child: Column(
            children: [
              _buildTierRow('Bronze', '0 – 1,500 ⭐', stars.totalStars >= 0),
              _buildTierRow('Silver', '1,500 – 15,000 ⭐', stars.levelName == 'Silver' || stars.levelName == 'Gold' || stars.levelName == 'Diamond'),
              _buildTierRow('Gold', '15,000 – 50,000 ⭐', stars.levelName == 'Gold' || stars.levelName == 'Diamond'),
              _buildTierRow('Diamond', '50,000+ ⭐', stars.levelName == 'Diamond'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildSectionCard(
          title: 'Recent Star Activity',
          subtitle: 'Live broadcasts, comments & fan support',
          child: stars.recentTransactions.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No star activity recorded yet.', style: TextStyle(color: Color(0xFF64748B))),
                )
              : Column(
                  children: stars.recentTransactions.map((tx) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFFEF3C7),
                        child: Icon(
                          tx.sourceType == 'Comment'
                              ? Icons.chat_bubble_rounded
                              : tx.sourceType == 'Gift'
                                  ? Icons.card_giftcard_rounded
                                  : Icons.star_rounded,
                          color: const Color(0xFFD97706),
                          size: 18,
                        ),
                      ),
                      title: Text(tx.senderName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A))),
                      subtitle: Text('${tx.sourceType} • ≈ \$${tx.estimatedUsd.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                      trailing: Text(
                        '+${_formatNumber(tx.starsCount > 0 ? tx.starsCount : tx.giftCount)} ⭐',
                        style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildTierRow(String tier, String range, bool unlocked) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: unlocked ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(tier, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)))),
          Text(range, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildLiveFocusedView(SkayHighCreatorDashboardModel data) {
    final live = data.liveSummary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        _buildSectionCard(
          title: 'Live Broadcast Analytics',
          subtitle: 'Real-time translated streams & audience reach',
          trailing: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            icon: const Icon(Icons.videocam_rounded, size: 16),
            label: const Text('Go Live', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LiveStreamBroadcastScreen(title: 'Creator Live Broadcast')),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Total Live Time', live.formattedTotalLiveTime, const Color(0xFFE11D48))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Total Lives', '${live.totalLives}', const Color(0xFF2563EB))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Peak Viewers', _formatNumber(live.peakViewers), const Color(0xFF7C3AED))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Live Today', live.formattedTodayLiveTime, const Color(0xFF10B981))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Live Likes', _formatNumber(live.totalLiveLikes), const Color(0xFFF59E0B))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSectionCard(
          title: 'Recent Live Broadcasts',
          subtitle: 'Tap Live Hub to watch or manage broadcasts',
          trailing: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveHubScreen())),
            child: const Text('Open Live Hub →'),
          ),
          child: live.recentLives.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No live broadcasts yet. Tap Go Live to start your first stream!', style: TextStyle(color: Color(0xFF64748B))),
                )
              : Column(
                  children: live.recentLives.map((item) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.sensors_rounded, color: Color(0xFFE11D48)),
                      ),
                      title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                      subtitle: Text(
                        '${item.formattedDuration} • ${item.viewersCount} viewers • ${item.likesCount} likes',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: item.status == 'Live' ? const Color(0xFFE11D48) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.status,
                          style: TextStyle(
                            color: item.status == 'Live' ? Colors.white : const Color(0xFF475569),
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildGiftsFocusedView(SkayHighCreatorDashboardModel data) {
    final gifts = data.giftsReceived;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      children: [
        _buildSectionCard(
          title: 'Gifts Received Summary',
          subtitle: 'Virtual gifts from supporters converted to estimated earnings',
          trailing: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletIncomeScreen())),
            child: const Text('Withdraw', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          child: Row(
            children: [
              Expanded(child: _buildKpiBox('Total Gifts', _formatNumber(gifts.totalGifts), const Color(0xFF7C3AED))),
              const SizedBox(width: 10),
              Expanded(child: _buildKpiBox('Est. Earnings', '\$${gifts.estimatedEarningsUsd.toStringAsFixed(2)}', const Color(0xFF10B981))),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (gifts.topGiftTypes.isNotEmpty)
          _buildSectionCard(
            title: 'Top Gift Breakdown',
            subtitle: 'Most popular gifts sent to your channel',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: gifts.topGiftTypes.map((g) {
                return Container(
                  width: 148,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Text(g.giftIcon, style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.giftName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF0F172A))),
                            Text('${_formatNumber(g.totalCount)} • \$${g.estimatedUsd.toStringAsFixed(2)}', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 12),
        _buildSectionCard(
          title: 'Recent Gift Supporters',
          subtitle: 'Latest fans who sent live gifts',
          child: gifts.recentGifts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No gifts received yet.', style: TextStyle(color: Color(0xFF64748B))),
                )
              : Column(
                  children: gifts.recentGifts.map((g) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFF3E8FF),
                        child: Text(g.giftIcon ?? '🎁', style: const TextStyle(fontSize: 18)),
                      ),
                      title: Text('${g.senderName} • ${g.giftName ?? "Gift"}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                      subtitle: Text('Quantity: ${_formatNumber(g.giftCount)}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                      trailing: Text('\$${g.estimatedUsd.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF7C3AED), fontWeight: FontWeight.w800)),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TOP-LEVEL TABS: CONTENT, ENGAGEMENT, MONETIZATION
  // ---------------------------------------------------------------------------
  Widget _buildContentTab(SkayHighCreatorDashboardModel data) {
    final c = data.content;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        _buildSectionCard(
          title: 'Content Performance',
          subtitle: 'Full Videos & Quick Shorts metrics',
          trailing: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorAnalyticsScreen())),
            child: const Text('Full Studio →'),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Total Views', _formatNumber(c.totalViews), const Color(0xFF2563EB))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Full Videos', '${c.totalVideos}', const Color(0xFF7C3AED))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Quick Shorts', '${c.totalShorts}', const Color(0xFFE11D48))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Avg Watch', '${c.averageWatchDurationSeconds.toStringAsFixed(1)}s', const Color(0xFF0EA5E9))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Subscribers', _formatNumber(c.subscribers), const Color(0xFF10B981))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSectionCard(
          title: 'Top Performing Videos',
          subtitle: 'Sorted by highest reach & views',
          child: c.topContent.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Upload your first video or short using the + Create button!', style: TextStyle(color: Color(0xFF64748B))),
                )
              : Column(
                  children: c.topContent.map((v) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: v.thumbnailUrl.isNotEmpty
                            ? Image.network(v.thumbnailUrl, width: 52, height: 40, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _thumbPlaceholder())
                            : _thumbPlaceholder(),
                      ),
                      title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                      subtitle: Text('${v.videoType} • ${_formatNumber(v.viewsCount)} views • ${v.likesCount} likes', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _thumbPlaceholder() => Container(
        width: 52,
        height: 40,
        color: const Color(0xFFE2E8F0),
        child: const Icon(Icons.play_circle_outline_rounded, color: Color(0xFF64748B)),
      );

  Widget _buildEngagementTab(SkayHighCreatorDashboardModel data) {
    final c = data.content;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        _buildSectionCard(
          title: 'Audience Engagement',
          subtitle: 'Likes, comments, shares & community growth',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Likes', _formatNumber(c.totalLikes), const Color(0xFFE11D48))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Comments', _formatNumber(c.totalComments), const Color(0xFF2563EB))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Shares', _formatNumber(c.totalShares), const Color(0xFF10B981))),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildKpiBox('Followers', _formatNumber(c.followers), const Color(0xFF7C3AED))),
                  const SizedBox(width: 8),
                  Expanded(child: _buildKpiBox('Subscribers', _formatNumber(c.subscribers), const Color(0xFFF59E0B))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorHubScreen())),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1E1B4B), Color(0xFF312E81)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events_rounded, color: Color(0xFFFBBF24), size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CreatorHub Country & Global Rankings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      SizedBox(height: 2),
                      Text('Compare your rank, XP & trending topics by country', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildMotivationalFooter(data),
      ],
    );
  }

  Widget _buildMonetizationTab(SkayHighCreatorDashboardModel data) {
    final m = data.monetization;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1E40AF), Color(0xFF4F46E5)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total Estimated Revenue', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              const SizedBox(height: 6),
              Text(
                '\$${m.totalEstimatedEarningsUsd.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildDarkMiniStat('Stars', '\$${m.starsEarningsUsd.toStringAsFixed(2)}')),
                  Expanded(child: _buildDarkMiniStat('Gifts', '\$${m.giftsEarningsUsd.toStringAsFixed(2)}')),
                  Expanded(child: _buildDarkMiniStat('Wallet', '\$${m.availableWalletUsd.toStringAsFixed(2)}')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSectionCard(
          title: 'Creator Payout & Tools',
          subtitle: 'Manage earnings, ad boost wallet & KYC verification',
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFEDE9FE), child: Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF7C3AED))),
                title: const Text('Wallet & Withdraw Earnings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A))),
                subtitle: const Text('bKash, Nagad, Bank Transfer & USDT', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletIncomeScreen())),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFDBEAFE), child: Icon(Icons.rocket_launch_rounded, color: Color(0xFF2563EB))),
                title: const Text('Boost Wallet & Ad Center', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A))),
                subtitle: const Text('Promote posts & reach global audiences', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoostWalletScreen())),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFFD1FAE5), child: Icon(Icons.verified_user_rounded, color: Color(0xFF10B981))),
                title: const Text('International KYC Verification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A))),
                subtitle: const Text('Required for high-tier payouts & creator badge', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KycIntroLandingScreen())),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDarkMiniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14.5, fontWeight: FontWeight.w800)),
                    Text(subtitle, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11)),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildKpiBox(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: TextStyle(color: accent, fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _showCreatorTipsSheet(BuildContext context, SkayHighCreatorDashboardModel data) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFF16A34A), size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('SkayHigh Creator Growth Tips', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 8),
              _tipTile(Icons.translate_rounded, 'Enable Multi-Language Live Subtitles', 'Creators using AI Live Translation reach 2.4x more international viewers during broadcasts.'),
              _tipTile(Icons.star_rounded, 'Boost Stars During Peak Hours', 'Your highest activity is around ${data.timeSpent.dailyBars.isNotEmpty ? data.timeSpent.dailyBars.firstWhere((b) => b.isPeak, orElse: () => data.timeSpent.dailyBars.last).dateLabel : "evenings"}. Schedule Live Q&As then!'),
              _tipTile(Icons.bolt_rounded, 'Publish Quick Shorts Daily', 'Short 30–60s clips drive rapid Silver → Gold star tier upgrades and gift engagement.'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipTile(IconData icon, String title, String body) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: const Color(0xFF16A34A), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: Color(0xFF0F172A))),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BOTTOM NAVIGATION BAR (Matching Screenshot: Home, Explore, + Create, Notifications, Profile)
  // ---------------------------------------------------------------------------
  Widget _buildBottomNavBar(BuildContext context, int unreadCount) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _bottomItem(
                icon: Icons.home_rounded,
                label: 'Home',
                active: true,
                onTap: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
              _bottomItem(
                icon: Icons.play_circle_outline_rounded,
                label: 'Explore',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoFeedScreen())),
              ),
              // Central blue Create circle
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () => CreateComposerModal.show(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(colors: [Color(0xFF2575FC), Color(0xFF0E4CE4)]),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1D6FF2).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text('Create', style: TextStyle(color: Color(0xFF334155), fontSize: 10.5, fontWeight: FontWeight.w600)),
                ],
              ),
              _bottomItem(
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                badgeCount: unreadCount,
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                  _loadDashboard();
                },
              ),
              _bottomItem(
                icon: Icons.person_outline_rounded,
                label: 'Profile',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserProfileScreen())),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomItem({
    required IconData icon,
    required String label,
    bool active = false,
    int badgeCount = 0,
    required VoidCallback onTap,
  }) {
    final color = active ? const Color(0xFF1D6FF2) : const Color(0xFF334155);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, color: color, size: 24),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
