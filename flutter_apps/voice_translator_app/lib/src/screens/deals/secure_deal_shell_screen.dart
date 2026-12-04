import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_state.dart';
import '../../models/deal_models.dart';
import '../../services/deal_manager_service.dart';
import '../../theme/app_theme.dart';
import '../exchange/p2p_agent_profile_screen.dart';
import '../exchange/p2p_trading_market_screen.dart';
import '../wallet_income_screen.dart';

class SecureDealShellScreen extends StatefulWidget {
  final int initialTab;

  const SecureDealShellScreen({super.key, this.initialTab = 0});

  @override
  State<SecureDealShellScreen> createState() => _SecureDealShellScreenState();
}

class _SecureDealShellScreenState extends State<SecureDealShellScreen> {
  late int _selectedTab;
  final DealManagerService _dealService = DealManagerService();
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _dealService.addListener(_onServiceUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      String? token;
      try {
        token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      } catch (_) {}
      if (token != null && token.trim().isNotEmpty && !token.startsWith('demo-')) {
        _dealService.syncWithBackend(token: token);
      }
    });
  }

  @override
  void dispose() {
    _dealService.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(Icons.security, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SecureDeal Escrow',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Trusted P2P Deals & Escrow Protection',
                    style: TextStyle(color: Colors.white54, fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.support_agent_rounded, color: Color(0xFF10B981)),
            tooltip: 'P2P Escrow Agent Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const P2pAgentProfileScreen(
                    agentCode: 'AG-BD-1028',
                    agentName: 'Ariyan Global Exchange',
                    rating: '99.8%',
                    trades: '1,428 Orders (99.8%)',
                    sellPrice: '122.15',
                    buyPrice: '124.50',
                    limit: '1,000 - 250,000 BDT',
                    availableUsdt: '12,450.00 USDT',
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: AppTheme.cosmicAccentCyan),
            tooltip: 'Connect Deal Code',
            onPressed: _showConnectDealModal,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.white70),
            onPressed: _showHowItWorksModal,
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _buildDealsHubTab(),
          _buildMarketplaceTab(),
          _buildEscrowWalletTab(),
          _buildDisputeCenterTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (idx) => setState(() => _selectedTab = idx),
        backgroundColor: AppTheme.cosmicCardBg,
        selectedItemColor: AppTheme.cosmicAccentCyan,
        unselectedItemColor: Colors.white38,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.handshake_outlined), activeIcon: Icon(Icons.handshake), label: 'My Deals'),
          BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), activeIcon: Icon(Icons.storefront), label: 'Gigs Market'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_outlined), activeIcon: Icon(Icons.account_balance_wallet), label: 'Escrow Wallet'),
          BottomNavigationBarItem(icon: Icon(Icons.gavel_outlined), activeIcon: Icon(Icons.gavel), label: 'Disputes'),
        ],
      ),
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.cosmicAccentPurple,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Create Deal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: _showCreateDealModal,
            )
          : null,
    );
  }

  // ==================== TAB 1: DEALS HUB ====================
  Widget _buildDealsHubTab() {
    final deals = _dealService.deals.where((d) {
      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'In Progress') return d.status == DealStatus.inProgress || d.status == DealStatus.escrowFunded;
      if (_selectedFilter == 'Delivered') return d.status == DealStatus.delivered;
      if (_selectedFilter == 'Completed') return d.status == DealStatus.completed;
      if (_selectedFilter == 'Disputed') return d.status == DealStatus.disputed;
      return true;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Escrow Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF31104B), Color(0xFF1E1145), Color(0xFF0F172A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_user, color: Color(0xFF10B981), size: 16),
                        SizedBox(width: 6),
                        Text(
                          '100% Escrow Protection Active',
                          style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_dealService.deals.length} Active Deals',
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Total Escrow Locked Balance', style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  '৳${_dealService.escrowLockedBalance.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cosmicAccentPurple,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.add_circle_outline, color: Colors.white, size: 18),
                        label: const Text('New Deal', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        onPressed: _showCreateDealModal,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.cosmicAccentCyan),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.link, color: AppTheme.cosmicAccentCyan, size: 18),
                        label: const Text('Connect Code', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12, fontWeight: FontWeight.bold)),
                        onPressed: _showConnectDealModal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'In Progress', 'Delivered', 'Completed', 'Disputed'].map((f) {
                final isSel = _selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f, style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 12)),
                    selected: isSel,
                    selectedColor: AppTheme.cosmicAccentPurple,
                    backgroundColor: AppTheme.cosmicCardBg,
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),

          // Deals List
          if (deals.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.inbox, color: Colors.white24, size: 48),
                  SizedBox(height: 12),
                  Text('No deals found under this category', style: TextStyle(color: Colors.white54, fontSize: 13)),
                ],
              ),
            )
          else
            ...deals.map((d) => _buildDealCard(d)),
        ],
      ),
    );
  }

  Widget _buildDealCard(SecureDeal deal) {
    Color statusColor;
    switch (deal.status) {
      case DealStatus.created:
        statusColor = Colors.amber;
        break;
      case DealStatus.escrowFunded:
        statusColor = const Color(0xFF38BDF8);
        break;
      case DealStatus.inProgress:
        statusColor = const Color(0xFFA855F7);
        break;
      case DealStatus.delivered:
        statusColor = const Color(0xFFF59E0B);
        break;
      case DealStatus.completed:
        statusColor = const Color(0xFF10B981);
        break;
      case DealStatus.disputed:
        statusColor = const Color(0xFFEF4444);
        break;
      case DealStatus.cancelled:
        statusColor = Colors.grey;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  deal.dealCode,
                  style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 3, backgroundColor: statusColor),
                    const SizedBox(width: 5),
                    Text(
                      deal.status.label,
                      style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            deal.title,
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            deal.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.35),
                backgroundImage: deal.counterpartyAvatar.trim().isNotEmpty ? NetworkImage(deal.counterpartyAvatar) : null,
                child: deal.counterpartyAvatar.trim().isEmpty
                    ? Text(
                        deal.counterpartyName.isNotEmpty ? deal.counterpartyName[0].toUpperCase() : 'P',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  deal.counterpartyName,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              Text(
                '৳${deal.amount.toStringAsFixed(0)}',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_outlined, color: Colors.white38, size: 14),
                  const SizedBox(width: 4),
                  Text(
                    'Deadline: ${_formatDate(deal.deadline)}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                ],
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _openDealDetails(deal),
                child: const Text('View Deal', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== TAB 2: MARKETPLACE GIGS ====================
  Widget _buildMarketplaceTab() {
    final posts = _dealService.marketplacePosts;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: posts.length,
      itemBuilder: (context, i) {
        final p = posts[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.35),
                    backgroundImage: p.authorAvatar.trim().isNotEmpty ? NetworkImage(p.authorAvatar) : null,
                    child: p.authorAvatar.trim().isEmpty
                        ? Text(
                            p.authorName.isNotEmpty ? p.authorName[0].toUpperCase() : 'C',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.authorName, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        Text(p.category, style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 11)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '৳${p.budget.toStringAsFixed(0)}',
                      style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(p.title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(p.description, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${p.proposalsCount} Proposals submitted', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _showProposalModal(p),
                    child: const Text('Send Proposal', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTopUpWalletModal() {
    final amountCtrl = TextEditingController(text: '1000');
    final refCtrl = TextEditingController();
    String selectedMethod = 'bKash';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.add_card, color: Color(0xFF10B981), size: 24),
                  SizedBox(width: 8),
                  Text('Deposit Funds to Escrow Wallet', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              const Text('Add funds to your secure wallet for smart deals and escrow protection', style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 16),

              // Method Chips
              const Text('Select Payment Method:', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['bKash', 'Nagad', 'Rocket', 'Card / Bank'].map((m) {
                  final isSel = selectedMethod == m;
                  return ChoiceChip(
                    label: Text(m),
                    selected: isSel,
                    onSelected: (_) => setModalState(() => selectedMethod = m),
                    selectedColor: const Color(0xFF6366F1),
                    backgroundColor: const Color(0xFF2B3245),
                    labelStyle: TextStyle(color: isSel ? Colors.white : Colors.white70, fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Amount Input
              const Text('Deposit Amount (BDT):', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  prefixText: '৳ ',
                  prefixStyle: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  filled: true,
                  fillColor: const Color(0xFF2B3245),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 8),
              // Quick Amount Presets
              Row(
                children: [500, 1000, 5000, 10000].map((amt) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      label: Text('৳$amt', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      backgroundColor: const Color(0xFF2B3245),
                      onPressed: () => setModalState(() => amountCtrl.text = amt.toString()),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // TrxID / Ref
              TextField(
                controller: refCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Transaction ID / Reference (Optional)',
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                  filled: true,
                  fillColor: const Color(0xFF2B3245),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                  label: const Text('Complete Deposit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  onPressed: () async {
                    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (amount <= 0) return;
                    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                    final messenger = ScaffoldMessenger.of(context);
                    if (token.isNotEmpty && !token.startsWith('demo-')) {
                      final ok = await _dealService.topUpWalletAsync(
                        token: token,
                        amountUsd: amount,
                        method: selectedMethod,
                      );
                      if (!modalCtx.mounted) return;
                      Navigator.pop(modalCtx);
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: ok ? const Color(0xFF10B981) : Colors.redAccent,
                          content: Text(ok
                              ? '✅ Deposited \$${amount.toStringAsFixed(2)} to escrow wallet!'
                              : 'Deposit failed. Please check your amount and try again.'),
                        ),
                      );
                      return;
                    }
                    _dealService.topUpWallet(
                      amount: amount,
                      method: selectedMethod,
                      reference: refCtrl.text.trim(),
                    );
                    Navigator.pop(modalCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF10B981),
                        content: Text('✅ ৳${amount.toStringAsFixed(0)} deposited to escrow wallet successfully!'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWithdrawModal() {
    final amountCtrl = TextEditingController(text: '500');
    final accountCtrl = TextEditingController();
    String selectedMethod = 'bKash';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.arrow_upward, color: Color(0xFFF43F5E), size: 24),
                  SizedBox(width: 8),
                  Text('টাকা উত্তোলন (Withdraw Funds)', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              Text('উত্তোলনযোগ্য ব্যালেন্স: ৳${_dealService.availableBalance.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),

              // Payout Methods
              const Text('উত্তোলনের মেথড নির্বাচন করুন:', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['bKash', 'Nagad', 'Rocket', 'Bank Account'].map((m) {
                  final isSel = selectedMethod == m;
                  return ChoiceChip(
                    label: Text(m),
                    selected: isSel,
                    onSelected: (_) => setModalState(() => selectedMethod = m),
                    selectedColor: const Color(0xFFF43F5E),
                    backgroundColor: const Color(0xFF2B3245),
                    labelStyle: TextStyle(color: isSel ? Colors.white : Colors.white70, fontSize: 12, fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Account Number Input
              TextField(
                controller: accountCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Account / Mobile Number (01XXXXXXXXX)',
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF2B3245),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),

              // Amount Input
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  prefixText: '৳ ',
                  prefixStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  hintText: 'উত্তোলনের পরিমাণ',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF2B3245),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF43F5E),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.arrow_upward, color: Colors.white),
                  label: const Text('উত্তোলন নিশ্চিত করুন', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  onPressed: () async {
                    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (amount > _dealService.availableBalance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: Colors.redAccent, content: Text('অপর্যাপ্ত ব্যালেন্স! আপনার উত্তোলনযোগ্য ব্যালেন্স কম।')),
                      );
                      return;
                    }
                    if (amount <= 0 || accountCtrl.text.trim().isEmpty) return;
                    final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                    final messenger = ScaffoldMessenger.of(context);
                    if (token.isNotEmpty && !token.startsWith('demo-')) {
                      final ok = await _dealService.withdrawFundsAsync(
                        token: token,
                        amountUsd: amount,
                        method: selectedMethod,
                        accountNumber: accountCtrl.text.trim(),
                      );
                      if (!modalCtx.mounted) return;
                      Navigator.pop(modalCtx);
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: ok ? const Color(0xFF10B981) : Colors.redAccent,
                          content: Text(ok
                              ? '✅ Withdrawal of \$${amount.toStringAsFixed(2)} submitted!'
                              : 'Withdrawal failed. Check your balance and details.'),
                        ),
                      );
                      return;
                    }
                    _dealService.withdrawFunds(
                      amount: amount,
                      method: selectedMethod,
                      accountNumber: accountCtrl.text.trim(),
                    );
                    Navigator.pop(modalCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: const Color(0xFF10B981),
                        content: Text('✅ ৳${amount.toStringAsFixed(0)} উত্তোলনের রিকোয়েস্ট সফলভাবে জমা হয়েছে!'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== TAB 3: ESCROW WALLET ====================
  Widget _buildEscrowWalletTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wallet Overview Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4338CA), Color(0xFF6D28D9), Color(0xFF31104B)],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6D28D9).withValues(alpha: 0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Available Escrow Balance (উত্তোলনযোগ্য ব্যালেন্স)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                Text(
                  '৳${_dealService.availableBalance.toStringAsFixed(2)}',
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Locked in Escrow', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        Text('৳${_dealService.escrowLockedBalance.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Earned', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        Text('৳${_dealService.totalEarned.toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(color: Colors.white24, height: 1),
                const SizedBox(height: 14),

                // Top-Up & Withdraw Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.add_circle_outline, color: Colors.white, size: 18),
                        label: const Text('Add Money', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        onPressed: _showTopUpWalletModal,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.15),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 18),
                        label: const Text('Withdraw', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        onPressed: _showWithdrawModal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1. Personal Main Wallet & Rewards Link Card (নিজের ব্যক্তিগত ওয়ালেট)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF38BDF8).withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF38BDF8), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'আমার ব্যক্তিগত মূল ওয়ালেট',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'ব্যালেন্স: \$532.45 • রিওয়ার্ড কয়েন: 2,450 XP',
                        style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF38BDF8),
                    foregroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WalletIncomeScreen()),
                    );
                  },
                  child: const Text('ওপেন করুন', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. Verified P2P Agents for Escrow (বিটুপি এজেন্টদের প্রোফাইল ও লেনদেন)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'যাচাইকৃত P2P এজেন্টসমূহ (লেনদেন পার্টনার্স)',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const P2pTradingMarketScreen()),
                  );
                },
                child: const Text('সব এজেন্ট', style: TextStyle(color: Color(0xFF10B981), fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // P2P Agent 1: Ariyan Global Exchange
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppTheme.cosmicCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF10B981),
                  child: const Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Flexible(child: Text('Ariyan Global Exchange', overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
                          SizedBox(width: 4),
                          Icon(Icons.verified, color: Colors.amber, size: 14),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '1,428 Trades (99.8%) • লিমিট: ৳1k - 250k',
                        style: TextStyle(color: Colors.white54, fontSize: 10),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.pink.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                            child: const Text('bKash', style: TextStyle(color: Colors.pinkAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                            child: const Text('Nagad', style: TextStyle(color: Colors.orangeAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                            child: const Text('Bank', style: TextStyle(color: Colors.tealAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const P2pAgentProfileScreen(
                          agentCode: 'AG-BD-1028',
                          agentName: 'Ariyan Global Exchange',
                          rating: '99.8%',
                          trades: '1,428 Orders (99.8%)',
                          sellPrice: '122.15',
                          buyPrice: '124.50',
                          limit: '1,000 - 250,000 BDT',
                          availableUsdt: '12,450.00 USDT',
                          avatarColor: Color(0xFF10B981),
                        ),
                      ),
                    );
                  },
                  child: const Text('প্রোফাইল', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // P2P Agent 2: FastPay BD Express
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.cosmicCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF6366F1),
                  child: const Text('F', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Flexible(child: Text('FastPay BD Express', overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold))),
                          SizedBox(width: 4),
                          Icon(Icons.verified, color: Colors.amber, size: 14),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '982 Trades (99.5%) • লিমিট: ৳500 - 150k',
                        style: TextStyle(color: Colors.white54, fontSize: 10),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.purple.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                            child: const Text('Rocket', style: TextStyle(color: Colors.purpleAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: Colors.cyan.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                            child: const Text('USDT', style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const P2pAgentProfileScreen(
                          agentCode: 'AG-BD-2041',
                          agentName: 'FastPay BD Express',
                          rating: '99.5%',
                          trades: '982 Orders (99.5%)',
                          sellPrice: '122.30',
                          buyPrice: '124.60',
                          limit: '500 - 150,000 BDT',
                          availableUsdt: '8,200.00 USDT',
                          avatarColor: Color(0xFF6366F1),
                        ),
                      ),
                    );
                  },
                  child: const Text('প্রোফাইল', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          const Text('Escrow Transaction Ledger (লেনদেন হিস্ট্রি)', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),

          ..._dealService.transactions.map((tx) {
            final isCredit = tx.amount > 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isCredit ? const Color(0xFF10B981).withValues(alpha: 0.15) : Colors.redAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isCredit ? Icons.arrow_downward : Icons.lock_outline,
                      color: isCredit ? const Color(0xFF10B981) : Colors.redAccent,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tx.title, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(_formatDate(tx.timestamp), style: const TextStyle(color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                  ),
                  Text(
                    '${isCredit ? '+' : ''}৳${tx.amount.abs().toStringAsFixed(0)}',
                    style: TextStyle(
                      color: isCredit ? const Color(0xFF10B981) : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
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

  // ==================== TAB 4: DISPUTE CENTER ====================
  Widget _buildDisputeCenterTab() {
    final disputedDeals = _dealService.deals.where((d) => d.status == DealStatus.disputed).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.gavel, color: Color(0xFFEF4444), size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('SecureDeal 24/7 Mediation Center', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      SizedBox(height: 2),
                      Text('If work quality or delivery terms disagree, the escrow amount remains locked until resolved.', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Active Dispute Cases', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (disputedDeals.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(Icons.sentiment_satisfied_alt, color: Color(0xFF10B981), size: 44),
                  SizedBox(height: 8),
                  Text('Zero Active Disputes! All your deals are running safely.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            )
          else
            ...disputedDeals.map((d) => _buildDealCard(d)),
        ],
      ),
    );
  }

  // ==================== MODALS & ACTIONS ====================

  void _showCreateDealModal() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final partyCtrl = TextEditingController();
    DealRole selectedRole = DealRole.buyer;
    String selectedCategory = 'Mobile App Development';
    int days = 7;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Create New Secure Deal', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close, color: Colors.white60), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text('I am creating this deal as:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Buyer / Client 🛒')),
                            selected: selectedRole == DealRole.buyer,
                            selectedColor: AppTheme.cosmicAccentPurple,
                            backgroundColor: AppTheme.cosmicBackground,
                            onSelected: (_) => setModalState(() => selectedRole = DealRole.buyer),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('Seller / Freelancer 💼')),
                            selected: selectedRole == DealRole.seller,
                            selectedColor: AppTheme.cosmicAccentPurple,
                            backgroundColor: AppTheme.cosmicBackground,
                            onSelected: (_) => setModalState(() => selectedRole = DealRole.seller),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Deal Title',
                        labelStyle: const TextStyle(color: Colors.white60),
                        hintText: 'e.g. Flutter Video App Design',
                        hintStyle: const TextStyle(color: Colors.white30),
                        filled: true,
                        fillColor: AppTheme.cosmicBackground,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: partyCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: selectedRole == DealRole.buyer ? 'Seller / Freelancer Name' : 'Buyer / Client Name',
                        labelStyle: const TextStyle(color: Colors.white60),
                        hintText: 'e.g. Tanzin Ahmed',
                        hintStyle: const TextStyle(color: Colors.white30),
                        filled: true,
                        fillColor: AppTheme.cosmicBackground,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: amountCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Escrow Amount (৳)',
                              labelStyle: const TextStyle(color: Colors.white60),
                              hintText: '15000',
                              hintStyle: const TextStyle(color: Colors.white30),
                              filled: true,
                              fillColor: AppTheme.cosmicBackground,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppTheme.cosmicBackground,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: days,
                                dropdownColor: AppTheme.cosmicCardBg,
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                items: const [
                                  DropdownMenuItem(value: 3, child: Text('3 Days')),
                                  DropdownMenuItem(value: 7, child: Text('7 Days')),
                                  DropdownMenuItem(value: 14, child: Text('14 Days')),
                                  DropdownMenuItem(value: 30, child: Text('30 Days')),
                                ],
                                onChanged: (v) => setModalState(() => days = v ?? 7),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'Terms & Deliverables Description',
                        labelStyle: const TextStyle(color: Colors.white60),
                        hintText: 'Specify requirements and milestone deliverables...',
                        hintStyle: const TextStyle(color: Colors.white30),
                        filled: true,
                        fillColor: AppTheme.cosmicBackground,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.cosmicAccentPurple,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          final title = titleCtrl.text.trim();
                          final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                          final party = partyCtrl.text.trim().isEmpty ? 'Partner User' : partyCtrl.text.trim();

                          if (title.isEmpty || amount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter a title and valid amount')),
                            );
                            return;
                          }

                          final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                          Navigator.pop(ctx);
                          if (token.isNotEmpty && !token.startsWith('demo-')) {
                            final messenger = ScaffoldMessenger.of(context);
                            final serverDeal = await _dealService.createDealAsync(
                              token: token,
                              title: title,
                              description: descCtrl.text.trim(),
                              category: selectedCategory,
                              role: selectedRole,
                              amount: amount,
                              counterpartyName: party,
                              daysDuration: days,
                            );
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                backgroundColor: serverDeal != null ? AppTheme.cosmicAccentPurple : Colors.redAccent,
                                content: Text(serverDeal != null
                                    ? 'Deal ${serverDeal.dealCode} created & saved!'
                                    : 'Failed to create deal on server.'),
                              ),
                            );
                            return;
                          }

                          final newDeal = _dealService.createDeal(
                            title: title,
                            description: descCtrl.text.trim(),
                            category: selectedCategory,
                            role: selectedRole,
                            amount: amount,
                            counterpartyName: party,
                            daysDuration: days,
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppTheme.cosmicAccentPurple,
                              content: Text('Deal ${newDeal.dealCode} created successfully!'),
                            ),
                          );
                        },
                        child: const Text('Confirm & Create Deal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showConnectDealModal() {
    final codeCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cosmicCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Connect to Deal', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the Deal Code or invitation link received from your buyer/seller:',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: Colors.white, letterSpacing: 2, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: 'SD-84291',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: AppTheme.cosmicBackground,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white60))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple),
            onPressed: () async {
              final code = codeCtrl.text.trim();
              if (code.isEmpty) return;
              final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
              Navigator.pop(ctx);
              if (token.isNotEmpty && !token.startsWith('demo-')) {
                final deal = await _dealService.connectDealByCodeAsync(token, code);
                if (!mounted) return;
                if (deal != null) {
                  _openDealDetails(deal);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: Colors.redAccent, content: Text('No deal found for code $code')),
                  );
                }
                return;
              }
              final deal = _dealService.connectDealByCode(code);
              if (deal != null) {
                _openDealDetails(deal);
              }
            },
            child: const Text('Connect', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openDealDetails(SecureDeal deal) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _DealDetailsScreen(deal: deal, dealService: _dealService),
      ),
    );
  }

  void _showProposalModal(DealPostItem post) {
    final bidCtrl = TextEditingController(text: post.budget.toStringAsFixed(0));
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Submit Proposal for: ${post.title}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: bidCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Your Bid (৳)',
                  labelStyle: const TextStyle(color: Colors.white60),
                  filled: true,
                  fillColor: AppTheme.cosmicBackground,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Cover Letter / How you will deliver',
                  labelStyle: const TextStyle(color: Colors.white60),
                  filled: true,
                  fillColor: AppTheme.cosmicBackground,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Proposal of ৳${bidCtrl.text} submitted to ${post.authorName}!')),
                    );
                  },
                  child: const Text('Send Escrow Proposal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showHowItWorksModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cosmicCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.shield, color: AppTheme.cosmicAccentCyan, size: 22),
            SizedBox(width: 8),
            Text('How SecureDeal Works', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('1. 🤝 Deal Creation: Buyer and Seller agree on terms & amount.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            SizedBox(height: 8),
            Text('2. 🔒 Escrow Lock: Buyer deposits funds into secure escrow.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            SizedBox(height: 8),
            Text('3. 🚀 Work & Deliver: Seller submits deliverables & proof.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            SizedBox(height: 8),
            Text('4. ✅ Approval & Release: Buyer verifies work and releases payout directly to seller wallet.', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';
}

// ==================== DEAL DETAILS SCREEN ====================
class _DealDetailsScreen extends StatefulWidget {
  final SecureDeal deal;
  final DealManagerService dealService;

  const _DealDetailsScreen({required this.deal, required this.dealService});

  @override
  State<_DealDetailsScreen> createState() => _DealDetailsScreenState();
}

class _DealDetailsScreenState extends State<_DealDetailsScreen> {
  late SecureDeal _deal;

  @override
  void initState() {
    super.initState();
    _deal = widget.deal;
    widget.dealService.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.dealService.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    final updated = widget.dealService.deals.firstWhere((d) => d.id == _deal.id, orElse: () => _deal);
    if (mounted) setState(() => _deal = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_deal.dealCode, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white70),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Deal Code ${_deal.dealCode} copied to clipboard!')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Deal Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _deal.category,
                        style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '৳${_deal.amount.toStringAsFixed(0)}',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_deal.title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(_deal.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const Divider(color: Colors.white12, height: 24),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.35),
                        backgroundImage: _deal.counterpartyAvatar.trim().isNotEmpty ? NetworkImage(_deal.counterpartyAvatar) : null,
                        child: _deal.counterpartyAvatar.trim().isEmpty
                            ? Text(
                                _deal.counterpartyName.isNotEmpty ? _deal.counterpartyName[0].toUpperCase() : 'P',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_deal.counterpartyName, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                            Text(_deal.userRole == DealRole.buyer ? 'Seller Partner' : 'Buyer Client', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.cosmicAccentPurple),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, color: AppTheme.cosmicAccentPurple, size: 14),
                        label: const Text('Deal Chat', style: TextStyle(color: AppTheme.cosmicAccentPurple, fontSize: 11)),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Opening encrypted deal chat room...')),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 5-Stage Stepper
            const Text('Escrow Milestone Progress', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildEscrowStepper(),
            const SizedBox(height: 20),

            // Delivery Details Section if delivered
            if (_deal.deliveryProofUrl != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.cloud_done, color: Color(0xFF10B981), size: 18),
                        SizedBox(width: 8),
                        Text('Work Delivered by Seller', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Proof URL: ${_deal.deliveryProofUrl}', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
                    if (_deal.deliveryNotes != null) ...[
                      const SizedBox(height: 4),
                      Text('Notes: ${_deal.deliveryNotes}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Contextual Action Buttons
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildEscrowStepper() {
    final stages = [
      {'title': 'Deal Created', 'desc': 'Terms agreed by both sides', 'reached': true},
      {'title': 'Escrow Funded', 'desc': 'Buyer funds locked safely', 'reached': _deal.status != DealStatus.created},
      {'title': 'In Progress', 'desc': 'Work ongoing by seller', 'reached': _deal.status == DealStatus.inProgress || _deal.status == DealStatus.delivered || _deal.status == DealStatus.completed},
      {'title': 'Delivery Uploaded', 'desc': 'Work preview & files submitted', 'reached': _deal.status == DealStatus.delivered || _deal.status == DealStatus.completed},
      {'title': 'Payment Released', 'desc': 'Buyer approved, funds in seller wallet', 'reached': _deal.status == DealStatus.completed},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: List.generate(stages.length, (idx) {
          final s = stages[idx];
          final reached = s['reached'] as bool;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached ? const Color(0xFF10B981) : Colors.white12,
                    ),
                    child: Icon(reached ? Icons.check : Icons.circle, color: reached ? Colors.black : Colors.white24, size: 14),
                  ),
                  if (idx < stages.length - 1)
                    Container(width: 2, height: 28, color: reached ? const Color(0xFF10B981) : Colors.white12),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s['title'] as String, style: TextStyle(color: reached ? Colors.white : Colors.white38, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(s['desc'] as String, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_deal.status == DealStatus.created) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.lock, color: Colors.black),
          label: Text('Fund Escrow Now (৳${_deal.amount.toStringAsFixed(0)})', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          onPressed: _showFundModal,
        ),
      );
    }

    if (_deal.status == DealStatus.escrowFunded) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          icon: const Icon(Icons.play_arrow, color: Colors.white),
          label: const Text('Start Working on Deal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: () async {
            final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
            if (token.isNotEmpty && !token.startsWith('demo-')) {
              final ok = await widget.dealService.transitionDealAsync(token, _deal.id, 'start');
              if (!mounted) return;
              if (ok) {
                setState(() => _deal.status = DealStatus.inProgress);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deal is now in progress!')));
              }
              return;
            }
            widget.dealService.startWork(_deal.id);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Deal is now in progress!')));
          },
        ),
      );
    }

    if (_deal.status == DealStatus.inProgress) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 14)),
              icon: const Icon(Icons.upload_file, color: Colors.black),
              label: const Text('Submit Delivery', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              onPressed: _showDeliveryModal,
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _showDisputeModal,
            child: const Text('Dispute', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    if (_deal.status == DealStatus.delivered) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              icon: const Icon(Icons.check_circle, color: Colors.black),
              label: const Text('Approve Work & Release Payment', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              onPressed: () async {
                final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                if (token.isNotEmpty && !token.startsWith('demo-')) {
                  final ok = await widget.dealService.transitionDealAsync(token, _deal.id, 'release');
                  if (!mounted) return;
                  if (ok) {
                    setState(() => _deal.status = DealStatus.completed);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(backgroundColor: Color(0xFF10B981), content: Text('Payment successfully released to seller wallet!')),
                    );
                  }
                  return;
                }
                widget.dealService.approveAndRelease(_deal.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(backgroundColor: Color(0xFF10B981), content: Text('Payment successfully released to seller wallet!')),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: _showDisputeModal,
              child: const Text('Request Revision or Open Dispute', style: TextStyle(color: Colors.redAccent)),
            ),
          ),
        ],
      );
    }

    if (_deal.status == DealStatus.completed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Text('✅ Deal Completed & Escrow Released', style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 14)),
        ),
      );
    }

    return const SizedBox();
  }

  void _showFundModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Fund Escrow Deposit', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Amount to lock in escrow: ৳${_deal.amount.toStringAsFixed(0)}', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 13)),
            const SizedBox(height: 16),
            ...['bKash', 'Nagad', 'Rocket / Card', 'App Available Wallet Balance'].map((method) {
              return ListTile(
                leading: const Icon(Icons.payment, color: AppTheme.cosmicAccentPurple),
                title: Text(method, style: const TextStyle(color: Colors.white, fontSize: 14)),
                trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white30, size: 14),
                onTap: () async {
                  final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                  Navigator.pop(ctx);
                  if (token.isNotEmpty && !token.startsWith('demo-')) {
                    final ok = await widget.dealService.transitionDealAsync(
                      token,
                      _deal.id,
                      'fund',
                      body: {'paymentMethod': method},
                    );
                    if (!mounted) return;
                    if (ok) {
                      setState(() => _deal.status = DealStatus.escrowFunded);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(backgroundColor: AppTheme.cosmicAccentPurple, content: Text('Escrow funded via $method!')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: Colors.redAccent, content: Text('Could not fund escrow. Check wallet balance.')),
                      );
                    }
                    return;
                  }
                  widget.dealService.fundEscrow(_deal.id, method);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(backgroundColor: AppTheme.cosmicAccentPurple, content: Text('Escrow funded via $method!')),
                  );
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showDeliveryModal() {
    final urlCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Submit Delivery Proof', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Proof URL (GitHub, Drive, Figma, Live Link)',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: AppTheme.cosmicBackground,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Completion Notes',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: AppTheme.cosmicBackground,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF38BDF8)),
                onPressed: () async {
                  final url = urlCtrl.text.trim();
                  if (url.isEmpty) return;
                  final notes = noteCtrl.text.trim();
                  final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                  Navigator.pop(ctx);
                  if (token.isNotEmpty && !token.startsWith('demo-')) {
                    final ok = await widget.dealService.transitionDealAsync(
                      token,
                      _deal.id,
                      'deliver',
                      body: {'proofUrl': url, 'notes': notes},
                    );
                    if (!mounted) return;
                    if (ok) {
                      setState(() => _deal.status = DealStatus.delivered);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Delivery proof submitted to buyer!')));
                    }
                    return;
                  }
                  widget.dealService.submitDelivery(_deal.id, proofUrl: url, notes: notes);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Delivery proof submitted to buyer!')));
                },
                child: const Text('Confirm Delivery', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDisputeModal() {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cosmicCardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Open Escrow Dispute', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Funds will stay frozen until both parties or our 24/7 mediator reaches an agreement.', style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Reason for dispute',
                labelStyle: const TextStyle(color: Colors.white60),
                filled: true,
                fillColor: AppTheme.cosmicBackground,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white60))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final r = reasonCtrl.text.trim();
              if (r.isEmpty) return;
              final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
              Navigator.pop(ctx);
              if (token.isNotEmpty && !token.startsWith('demo-')) {
                final ok = await widget.dealService.transitionDealAsync(
                  token,
                  _deal.id,
                  'dispute',
                  body: {'reason': r},
                );
                if (!mounted) return;
                if (ok) {
                  setState(() => _deal.status = DealStatus.disputed);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dispute opened. Funds frozen in escrow.')));
                }
                return;
              }
              widget.dealService.openDispute(_deal.id, r);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dispute opened. Funds frozen in escrow.')));
            },
            child: const Text('Submit Dispute', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
