import 'package:flutter/material.dart';

import '../../api_client.dart';
import 'p2p_agent_profile_screen.dart';
import 'creator_escrow_flow_screen.dart';
import 'exchange_identity_screen.dart';
import '../notifications_screen.dart';
import '../kyc/kyc_intro_landing_screen.dart';

class P2pTradingMarketScreen extends StatefulWidget {
  const P2pTradingMarketScreen({super.key});

  @override
  State<P2pTradingMarketScreen> createState() => _P2pTradingMarketScreenState();
}

class _P2pTradingMarketScreenState extends State<P2pTradingMarketScreen> {
  bool _isSellMode = true; // Sell (Red) vs Buy (Green)
  String _selectedTopTab = 'P2P';
  final String _selectedCurrency = 'BDT';
  final String _selectedCrypto = 'USDT';
  bool _isLoading = false;
  int _bottomNavIndex = 0;
  final List<Map<String, dynamic>> _merchants = [];

  @override
  void initState() {
    super.initState();
    _fetchLiveAgents();
  }

  Future<void> _fetchLiveAgents() async {
    setState(() => _isLoading = true);
    try {
      final agents = await ApiClient().fetchExchangeAgents();
      if (mounted) {
        setState(() {
          _merchants.clear();
          for (var i = 0; i < agents.length; i++) {
            final a = agents[i];
            _merchants.add({
              'code': a.agentCode,
              'name': a.displayName,
              'avatarChar': a.displayName.isNotEmpty ? a.displayName[0] : 'A',
              'avatarColor': i % 2 == 0 ? const Color(0xFF10B981) : const Color(0xFF6366F1),
              'trades': '${a.totalOrders} Trades (${a.successRate.toStringAsFixed(2)}%)',
              'rating': '${a.rating.toStringAsFixed(2)}%',
              'sellPrice': a.pricePerUsdtBdt.toStringAsFixed(2),
              'buyPrice': (a.pricePerUsdtBdt + 2.35).toStringAsFixed(2),
              'limit': '${a.minTradeLimitBdt.toStringAsFixed(0)} - ${a.maxTradeLimitBdt.toStringAsFixed(0)} BDT',
              'availableUsdt': '${(a.availableLiquidityBdt / (a.pricePerUsdtBdt > 0 ? a.pricePerUsdtBdt : 120)).toStringAsFixed(2)} USDT',
              'time': a.avgResponseTime,
              'methods': a.supportedMethods.map((m) => {
                'name': '$m Personal',
                'color': m.contains('Nagad') ? Colors.orangeAccent : Colors.redAccent,
              }).toList(),
              'isPromoted': i == 0,
            });
          }
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openTradeActionModal(Map<String, dynamic> merchant) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreatorEscrowFlowScreen(initialStep: 3),
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filter P2P Merchants', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.sort_by_alpha, color: Color(0xFF10B981)),
                title: const Text('Sort by Best Price', style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() {
                    _merchants.sort((a, b) => (double.tryParse(a['sellPrice']?.toString() ?? '0') ?? 0)
                        .compareTo(double.tryParse(b['sellPrice']?.toString() ?? '0') ?? 0));
                  });
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: const Icon(Icons.star, color: Colors.amber),
                title: const Text('Sort by Merchant Rating', style: TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() {
                    _merchants.sort((a, b) => (b['rating']?.toString() ?? '').compareTo(a['rating']?.toString() ?? ''));
                  });
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF131722), // Binance / Trading deep dark theme
      appBar: AppBar(
        backgroundColor: const Color(0xFF131722),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: ['Express', 'P2P', 'Lifestyle'].map((tab) {
            final isSel = _selectedTopTab == tab;
            return GestureDetector(
              onTap: () => setState(() => _selectedTopTab = tab),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  tab,
                  style: TextStyle(
                    color: isSel ? Colors.white : Colors.white54,
                    fontSize: 16,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white70),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
      body: Column(
        children: [
          // KYC Notice Banner
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KycIntroLandingScreen()),
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFF33200B),
              child: const Row(
                children: [
                  Icon(Icons.error_outline, color: Color(0xFFFBBF24), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Complete KYC to make your first trade >',
                      style: TextStyle(color: Color(0xFFFDE68A), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Buy / Sell Switcher & Currency Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Buy / Sell Capsule
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E232F),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _isSellMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: !_isSellMode ? Colors.white12 : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            'Buy',
                            style: TextStyle(
                              color: !_isSellMode ? Colors.white : Colors.white60,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _isSellMode = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            color: _isSellMode ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            'Sell',
                            style: TextStyle(
                              color: _isSellMode ? const Color(0xFF131722) : Colors.white60,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Currency Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E232F),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Text(_selectedCurrency, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Filter Row: USDT, Amount, Payment, Filter Icon
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _buildFilterChip(
                  icon: Icons.monetization_on,
                  iconColor: const Color(0xFF10B981),
                  label: _selectedCrypto,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(label: 'Amount'),
                const SizedBox(width: 8),
                _buildFilterChip(label: 'Payment'),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.tune, color: Colors.white70, size: 20),
                  onPressed: _showFilterSheet,
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Merchant List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7F32FF)))
                : _merchants.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('No verified agents found in database.', style: TextStyle(color: Colors.white54)),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _fetchLiveAgents,
                              icon: const Icon(Icons.refresh, color: Color(0xFF06B6D4), size: 16),
                              label: const Text('Refresh Agents', style: TextStyle(color: Color(0xFF06B6D4))),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchLiveAgents,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: _merchants.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final m = _merchants[index];
                            return _buildMerchantCard(m);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({IconData? icon, Color? iconColor, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1E232F),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: iconColor, size: 14),
            const SizedBox(width: 4),
          ],
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_drop_down, color: Colors.white38, size: 16),
        ],
      ),
    );
  }

  Widget _buildMerchantCard(Map<String, dynamic> m) {
    final price = _isSellMode ? m['sellPrice'] : m['buyPrice'];
    final actionBtnColor = _isSellMode ? const Color(0xFFF43F5E) : const Color(0xFF10B981);
    final actionBtnText = _isSellMode ? 'Sell' : 'Buy';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F2C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (m['isPromoted'] == true) ...[
            const Row(
              children: [
                Icon(Icons.bolt, color: Colors.amber, size: 14),
                SizedBox(width: 4),
                Text('Promoted Ad', style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Merchant Header - Tappable to open Agent Profile
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => P2pAgentProfileScreen(
                    agentCode: m['code'] as String? ?? 'AG-BD-1028',
                    agentName: m['name'] as String? ?? 'Ariyan Global Exchange',
                    rating: m['rating'] as String? ?? '99.8%',
                    trades: m['trades'] as String? ?? '1,428 Orders',
                    sellPrice: m['sellPrice'] as String? ?? '122.15',
                    buyPrice: m['buyPrice'] as String? ?? '124.50',
                    limit: m['limit'] as String? ?? '1,000 - 250,000 BDT',
                    availableUsdt: m['availableUsdt'] as String? ?? '12,450.00 USDT',
                    avatarColor: (m['avatarColor'] as Color?) ?? const Color(0xFF10B981),
                  ),
                ),
              );
            },
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: m['avatarColor'] as Color,
                  child: Text(
                    m['avatarChar'] as String,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                Text(m['name'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(width: 6),
                const Icon(Icons.verified, color: Colors.amber, size: 14),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Colors.white38, size: 18),
              ],
            ),
          ),

          const SizedBox(height: 4),
          // Stats Row
          Row(
            children: [
              Text('Trade: ${m['trades']}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
              const SizedBox(width: 8),
              const Icon(Icons.thumb_up_alt_outlined, color: Colors.white38, size: 11),
              Text(' ${m['rating']}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),

          const SizedBox(height: 12),

          // Price & Action Button Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      const Text('Tk. ', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
                      Text(
                        '${price ?? '0.00'}',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                      const Text(' /USDT', style: TextStyle(color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Limit  ${m['limit']}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text('Available  ${m['availableUsdt']}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Payment method tags
                  ...((m['methods'] as List? ?? []).map((method) {
                    final methodMap = method is Map ? method : <String, dynamic>{};
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(methodMap['name']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 10)),
                          const SizedBox(width: 4),
                          Container(width: 3, height: 10, color: (methodMap['color'] as Color?) ?? Colors.amber),
                        ],
                      ),
                    );
                  })),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, color: Colors.white38, size: 12),
                      Text(' ${m['time']}', style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 32,
                    width: 90,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: actionBtnColor,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => _openTradeActionModal(m),
                      child: Text(
                        actionBtnText,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final items = [
      {'icon': Icons.groups_2_outlined, 'active': Icons.groups_2, 'label': 'P2P'},
      {'icon': Icons.assignment_outlined, 'active': Icons.assignment, 'label': 'Orders'},
      {'icon': Icons.chat_bubble_outline, 'active': Icons.chat_bubble, 'label': 'Chat'},
      {'icon': Icons.person_outline, 'active': Icons.person, 'label': 'Profile'},
    ];

    return Container(
      color: const Color(0xFF131722),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (idx) {
          final isSel = _bottomNavIndex == idx;
          final it = items[idx];
          return GestureDetector(
            onTap: () {
              setState(() => _bottomNavIndex = idx);
              if (idx == 1) {
                // Navigate to orders / escrow
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorEscrowFlowScreen(initialStep: 6)));
              } else if (idx == 3) {
                // Navigate to exchange identity
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ExchangeIdentityScreen()));
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isSel ? (it['active'] as IconData) : (it['icon'] as IconData),
                  color: isSel ? const Color(0xFFFBBF24) : Colors.white38,
                  size: 22,
                ),
                const SizedBox(height: 2),
                Text(
                  it['label'] as String,
                  style: TextStyle(
                    color: isSel ? const Color(0xFFFBBF24) : Colors.white38,
                    fontSize: 10,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
