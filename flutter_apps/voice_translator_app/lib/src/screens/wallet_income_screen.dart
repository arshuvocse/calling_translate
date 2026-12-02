import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../api_client.dart';
import '../theme/app_theme.dart';
import 'boost/boost_wallet_screen.dart';
import 'deals/secure_deal_shell_screen.dart';
import 'exchange/admin_exchange_dashboard_screen.dart';
import 'exchange/creator_escrow_flow_screen.dart';
import 'exchange/exchange_identity_screen.dart';
import 'exchange/p2p_trading_market_screen.dart';

class WalletIncomeScreen extends StatefulWidget {
  const WalletIncomeScreen({super.key});

  @override
  State<WalletIncomeScreen> createState() => _WalletIncomeScreenState();
}

class _WalletIncomeScreenState extends State<WalletIncomeScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  double _totalBalance = 532.45;
  double _availableBalance = 432.45;
  double _pendingBalance = 100.00;

  final List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWalletData());
  }

  Future<void> _loadWalletData() async {
    setState(() => _isLoading = true);
    final token = context.read<AppState>().currentUser?.token;
    try {
      final wallet = await _api.fetchBoostWallet(token: token);
      if (wallet != null && mounted) {
        setState(() {
          _totalBalance = wallet.balanceUsd;
          _availableBalance = (wallet.balanceUsd * 0.85).clamp(0.0, wallet.balanceUsd);
          _pendingBalance = (_totalBalance - _availableBalance).clamp(0.0, _totalBalance);
          _transactions.clear();
          for (final tx in wallet.transactions) {
            final isCredit = tx.transactionType == 'TopUp' || tx.transactionType == 'Refund';
            _transactions.add({
              'title': tx.description.isNotEmpty ? tx.description : tx.transactionType,
              'amount': '${isCredit ? '+' : '-'}\$${tx.amountUsd.toStringAsFixed(2)}',
              'date': '${tx.createdAt.month}/${tx.createdAt.day}/${tx.createdAt.year}',
              'icon': isCredit ? Icons.arrow_downward : Icons.arrow_upward,
              'color': isCredit ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            });
          }
        });
      }
    } catch (_) {}
    if (mounted) {
      if (_transactions.isEmpty) {
        _transactions.addAll([
          {
            'title': 'Earnings from reels',
            'amount': r'+$45.20',
            'date': 'Today, 02:45 PM',
            'icon': Icons.bolt,
            'color': Colors.amber,
          },
          {
            'title': 'Live Stream gifts',
            'amount': r'+$80.00',
            'date': 'Yesterday, 09:12 PM',
            'icon': Icons.card_giftcard,
            'color': const Color(0xFFF72585),
          },
          {
            'title': 'Video Reward',
            'amount': r'+$12.50',
            'date': 'Sep 21, 2026',
            'icon': Icons.ondemand_video,
            'color': const Color(0xFF4CC9F0),
          },
        ]);
      }
      setState(() => _isLoading = false);
    }
  }

  void _showWithdrawModal() {
    final amountController = TextEditingController();
    final accountController = TextEditingController();
    String selectedMethod = 'bKash / Nagad';
    final messenger = ScaffoldMessenger.of(context);
    final token = context.read<AppState>().currentUser?.token;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Withdraw Earnings',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Available for withdrawal: \$$_availableBalance',
                    style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  const Text('Select Payout Method:', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['bKash / Nagad', 'Bank Transfer', 'Crypto USDT'].map((m) {
                      final isSel = selectedMethod == m;
                      return ChoiceChip(
                        label: Text(m, style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 12)),
                        selected: isSel,
                        selectedColor: AppTheme.cosmicAccentPurple,
                        backgroundColor: AppTheme.cosmicBackground,
                        onSelected: (_) => setModalState(() => selectedMethod = m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: accountController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Account / Wallet Number',
                      labelStyle: const TextStyle(color: Colors.white60),
                      hintText: 'e.g. 017XXXXXXXX or Wallet Address',
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: AppTheme.cosmicBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    decoration: InputDecoration(
                      labelText: 'Withdraw Amount (\$)',
                      labelStyle: const TextStyle(color: Colors.white60),
                      hintText: 'e.g. 100',
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: AppTheme.cosmicBackground,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      prefixText: '\$ ',
                      prefixStyle: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.cosmicAccentPurple,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      ),
                      onPressed: () async {
                        final val = double.tryParse(amountController.text.trim()) ?? 0;
                        final account = accountController.text.trim();
                        if (val <= 0 || val > _availableBalance || account.isEmpty) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Please enter account number and valid withdrawal amount')),
                          );
                          return;
                        }
                        Navigator.pop(ctx);
                        if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                          await _api.withdrawBoostWallet(
                            amountUsd: val,
                            withdrawalMethod: selectedMethod,
                            accountNumber: account,
                            token: token,
                          );
                        }
                        await _loadWalletData();
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: AppTheme.cosmicAccentPurple,
                              content: Text('Withdrawal request of \$$val submitted via $selectedMethod!'),
                            ),
                          );
                        }
                      },
                      child: const Text('Confirm Withdrawal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      amountController.dispose();
      accountController.dispose();
    });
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
        title: const Text('My Wallet', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'SkayHigh Boost Wallet & Ads',
            icon: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF60A5FA)),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const BoostWalletScreen()));
            },
          ),
          IconButton(
            tooltip: 'Exchange Identity',
            icon: const Icon(Icons.qr_code, color: Colors.white70),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ExchangeIdentityScreen()));
            },
          ),
          IconButton(
            tooltip: 'P2P Trading Market',
            icon: const Icon(Icons.swap_horizontal_circle_outlined, color: AppTheme.cosmicGlowCyan),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const P2pTradingMarketScreen()));
            },
          ),
          IconButton(
            tooltip: 'Admin Console',
            icon: const Icon(Icons.admin_panel_settings_outlined, color: Colors.white54),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminExchangeDashboardScreen()));
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isLoading) ...[
              const LinearProgressIndicator(
                color: AppTheme.cosmicAccentCyan,
                backgroundColor: Colors.white12,
              ),
              const SizedBox(height: 10),
            ],
            // Total Balance Purple Gradient Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4A148C), Color(0xFF7B1FA2), Color(0xFF6200EA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7B1FA2).withValues(alpha: 0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Balance', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Text(
                    '\$${_totalBalance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Available Balance', style: TextStyle(color: Colors.white60, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text('\$$_availableBalance', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                      Container(height: 24, width: 1, color: Colors.white24),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Pending Balance', style: TextStyle(color: Colors.white60, fontSize: 11)),
                          const SizedBox(height: 2),
                          Text('\$$_pendingBalance', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF4A148C),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                              elevation: 4,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const CreatorEscrowFlowScreen(initialStep: 3)),
                              );
                            },
                            child: const Text('Agent Withdraw', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                          ),
                          onPressed: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => const BoostWalletScreen()));
                            _loadWalletData();
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Top Up', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                          ),
                          onPressed: _showWithdrawModal,
                          child: const Text('Payout', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // P2P Smart Agent & Escrow Center Hero Card
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CreatorEscrowFlowScreen(initialStep: 1)),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E1035), Color(0xFF2C1B4D)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.currency_exchange, color: AppTheme.cosmicGlowCyan, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'P2P Agent Escrow Exchange',
                                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.shield, color: AppTheme.onlineGreen, size: 14),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text(
                            '7-Step secure local cash-out (bKash, Nagad, Bank)',
                            style: TextStyle(color: Color(0xFFA5B4FC), fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Secure Deals Escrow Shortcut Card
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SecureDealShellScreen(initialTab: 2)),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E143E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: Color(0xFF6366F1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.handshake, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Secure Deals Escrow Balance',
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'View active escrow contracts & release payouts',
                            style: TextStyle(color: Color(0xFFA5B4FC), fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 14),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Recent Transactions Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Transactions',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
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
                            Text('All Transactions (${_transactions.length})', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 260,
                              child: ListView.builder(
                                itemCount: _transactions.length,
                                itemBuilder: (_, i) {
                                  final tx = _transactions[i];
                                  return ListTile(
                                    title: Text(tx['title']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 13)),
                                    subtitle: Text(tx['date']?.toString() ?? '', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                    trailing: Text(tx['amount']?.toString() ?? '', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontWeight: FontWeight.bold)),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text('View All', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Transactions List
            ...List.generate(_transactions.length, (idx) {
              final t = _transactions[idx];
              final isPositive = (t['amount'] as String).startsWith('+');
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cosmicCardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cosmicCardBorder),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: (t['color'] as Color).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(t['icon'] as IconData, color: t['color'] as Color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(t['date'] as String, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                        ],
                      ),
                    ),
                    Text(
                      t['amount'] as String,
                      style: TextStyle(
                        color: isPositive ? const Color(0xFF10B981) : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
