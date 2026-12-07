import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import 'video_search_series_screen.dart';
import 'wallet_income_screen.dart';
import '../widgets/moodko_bird_logo.dart';

class CreatorHubScreen extends StatefulWidget {
  final String initialCountry;

  const CreatorHubScreen({
    super.key,
    this.initialCountry = 'Bangladesh',
  });

  @override
  State<CreatorHubScreen> createState() => _CreatorHubScreenState();
}

class _CreatorHubScreenState extends State<CreatorHubScreen> with SingleTickerProviderStateMixin {
  final ApiClient _api = ApiClient();
  final TextEditingController _countrySearchController = TextEditingController();
  final TextEditingController _topicSearchController = TextEditingController();

  late TabController _leaderboardTabController;

  bool _isLoading = true;
  String _selectedCountry = 'Bangladesh';
  String _selectedCountryFlag = '🇧🇩';
  final String _timeframe = 'Apr 21 - Apr 27, 2025';
  int _activeLeaderboardScope = 0; // 0: Selected Country, 1: Global, 2: Friends

  CreatorHubDashboardModel? _dashboardData;
  List<CountryTrendingTopicModel> _filteredTopics = [];

  final List<Map<String, String>> _allSupportedCountries = [
    {'name': 'Bangladesh', 'code': 'BD', 'flag': '🇧🇩'},
    {'name': 'United States', 'code': 'US', 'flag': '🇺🇸'},
    {'name': 'Saudi Arabia', 'code': 'SA', 'flag': '🇸🇦'},
    {'name': 'India', 'code': 'IN', 'flag': '🇮🇳'},
    {'name': 'United Kingdom', 'code': 'GB', 'flag': '🇬🇧'},
    {'name': 'Canada', 'code': 'CA', 'flag': '🇨🇦'},
    {'name': 'United Arab Emirates', 'code': 'AE', 'flag': '🇦🇪'},
    {'name': 'Japan', 'code': 'JP', 'flag': '🇯🇵'},
    {'name': 'Germany', 'code': 'DE', 'flag': '🇩🇪'},
    {'name': 'Australia', 'code': 'AU', 'flag': '🇦🇺'},
    {'name': 'Singapore', 'code': 'SG', 'flag': '🇸🇬'},
    {'name': 'Malaysia', 'code': 'MY', 'flag': '🇲🇾'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCountry = widget.initialCountry;
    _leaderboardTabController = TabController(length: 2, vsync: this);
    _loadDashboard();
  }

  @override
  void dispose() {
    _leaderboardTabController.dispose();
    _countrySearchController.dispose();
    _topicSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard({String? countryOverride}) async {
    setState(() => _isLoading = true);
    final targetCountry = countryOverride ?? _selectedCountry;

    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;

    final res = await _api.fetchCreatorHubDashboard(
      token: token,
      country: targetCountry,
    );

    if (mounted) {
      if (res != null) {
        setState(() {
          _dashboardData = res;
          _selectedCountry = res.country;
          _selectedCountryFlag = res.countryFlag;
          _filteredTopics = res.countryTrendingTopics;
          _isLoading = false;
        });
      } else {
        // High fidelity fallback matching user screenshot
        _buildFallbackData(targetCountry);
      }
    }
  }

  void _buildFallbackData(String country) {
    String flag = '🇧🇩';
    final match = _allSupportedCountries.firstWhere(
      (c) => c['name']!.toLowerCase() == country.toLowerCase(),
      orElse: () => {'name': country, 'code': 'XX', 'flag': '🌐'},
    );
    flag = match['flag']!;

    final List<CountryTrendingTopicModel> topics = country.toLowerCase().contains('bangla')
        ? [
            CountryTrendingTopicModel(
              tag: '#DuniyaTakaarGolam',
              topicTitle: 'Duniya Takaar Golam (Hit Drama Series)',
              category: 'Drama & Entertainment',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 1250000,
              formattedPostCount: '1.2M Posts',
              trendBadge: '🔥 #1 Viral',
              summary: 'Record-breaking series drama trending across streaming platforms and social media.',
              isNationalIssue: false,
            ),
            CountryTrendingTopicModel(
              tag: '#BPL2026',
              topicTitle: 'Bangladesh Premier League 2026 (BPL T20)',
              category: 'Sports & Cricket',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 845000,
              formattedPostCount: '845K Posts',
              trendBadge: '🏏 Trending',
              summary: 'Thrilling tournament action with nationwide live discussion and match highlights.',
              isNationalIssue: true,
            ),
            CountryTrendingTopicModel(
              tag: '#MetroRailDhaka',
              topicTitle: 'Dhaka Metro Rail Extended Network & Schedule',
              category: 'National News & Transit',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 520000,
              formattedPostCount: '520K Posts',
              trendBadge: '⚡ Hot Topic',
              summary: 'Public transit updates, smart fare card recharge, and extended operating hours.',
              isNationalIssue: true,
            ),
            CountryTrendingTopicModel(
              tag: '#TechInnovationBD',
              topicTitle: 'Made in Bangladesh Smart Gadgets & Software',
              category: 'Technology & Startups',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 310000,
              formattedPostCount: '310K Posts',
              trendBadge: '🚀 Surging',
              summary: 'Showcase of homegrown AI and robotics innovations by Bangladeshi engineers.',
              isNationalIssue: false,
            ),
            CountryTrendingTopicModel(
              tag: '#StreetFoodDhaka',
              topicTitle: 'Old Dhaka & Dhanmondi Special Food Reviews',
              category: 'Food & Lifestyle',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 240000,
              formattedPostCount: '240K Posts',
              trendBadge: '🍲 Popular',
              summary: 'Viral food reviews and street delicacy exploration by prominent creators.',
              isNationalIssue: false,
            ),
            CountryTrendingTopicModel(
              tag: '#BanglaNatok',
              topicTitle: 'Romantic Dramas & Comedy Series',
              category: 'Entertainment',
              country: country,
              countryCode: 'BD',
              countryFlag: flag,
              postCount: 190000,
              formattedPostCount: '190K Posts',
              trendBadge: '🎭 Rising',
              summary: 'Weekly top releases featuring captivating performances and emotional storytelling.',
              isNationalIssue: false,
            ),
          ]
        : [
            CountryTrendingTopicModel(
              tag: '#${country.replaceAll(" ", "")}Trends',
              topicTitle: 'Top Cultural & Viral Discussions in $country',
              category: 'National & Media',
              country: country,
              countryCode: match['code']!,
              countryFlag: flag,
              postCount: 950000,
              formattedPostCount: '950K Posts',
              trendBadge: '🔥 #1 Viral',
              summary: 'What the citizens and creators in $country are talking about, sharing, and creating today.',
              isNationalIssue: true,
            ),
            CountryTrendingTopicModel(
              tag: '#${country.replaceAll(" ", "")}Tech',
              topicTitle: 'Innovation, AI & Future Tech in $country',
              category: 'Technology',
              country: country,
              countryCode: match['code']!,
              countryFlag: flag,
              postCount: 620000,
              formattedPostCount: '620K Posts',
              trendBadge: '🚀 Surging',
              summary: 'Breakthrough innovations and startup ecosystems buzzing across the country.',
              isNationalIssue: false,
            ),
          ];

    setState(() {
      _selectedCountry = country;
      _selectedCountryFlag = flag;
      _filteredTopics = topics;
      _dashboardData = CreatorHubDashboardModel(
        country: country,
        countryCode: match['code']!,
        countryFlag: flag,
        userCountryRank: 428,
        userGlobalRank: 2846,
        userXp: 8240,
        rankWeeklyChange: '+12 this week',
        countryLeaderboard: [
          LeaderboardEntryModel(
            rank: 1,
            creatorId: 'c-1',
            name: 'Tahmina Islam',
            avatarUrl: '',
            xp: 12450,
            country: country,
            countryCode: match['code']!,
            countryFlag: flag,
            badge: '👑',
            subscribersCount: '145K',
            category: 'Drama & Natok',
          ),
          LeaderboardEntryModel(
            rank: 2,
            creatorId: 'c-2',
            name: 'Rakib Hasan',
            avatarUrl: '',
            xp: 11230,
            country: country,
            countryCode: match['code']!,
            countryFlag: flag,
            badge: '🥈',
            subscribersCount: '98K',
            category: 'Tech & Gadgets',
          ),
          LeaderboardEntryModel(
            rank: 3,
            creatorId: 'c-3',
            name: 'Babu Sarder (You)',
            avatarUrl: '',
            xp: 8240,
            country: country,
            countryCode: match['code']!,
            countryFlag: flag,
            badge: '👑',
            subscribersCount: '76K',
            category: 'Lifestyle & Vlogs',
            isCurrentUser: true,
            rankChange: 12,
          ),
          LeaderboardEntryModel(
            rank: 4,
            creatorId: 'c-4',
            name: 'Sadia Akter',
            avatarUrl: '',
            xp: 7980,
            country: country,
            countryCode: match['code']!,
            countryFlag: flag,
            badge: '🥉',
            subscribersCount: '62K',
            category: 'Music & Art',
          ),
          LeaderboardEntryModel(
            rank: 5,
            creatorId: 'c-5',
            name: 'Nusrat Jahan',
            avatarUrl: '',
            xp: 6450,
            country: country,
            countryCode: match['code']!,
            countryFlag: flag,
            badge: '🎖️',
            subscribersCount: '45K',
            category: 'Education & Tips',
          ),
        ],
        globalLeaderboard: [
          LeaderboardEntryModel(
            rank: 1,
            creatorId: 'g-1',
            name: 'Alex Johnson',
            avatarUrl: '',
            xp: 98500,
            country: 'USA',
            countryCode: 'US',
            countryFlag: '🇺🇸',
            badge: '🏆',
            subscribersCount: '1.8M',
            category: 'Tech & Future',
          ),
          LeaderboardEntryModel(
            rank: 2,
            creatorId: 'g-2',
            name: 'Li Wei',
            avatarUrl: '',
            xp: 93400,
            country: 'China',
            countryCode: 'CN',
            countryFlag: '🇨🇳',
            badge: '🥈',
            subscribersCount: '1.5M',
            category: 'Digital Cinema',
          ),
          LeaderboardEntryModel(
            rank: 3,
            creatorId: 'g-3',
            name: 'Aiko Tanaka',
            avatarUrl: '',
            xp: 91200,
            country: 'Japan',
            countryCode: 'JP',
            countryFlag: '🇯🇵',
            badge: '🥉',
            subscribersCount: '1.2M',
            category: 'Animation & Design',
          ),
          LeaderboardEntryModel(
            rank: 4,
            creatorId: 'g-4',
            name: 'Babu Sarder',
            avatarUrl: '',
            xp: 88240,
            country: 'Bangladesh',
            countryCode: 'BD',
            countryFlag: '🇧🇩',
            badge: '👑',
            subscribersCount: '76K',
            category: 'Social & Multimedia',
            isCurrentUser: true,
            rankChange: 45,
          ),
          LeaderboardEntryModel(
            rank: 5,
            creatorId: 'g-5',
            name: 'Maria Garcia',
            avatarUrl: '',
            xp: 85120,
            country: 'Spain',
            countryCode: 'ES',
            countryFlag: '🇪🇸',
            badge: '🎖️',
            subscribersCount: '940K',
            category: 'Travel & Global Vlogs',
          ),
        ],
        countryTrendingTopics: topics,
        availableCountries: _allSupportedCountries.map((e) => e['name']!).toList(),
      );
      _isLoading = false;
    });
  }

  void _onFilterTopics(String query) {
    if (_dashboardData == null) return;
    if (query.trim().isEmpty) {
      setState(() => _filteredTopics = _dashboardData!.countryTrendingTopics);
      return;
    }
    final q = query.toLowerCase();
    setState(() {
      _filteredTopics = _dashboardData!.countryTrendingTopics.where((t) {
        return t.tag.toLowerCase().contains(q) ||
            t.topicTitle.toLowerCase().contains(q) ||
            t.category.toLowerCase().contains(q) ||
            t.summary.toLowerCase().contains(q);
      }).toList();
    });
  }

  void _showCountrySelectionDialog() {
    _countrySearchController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        List<Map<String, String>> modalCountries = List.from(_allSupportedCountries);

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Color(0xFF1E1B4B), // Premium deep indigo/slate
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '🌍 Select Country',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Search for countries to explore trending topics and creator leaderboards:',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  const SizedBox(height: 12),

                  // Search Bar for Countries inside Modal
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2D2A66),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF4338CA)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: Color(0xFFA5B4FC), size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _countrySearchController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: const InputDecoration(
                              hintText: 'Search country name (e.g. Bangladesh, USA, Saudi Arabia...)',
                              hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                              border: InputBorder.none,
                            ),
                            onChanged: (text) {
                              setModalState(() {
                                if (text.trim().isEmpty) {
                                  modalCountries = List.from(_allSupportedCountries);
                                } else {
                                  final q = text.toLowerCase();
                                  modalCountries = _allSupportedCountries.where((c) {
                                    return c['name']!.toLowerCase().contains(q) ||
                                        c['code']!.toLowerCase().contains(q);
                                  }).toList();
                                }
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Country List View
                  Expanded(
                    child: ListView.separated(
                      itemCount: modalCountries.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (context, index) {
                        final c = modalCountries[index];
                        final isSelected = c['name']!.toLowerCase() == _selectedCountry.toLowerCase();

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          leading: Text(c['flag']!, style: const TextStyle(fontSize: 26)),
                          title: Text(
                            c['name']!,
                            style: TextStyle(
                              color: isSelected ? const Color(0xFF38BDF8) : Colors.white,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            'Code: ${c['code']} • Trending Topics & Top Creators',
                            style: const TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                          trailing: isSelected
                              ? Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF38BDF8),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check, color: Colors.black, size: 14),
                                )
                              : const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
                          onTap: () {
                            Navigator.pop(context);
                            _loadDashboard(countryOverride: c['name']);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Dark slate / CreatorHub dark theme
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF8B5CF6)),
              )
            : RefreshIndicator(
                onRefresh: () => _loadDashboard(),
                color: const Color(0xFF8B5CF6),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  slivers: [
                    // 1. CreatorHub Top App Bar
                    SliverToBoxAdapter(
                      child: _buildTopBar(context),
                    ),

                    // 2. Welcome Banner ("Better Days Ahead")
                    SliverToBoxAdapter(
                      child: _buildWelcomeBanner(),
                    ),

                    // 3. 4 Key Stat Cards (Views, Engagement, New Subscribers, Earnings)
                    SliverToBoxAdapter(
                      child: _buildMetricCardsGrid(),
                    ),

                    // 4. Analytics Overview & Top Performing Content
                    SliverToBoxAdapter(
                      child: _buildAnalyticsAndTopContentSection(),
                    ),

                    // 5. Monetization & Goals Section
                    SliverToBoxAdapter(
                      child: _buildMonetizationAndGoalsSection(),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 16)),

                    // 6. THE CORE HIGHLIGHTED LEADERBOARD & COUNTRY TOPICS SECTION
                    SliverToBoxAdapter(
                      child: _buildHighlightedLeaderboardSection(),
                    ),

                    // 7. Level Up Your Journey Card
                    SliverToBoxAdapter(
                      child: _buildLevelUpJourneyCard(),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. TOP BAR: CreatorHub Brand, Search, Date Range, Icons
  // ---------------------------------------------------------------------------
  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF1E293B),
        border: Border(bottom: BorderSide(color: Color(0xFF334155), width: 0.8)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // SkayHigh App Logo & Title
              const SkayHighAppLogo(size: 36, borderRadius: 10),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'CreatorHub',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    'Create • Grow • Earn',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Date Filter Dropdown Badge (Apr 21 - Apr 27, 2025)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF475569)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today_rounded, color: Color(0xFF94A3B8), size: 12),
                    const SizedBox(width: 6),
                    Text(
                      _timeframe,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Bell icon with badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 18),
                  ),
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                      child: const Text('5', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),

              // User Avatar
              Consumer<AppState>(
                builder: (_, appState, __) {
                  final u = appState.currentUser;
                  final av = (u?.avatarUrl ?? '').trim();
                  final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
                  final initChar = (u?.displayName ?? 'C').trim().isNotEmpty ? (u?.displayName ?? 'C').trim()[0].toUpperCase() : 'C';
                  return CircleAvatar(
                    radius: 17,
                    backgroundColor: const Color(0xFF2563EB),
                    backgroundImage: validAv ? NetworkImage(av) : null,
                    child: validAv ? null : Text(initChar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Universal Top Search Bar: "Search anything..."
          Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: const [
                Icon(Icons.search, color: Color(0xFF64748B), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Search anything (creators, topics, videos, country)...',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. WELCOME BANNER ("Better Days Ahead")
  // ---------------------------------------------------------------------------
  Widget _buildWelcomeBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      height: 110,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF3B0764), Color(0xFF1E1B4B), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background scenic illustration overlay
          Positioned(
            right: -20,
            bottom: -10,
            child: Opacity(
              opacity: 0.25,
              child: Icon(Icons.terrain_rounded, size: 140, color: Colors.cyanAccent),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF8B5CF6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.stars_rounded, color: Colors.white, size: 12),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Welcome back',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Keep creating, keep growing! 🚀',
                        style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                // Stylized "Better Days Ahead" badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'Better',
                        style: TextStyle(color: Colors.white70, fontSize: 10, letterSpacing: 1),
                      ),
                      Text(
                        'Days Ahead',
                        style: TextStyle(color: Colors.amberAccent, fontSize: 13, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. 4 KEY METRIC CARDS (Exact match to screenshot)
  // ---------------------------------------------------------------------------
  Widget _buildMetricCardsGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'Total Views',
                  value: '124.5K',
                  growth: '↑ 32%',
                  icon: Icons.visibility_outlined,
                  iconColor: const Color(0xFF8B5CF6),
                  sparklineColor: const Color(0xFF8B5CF6),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricCard(
                  label: 'Engagement',
                  value: '8.5K',
                  growth: '↑ 28%',
                  icon: Icons.favorite_border_rounded,
                  iconColor: const Color(0xFFEC4899),
                  sparklineColor: const Color(0xFFEC4899),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'New Subscribers',
                  value: '12.5K',
                  growth: '↑ 45%',
                  icon: Icons.subscriptions_outlined,
                  iconColor: const Color(0xFF38BDF8),
                  sparklineColor: const Color(0xFF38BDF8),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricCard(
                  label: 'Total Earnings',
                  value: '\$248.75',
                  growth: '↑ 62%',
                  icon: Icons.monetization_on_outlined,
                  iconColor: const Color(0xFFF59E0B),
                  sparklineColor: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String label,
    required String value,
    required String growth,
    required IconData icon,
    required Color iconColor,
    required Color sparklineColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: iconColor, size: 20),
              Text(
                label,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  growth,
                  style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              // Mini visual sparkline wave
              Icon(Icons.show_chart_rounded, color: sparklineColor, size: 22),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. ANALYTICS OVERVIEW & TOP PERFORMING CONTENT
  // ---------------------------------------------------------------------------
  Widget _buildAnalyticsAndTopContentSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          // Analytics Chart Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Analytics Overview',
                          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Your performance at a glance',
                          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        _buildLegendItem('Views', const Color(0xFF8B5CF6)),
                        const SizedBox(width: 8),
                        _buildLegendItem('Engagement', const Color(0xFFEC4899)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tooltip indicator box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF475569)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('Apr 27 Snapshot', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      Text(
                        '92.4K Views  •  7.8K Engagement',
                        style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 7-day spline chart visualization mockup
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildChartDayColumn('Apr 21', 45, 20),
                    _buildChartDayColumn('Apr 22', 55, 28),
                    _buildChartDayColumn('Apr 23', 50, 24),
                    _buildChartDayColumn('Apr 24', 68, 38),
                    _buildChartDayColumn('Apr 25', 62, 32),
                    _buildChartDayColumn('Apr 26', 82, 44),
                    _buildChartDayColumn('Apr 27', 95, 52, isHighlighted: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Top Performing Content Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      '⭐ Top Performing Content',
                      style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'View All →',
                      style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _buildContentRow(
                  title: 'Beautiful Nature View',
                  date: 'Apr 26, 2025',
                  views: '52.4K',
                  likes: '3.2K',
                  comments: '1.1K',
                  imageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=400&q=80',
                  isTopPost: true,
                ),
                const Divider(color: Color(0xFF334155), height: 16),
                _buildContentRow(
                  title: 'Dream Big (Episode 1)',
                  date: 'Apr 24, 2025',
                  views: '38.7K',
                  likes: '2.8K',
                  comments: '867',
                  imageUrl: 'https://images.unsplash.com/photo-1533038590840-1cde6e668a91?auto=format&fit=crop&w=400&q=80',
                ),
                const Divider(color: Color(0xFF334155), height: 16),
                _buildContentRow(
                  title: 'Morning Vibes & Relaxation',
                  date: 'Apr 22, 2025',
                  views: '27.6K',
                  likes: '1.9K',
                  comments: '642',
                  imageUrl: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&w=400&q=80',
                ),
                const Divider(color: Color(0xFF334155), height: 16),
                _buildContentRow(
                  title: 'Better Days Ahead (Series Final)',
                  date: 'Apr 20, 2025',
                  views: '18.3K',
                  likes: '1.2K',
                  comments: '431',
                  imageUrl: 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?auto=format&fit=crop&w=400&q=80',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }

  Widget _buildChartDayColumn(String day, double heightViews, double heightEngagement, {bool isHighlighted = false}) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 14,
              height: heightViews,
              decoration: BoxDecoration(
                color: isHighlighted ? const Color(0xFF8B5CF6) : const Color(0xFF8B5CF6).withValues(alpha: 0.6),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 14,
              height: heightEngagement,
              decoration: BoxDecoration(
                color: isHighlighted ? const Color(0xFFEC4899) : const Color(0xFFEC4899).withValues(alpha: 0.6),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: TextStyle(
            color: isHighlighted ? Colors.white : const Color(0xFF64748B),
            fontSize: 9,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildContentRow({
    required String title,
    required String date,
    required String views,
    required String likes,
    required String comments,
    required String imageUrl,
    bool isTopPost = false,
  }) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            imageUrl,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 48,
              height: 48,
              color: const Color(0xFF334155),
              child: const Icon(Icons.videocam, color: Colors.white38),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (isTopPost) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF10B981), width: 0.8),
                      ),
                      child: const Text('Top Post', style: TextStyle(color: Color(0xFF10B981), fontSize: 8.5, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(date, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                  const SizedBox(width: 12),
                  const Icon(Icons.visibility, size: 10, color: Color(0xFF64748B)),
                  const SizedBox(width: 3),
                  Text(views, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                  const SizedBox(width: 8),
                  const Icon(Icons.favorite, size: 10, color: Color(0xFFEC4899)),
                  const SizedBox(width: 3),
                  Text(likes, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                  const SizedBox(width: 8),
                  const Icon(Icons.chat_bubble, size: 10, color: Color(0xFF38BDF8)),
                  const SizedBox(width: 3),
                  Text(comments, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 5. MONETIZATION & GOALS SECTION
  // ---------------------------------------------------------------------------
  Widget _buildMonetizationAndGoalsSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          // Monetization Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('💰 Monetization', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    InkWell(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletIncomeScreen()));
                      },
                      child: const Text('View Details →', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('Estimated Earnings', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                        SizedBox(height: 2),
                        Text('\$248.75  ↑ 62%', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                        Text('vs. previous 7 days', style: TextStyle(color: Color(0xFF64748B), fontSize: 10)),
                      ],
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletIncomeScreen()));
                      },
                      child: const Text('Payout Info', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _buildEarningBreakdownItem('Ad Revenue', '\$148.20', Icons.campaign_rounded, const Color(0xFF3B82F6))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildEarningBreakdownItem('Subscriptions', '\$68.50', Icons.subscriptions_rounded, const Color(0xFF8B5CF6))),
                    const SizedBox(width: 8),
                    Expanded(child: _buildEarningBreakdownItem('Tips & Gifts', '\$31.05', Icons.card_giftcard_rounded, const Color(0xFFEC4899))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Goals & Progress Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF334155), width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('🎯 Goals & Progress', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                    Text('View All →', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Circular indicator 82%
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF8B5CF6), width: 5),
                      ),
                      child: const Center(
                        child: Text(
                          '82%',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Reach 10K Subscribers', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          const Text('8,240 / 10,000 Subscribers', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: const LinearProgressIndicator(
                              value: 0.82,
                              color: Color(0xFF8B5CF6),
                              backgroundColor: Color(0xFF334155),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildGoalCheckItem('Complete 10 Posts', '10 / 10', true),
                const SizedBox(height: 6),
                _buildGoalCheckItem('Earn \$100', '\$68.50 / \$100', false, inProgress: true),
                const SizedBox(height: 6),
                _buildGoalCheckItem('Get 1K Comments', '842 / 1,000', false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningBreakdownItem(String label, String amount, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(amount, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildGoalCheckItem(String title, String progress, bool isDone, {bool inProgress = false}) {
    return Row(
      children: [
        Icon(
          isDone ? Icons.check_circle : (inProgress ? Icons.timelapse : Icons.radio_button_unchecked),
          color: isDone ? const Color(0xFF10B981) : (inProgress ? const Color(0xFF8B5CF6) : const Color(0xFF64748B)),
          size: 16,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: isDone ? Colors.white70 : Colors.white,
              fontSize: 11,
              decoration: isDone ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
        Text(
          progress,
          style: TextStyle(
            color: isDone ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 6. THE CORE HIGHLIGHTED LEADERBOARD & COUNTRY TRENDING TOPICS SECTION
  //    (Matches User Green Highlight & Bengali Request)
  // ---------------------------------------------------------------------------
  Widget _buildHighlightedLeaderboardSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header (Leaderboard & Subtitle)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('🏆', style: TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Leaderboard',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'See how you rank globally and in $_selectedCountry',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Showing top creators for $_selectedCountry')),
                    );
                  },
                  child: const Text(
                    'View All →',
                    style: TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // COUNTRY SEARCH BAR (Requested by user: "আর ওখানে মানে বাংলাদেশের ওখানে সার্চ বার থাকবে তার দেশ গুলোর জন্য")
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InkWell(
              onTap: _showCountrySelectionDialog,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF6366F1), width: 1.2),
                ),
                child: Row(
                  children: [
                    Text(_selectedCountryFlag, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _selectedCountry,
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('Selected Country', style: TextStyle(color: Color(0xFFA78BFA), fontSize: 9, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Tap to search or switch countries',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.search_rounded, color: Color(0xFFA78BFA), size: 20),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white54, size: 20),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Scope Pills: [Bangladesh] | [Global] | [Friends]
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildScopeTabItem(
                      index: 0,
                      label: '$_selectedCountryFlag $_selectedCountry',
                      isActive: _activeLeaderboardScope == 0,
                      onTap: () => setState(() => _activeLeaderboardScope = 0),
                    ),
                  ),
                  Expanded(
                    child: _buildScopeTabItem(
                      index: 1,
                      label: '🌐 Global',
                      isActive: _activeLeaderboardScope == 1,
                      onTap: () => setState(() => _activeLeaderboardScope = 1),
                    ),
                  ),
                  Expanded(
                    child: _buildScopeTabItem(
                      index: 2,
                      label: '👥 Friends',
                      isActive: _activeLeaderboardScope == 2,
                      onTap: () => setState(() => _activeLeaderboardScope = 2),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // SUB-TABS: [1. 🏆 Leaderboard] & [2. 🔥 Trending Topics in Country]
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF334155), width: 1)),
            ),
            child: TabBar(
              controller: _leaderboardTabController,
              indicatorColor: const Color(0xFF8B5CF6),
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF94A3B8),
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              tabs: [
                Tab(
                  icon: const Icon(Icons.leaderboard_rounded, size: 16),
                  text: 'Creator Leaderboard',
                ),
                Tab(
                  icon: const Icon(Icons.local_fire_department_rounded, size: 16, color: Colors.orangeAccent),
                  text: 'Country Trending Topics',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // TabBarView Content (Rankings vs Country Trending Topics)
          SizedBox(
            height: 490,
            child: TabBarView(
              controller: _leaderboardTabController,
              children: [
                // 1. Leaderboard Ranking Tab
                _buildLeaderboardRankingView(),

                // 2. Country Trending Topics & Public Discussion Tab ("টপিকে আছে ওই দেশে সেটা জনগণ জানতে পারবেন")
                _buildCountryTrendingTopicsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScopeTabItem({
    required int index,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF6D28D9) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isActive ? Colors.white : const Color(0xFF94A3B8),
              fontSize: 11.5,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 1: LEADERBOARD RANKINGS VIEW
  // ---------------------------------------------------------------------------
  Widget _buildLeaderboardRankingView() {
    final isGlobal = _activeLeaderboardScope == 1;
    final entries = isGlobal
        ? (_dashboardData?.globalLeaderboard ?? [])
        : (_dashboardData?.countryLeaderboard ?? []);

    final userRank = isGlobal ? '#2,846' : '#428';
    final userXp = isGlobal ? '88,240 XP' : '8,240 XP';
    final userChange = isGlobal ? '↑ 45 this week' : '↑ 12 this week';

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      children: [
        // Your Rank Highlight Card (Matching screenshot)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E1065), Color(0xFF1E1B4B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF7C3AED)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Your Rank', style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(userRank, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(width: 8),
                      Text(userChange, style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Your XP', style: TextStyle(color: Color(0xFFC4B5FD), fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(userXp, style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 18, fontWeight: FontWeight.w900)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // List of Ranked Creators
        ...entries.map((entry) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: entry.isCurrentUser ? const Color(0xFF3B0764).withValues(alpha: 0.6) : const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: entry.isCurrentUser ? const Color(0xFFA855F7) : const Color(0xFF334155),
                width: entry.isCurrentUser ? 1.5 : 0.8,
              ),
            ),
            child: Row(
              children: [
                // Rank number
                SizedBox(
                  width: 22,
                  child: Text(
                    '${entry.rank}',
                    style: TextStyle(
                      color: entry.rank <= 3 ? Colors.amberAccent : Colors.white54,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Creator Avatar
                CircleAvatar(
                  radius: 18,
                  backgroundImage: NetworkImage(entry.avatarUrl),
                  backgroundColor: const Color(0xFF334155),
                ),
                const SizedBox(width: 10),

                // Creator details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: entry.isCurrentUser ? const Color(0xFFF0ABFC) : Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (entry.isCurrentUser) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFF9333EA),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('YOU', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.category} • ${entry.subscribersCount} Subs',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                      ),
                    ],
                  ),
                ),

                // XP Points and Badge Icon
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${entry.xp} XP',
                          style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 6),
                        Text(entry.badge, style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // TAB 2: COUNTRY TRENDING TOPICS & CITIZEN PULSE
  //        ("টপিকে আছে ওই দেশে সেটা জনগণ জানতে পারবেন")
  // ---------------------------------------------------------------------------
  Widget _buildCountryTrendingTopicsView() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      children: [
        // Topic Search Bar inside selected country
        Container(
          height: 38,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF475569)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              const Icon(Icons.search, color: Color(0xFF38BDF8), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _topicSearchController,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Search topics in $_selectedCountry (Drama, Sports, News...)',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 11),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: _onFilterTopics,
                ),
              ),
              if (_topicSearchController.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _topicSearchController.clear();
                    _onFilterTopics('');
                  },
                  child: const Icon(Icons.close, color: Colors.white54, size: 16),
                ),
            ],
          ),
        ),

        // Citizen insight banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.public, color: Color(0xFF60A5FA), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Discover the most discussed and trending topics happening right now across $_selectedCountry!',
                  style: const TextStyle(color: Color(0xFFBFDBFE), fontSize: 10.5, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),

        // List of Trending Topics
        if (_filteredTopics.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            child: const Center(
              child: Text(
                'No trending topics found',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ),
          )
        else
          ..._filteredTopics.map((topic) {
            return InkWell(
              onTap: () {
                // If it's drama like "Duniya Takaar Golam", navigate to series search screen
                if (topic.tag.toLowerCase().contains('duniyatakaargolam') || topic.category.toLowerCase().contains('drama')) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VideoSearchSeriesScreen(
                        initialQuery: 'Duniya Takaar Golam',
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Exploring videos & discussions for ${topic.tag} in $_selectedCountry'),
                      backgroundColor: const Color(0xFF6D28D9),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: topic.isNationalIssue ? const Color(0xFFEF4444).withValues(alpha: 0.5) : const Color(0xFF334155),
                    width: topic.isNationalIssue ? 1.2 : 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              topic.tag,
                              style: const TextStyle(
                                color: Color(0xFF38BDF8),
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                topic.trendBadge,
                                style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 9.5, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          topic.formattedPostCount,
                          style: const TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      topic.topicTitle,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      topic.summary,
                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '📂 ${topic.category}',
                            style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 10),
                          ),
                        ),
                        Row(
                          children: const [
                            Text(
                              'View Videos & Posts',
                              style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF38BDF8), size: 10),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 7. LEVEL UP YOUR JOURNEY CARD
  // ---------------------------------------------------------------------------
  Widget _buildLevelUpJourneyCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF3B0764), Color(0xFF6B21A8), Color(0xFF1E1B4B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9333EA).withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.workspace_premium_rounded, color: Colors.amberAccent, size: 28),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Level Up Your Journey',
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                ),
                SizedBox(height: 2),
                Text(
                  'Create more. Get more. Reach new heights!',
                  style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 11),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B5CF6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Rewards Tier: Creator Gold Level • Next unlock at 10K XP'),
                  backgroundColor: Color(0xFF6D28D9),
                ),
              );
            },
            child: const Text('View Rewards', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
