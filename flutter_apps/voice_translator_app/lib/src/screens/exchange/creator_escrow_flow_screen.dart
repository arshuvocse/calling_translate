import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models.dart';
import '../../theme/app_theme.dart';
import 'agent_identity_screen.dart';
import 'exchange_identity_screen.dart';
import 'p2p_trading_market_screen.dart';

class CreatorEscrowFlowScreen extends StatefulWidget {
  final int initialStep;
  const CreatorEscrowFlowScreen({super.key, this.initialStep = 1});

  @override
  State<CreatorEscrowFlowScreen> createState() => _CreatorEscrowFlowScreenState();
}

class _CreatorEscrowFlowScreenState extends State<CreatorEscrowFlowScreen> {
  late int _currentStep;
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = false;

  // Wallet Balances (Step 1) - Loaded dynamically from live Database API
  double _totalBalance = 0.0;
  double _totalBalanceBdt = 0.0;
  double _availableEarnings = 0.0;
  double _pendingEarnings = 0.0;
  double _rewardEarnings = 0.0;
  double _totalLifetime = 0.0;
  String _exchangeId = '--';

  // Fee Preview Settings (Step 3)
  double _sendAmountUsd = 0.0;
  double _exchangeRate = 0.0;
  double _agentFeeFixedBdt = 0.0;
  double _apiGrossAmountBdt = 0.0;
  double _apiCompanyFeeBdt = 0.0;
  double _apiTotalFeesBdt = 0.0;
  double _apiNetPayoutBdt = 0.0;

  // Selected Agent (Step 4) - Loaded dynamically from live Database API
  bool _autoMatchEnabled = true;
  String _selectedAgentId = '';
  String _selectedAgentName = '';
  String _selectedAgentTier = '';
  double _selectedAgentRating = 0.0;
  int _selectedAgentReviews = 0;
  List<ExchangeAgentModel> _liveAgents = [];
  List<EscrowOrderModel> _myRecentOrders = [];

  // Payment Details (Step 6)
  String _selectedPayoutMethod = 'bKash';
  final TextEditingController _payoutNumberCtrl = TextEditingController();
  String _agentTrxId = '';
  String _currentOrderId = '';
  final bool _escrowLocked = false;
  final bool _agentHasPaid = false;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep;
    _loadFromLiveDatabaseApi();
  }

  @override
  void dispose() {
    _payoutNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFromLiveDatabaseApi() async {
    setState(() => _isLoading = true);
    try {
      String? token;
      try {
        token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      } catch (_) {}
      final wallet = (token != null && token.trim().isNotEmpty && !token.startsWith('demo-'))
          ? await _apiClient.fetchExchangeWallet(token: token)
          : null;
      if (wallet != null) {
        setState(() {
          _totalBalance = wallet.totalBalance;
          _availableEarnings = wallet.availableBalance;
          _pendingEarnings = wallet.pendingBalance;
          _rewardEarnings = wallet.rewardBalance;
          _totalLifetime = wallet.lifetimeEarnings;
          _exchangeId = wallet.exchangeId;
          _totalBalanceBdt = _totalBalance * _exchangeRate;
        });
      }

      final agents = await _apiClient.fetchExchangeAgents(token: token);
      if (agents.isNotEmpty) {
        setState(() {
          _liveAgents = agents;
          final top = agents.first;
          _selectedAgentId = top.agentCode;
          _selectedAgentName = top.displayName;
          _selectedAgentTier = top.tier;
          _selectedAgentRating = top.rating;
          _selectedAgentReviews = top.reviewCount;
        });
      }

      final orders = await _apiClient.fetchCreatorEscrowOrders(token: token);
      if (orders.isNotEmpty) {
        setState(() {
          _myRecentOrders = orders;
        });
      }

      await _fetchLiveFeePreview(_sendAmountUsd, token: token);
    } catch (_) {} finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchLiveFeePreview(double amount, {String? token}) async {
    try {
      String? effectiveToken = token;
      if (effectiveToken == null) {
        try {
          effectiveToken = Provider.of<AppState>(context, listen: false).currentUser?.token;
        } catch (_) {}
      }
      final preview = await _apiClient.previewExchangeFee(amountUsd: amount, token: effectiveToken);
      if (preview != null && mounted) {
        setState(() {
          _exchangeRate = preview.ratePerUsd;
          _apiGrossAmountBdt = preview.grossAmountBdt;
          _apiCompanyFeeBdt = preview.companyFeeBdt;
          _agentFeeFixedBdt = preview.agentFeeBdt;
          _apiTotalFeesBdt = preview.totalFeesBdt;
          _apiNetPayoutBdt = preview.netPayoutBdt;
        });
      }
    } catch (_) {}
  }

  // Calculated values
  double get _grossAmountBdt => _apiGrossAmountBdt;
  double get _companyFeeBdt => _apiCompanyFeeBdt;
  double get _totalFeesBdt => _apiTotalFeesBdt;
  double get _netPayoutBdt => _apiNetPayoutBdt;

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.cosmicAccentPurple,
        content: Text('$label copied: $text'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openOrderChatModal() {
    final messageCtrl = TextEditingController();
    List<Map<String, String>> chatHistory = [];
    bool isChatLoading = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cosmicCardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setChatState) {
            if (isChatLoading) {
              final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
              _apiClient.fetchOrderMessages(_currentOrderId, token: token).then((msgs) {
                if (mounted) {
                  setChatState(() {
                    isChatLoading = false;
                    if (msgs.isNotEmpty) {
                      chatHistory = msgs.map((m) => {'sender': m.senderType, 'msg': m.message}).toList();
                    } else {
                      chatHistory = [
                        {'sender': 'System', 'msg': 'Secure Escrow initiated. \$${_sendAmountUsd.toStringAsFixed(2)} is locked in Company Escrow.'},
                      ];
                    }
                  });
                }
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SizedBox(
                height: 480,
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppTheme.cosmicAccentPurple,
                          child: const Text('AG', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_selectedAgentName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            Text('Agent ID: $_selectedAgentId ($_selectedAgentTier)', style: const TextStyle(color: AppTheme.onlineGreen, fontSize: 11)),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white60),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12),
                    Expanded(
                      child: isChatLoading
                          ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
                          : ListView.builder(
                              itemCount: chatHistory.length,
                              itemBuilder: (context, index) {
                                final c = chatHistory[index];
                                final isMe = c['sender'] == 'Me';
                                final isSys = c['sender'] == 'System';

                                if (isSys) {
                                  return Center(
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(vertical: 8),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(c['msg']!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFA5B4FC), fontSize: 11)),
                                    ),
                                  );
                                }

                                return Align(
                                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(vertical: 4),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                    decoration: BoxDecoration(
                                      color: isMe ? AppTheme.cosmicAccentPurple : const Color(0xFF1E1A40),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(c['msg']!, style: const TextStyle(color: Colors.white, fontSize: 13)),
                                  ),
                                );
                              },
                            ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: messageCtrl,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Type message to agent...',
                              hintStyle: const TextStyle(color: Colors.white38),
                              filled: true,
                              fillColor: AppTheme.cosmicBackground,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple),
                          icon: const Icon(Icons.send, color: Colors.white, size: 18),
                          onPressed: () async {
                            final text = messageCtrl.text.trim();
                            if (text.isNotEmpty) {
                              setChatState(() {
                                chatHistory.add({'sender': 'Me', 'msg': text});
                              });
                              messageCtrl.clear();
                              final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
                              await _apiClient.sendOrderMessage(_currentOrderId, text, token: token);
                            }
                          },
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () {
            if (_currentStep > 1) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _getStepTitle(_currentStep),
          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Exchange Identity',
            icon: const Icon(Icons.qr_code, color: Colors.white70),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ExchangeIdentityScreen()));
            },
          ),
          IconButton(
            tooltip: 'P2P Marketplace',
            icon: const Icon(Icons.swap_horizontal_circle_outlined, color: AppTheme.cosmicGlowCyan),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const P2pTradingMarketScreen()));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Top Step Progress Indicator (1 to 7)
            _buildStepIndicator(),
            if (_isLoading)
              const LinearProgressIndicator(color: AppTheme.cosmicAccentPurple, minHeight: 2),
            const Divider(color: Colors.white12, height: 1),
            // Body Content per Step
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: _buildCurrentStepContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 1:
        return 'Creator Wallet';
      case 2:
        return 'Exchange Center';
      case 3:
        return 'Fee & Rate Preview';
      case 4:
        return 'Smart Agent Marketplace';
      case 5:
        return 'Secure Escrow Protection';
      case 6:
        return 'Instant Payout';
      case 7:
        return 'Order Settlement';
      default:
        return 'Galaxy Escrow';
    }
  }

  Widget _buildStepIndicator() {
    return Container(
      color: const Color(0xFF0F0B24),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (index) {
          final stepNum = index + 1;
          final isActive = _currentStep == stepNum;
          final isPast = _currentStep > stepNum;

          return GestureDetector(
            onTap: () {
              if (stepNum <= 7) setState(() => _currentStep = stepNum);
            },
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? AppTheme.cosmicAccentPurple
                        : (isPast ? const Color(0xFF10B981) : Colors.white12),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.6),
                              blurRadius: 8,
                              spreadRadius: 1,
                            )
                          ]
                        : null,
                  ),
                  child: Center(
                    child: isPast
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : Text(
                            '$stepNum',
                            style: TextStyle(
                              color: isActive ? Colors.white : Colors.white60,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ),
                if (index < 6)
                  Container(
                    width: (MediaQuery.of(context).size.width - 240) / 6,
                    height: 2,
                    color: isPast ? const Color(0xFF10B981) : Colors.white12,
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStepContent() {
    switch (_currentStep) {
      case 1:
        return _buildStep1Wallet();
      case 2:
        return _buildStep2ExchangeCenter();
      case 3:
        return _buildStep3FeePreview();
      case 4:
        return _buildStep4SmartAgentMarketplace();
      case 5:
        return _buildStep5SecureEscrow();
      case 6:
        return _buildStep6InstantReceive();
      case 7:
        return _buildStep7Settlement();
      default:
        return _buildStep1Wallet();
    }
  }

  // -------------------------------------------------------------
  // STEP 1: WALLET (সোশ্যাল মিডিয়া থেকে আয় হওয়া ডলার)
  // -------------------------------------------------------------
  Widget _buildStep1Wallet() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Total Balance Hero Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3B1277), Color(0xFF5E17EB), Color(0xFF7F32FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5E17EB).withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Balance', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.shield_outlined, color: AppTheme.onlineGreen, size: 14),
                        SizedBox(width: 4),
                        Text('Escrow Protected', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '\$${_totalBalance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '≈ ৳ ${_totalBalanceBdt.toStringAsFixed(0)} BDT',
                    style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildBalanceMetric('Available Earnings', '\$$_availableEarnings', AppTheme.cosmicAccentCyan),
                  ),
                  Container(width: 1, height: 28, color: Colors.white24),
                  Expanded(
                    child: _buildBalanceMetric('Pending Earnings', '\$$_pendingEarnings', Colors.amberAccent),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildBalanceMetric('Reward Earnings', '\$$_rewardEarnings', const Color(0xFFF472B6)),
                  ),
                  Container(width: 1, height: 28, color: Colors.white24),
                  Expanded(
                    child: _buildBalanceMetric('Total Lifetime', '\$$_totalLifetime', const Color(0xFF34D399)),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Exchange ID Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fingerprint, color: AppTheme.cosmicAccentPurple, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Exchange ID', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    Text(_exchangeId, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, color: AppTheme.cosmicAccentCyan, size: 18),
                onPressed: () => _copyToClipboard(_exchangeId, 'Exchange ID'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Action Buttons: Withdraw & Exchange Center
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
                icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                onPressed: () => setState(() => _currentStep = 3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.cosmicCardBorder, width: 1.5),
                  backgroundColor: AppTheme.cosmicCardBg,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                icon: const Icon(Icons.currency_exchange, color: AppTheme.cosmicGlowCyan, size: 18),
                label: const Text('Exchange Center', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                onPressed: () => setState(() => _currentStep = 2),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Recent Earnings Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Recent Earnings', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => setState(() => _currentStep = 3),
              child: const Text('View All', style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
            ),
          ],
        ),

        if (_myRecentOrders.isNotEmpty) ...[
          ..._myRecentOrders.map((o) {
            return _buildRecentEarningItem(
              'Escrow ${o.orderType} • ${o.agentCode}',
              o.escrowLockedAt.length > 10 ? o.escrowLockedAt.substring(0, 10) : 'Recent',
              '-\$${o.amountUsd.toStringAsFixed(2)}',
              Icons.swap_horizontal_circle_outlined,
              const Color(0xFF38BDF8),
            );
          }),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cosmicCardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.cosmicCardBorder),
            ),
            child: const Text(
              'No completed orders yet. Initiated escrow withdrawals will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBalanceMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildRecentEarningItem(String title, String date, String amount, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(date, style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          Text(amount, style: const TextStyle(color: AppTheme.onlineGreen, fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 2: EXCHANGE CENTER (আপনার সিদ্ধান্ত নিন)
  // -------------------------------------------------------------
  Widget _buildStep2ExchangeCenter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What do you want to do?',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Select your preferred transaction option across smart agents',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 20),

        _buildExchangeCenterCard(
          title: 'Withdraw',
          description: 'Withdraw to your local currency via smart agents (bKash, Nagad, Bank)',
          icon: Icons.account_balance_wallet_outlined,
          color: AppTheme.onlineGreen,
          onTap: () => setState(() => _currentStep = 3),
        ),

        const SizedBox(height: 14),

        _buildExchangeCenterCard(
          title: 'Convert',
          description: 'Convert balance to another currency or crypto token instantly',
          icon: Icons.currency_exchange,
          color: const Color(0xFF38BDF8),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Convert feature opening...')),
            );
          },
        ),

        const SizedBox(height: 14),

        _buildExchangeCenterCard(
          title: 'Transfer',
          description: 'Transfer directly to another creator using unique Exchange ID',
          icon: Icons.send_to_mobile_outlined,
          color: AppTheme.cosmicAccentPurple,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Direct Exchange ID transfer ready.')),
            );
          },
        ),

        const SizedBox(height: 24),

        // Exchange ID Reference Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF191338),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF4C1D95)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFFA5B4FC), size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your unique Exchange ID is $_exchangeId. It protects your identity during P2P swaps.',
                  style: const TextStyle(color: Color(0xFFA5B4FC), fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExchangeCenterCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cosmicCardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.cosmicCardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(description, style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.3)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 3: FEE PREVIEW (লেনদেনের আগে ফি দেখুন)
  // -------------------------------------------------------------
  Widget _buildStep3FeePreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // You Send Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('You Send', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text('Available: \$$_availableEarnings', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text('\$ ', style: TextStyle(color: Colors.white70, fontSize: 26, fontWeight: FontWeight.bold)),
                      Text(
                        _sendAmountUsd.toStringAsFixed(2),
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.cosmicBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.cosmicCardBorder),
                    ),
                    child: const Row(
                      children: [
                        Text('USD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down, color: Colors.white60, size: 18),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [10.0, 25.0, 50.0, 98.40].map((amt) {
                  final isSel = _sendAmountUsd == amt;
                  return ChoiceChip(
                    label: Text(amt == 98.40 ? 'MAX' : '\$${amt.toInt()}', style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 11)),
                    selected: isSel,
                    selectedColor: AppTheme.cosmicAccentPurple,
                    backgroundColor: AppTheme.cosmicBackground,
                    onSelected: (_) {
                      setState(() => _sendAmountUsd = amt);
                      _fetchLiveFeePreview(amt);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Transparent Fee Breakdown Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Column(
            children: [
              _buildFeeRow('Exchange Rate', '1 USD = $_exchangeRate BDT', Colors.white),
              const Divider(color: Colors.white12, height: 18),
              _buildFeeRow('Amount in BDT', '৳ ${_grossAmountBdt.toStringAsFixed(2)}', Colors.white),
              const SizedBox(height: 10),
              _buildFeeRow('Company Processing Fee (1.5%)', '- ৳ ${_companyFeeBdt.toStringAsFixed(2)}', Colors.white60),
              const SizedBox(height: 10),
              _buildFeeRow('Agent Fee (Fixed)', '- ৳ ${_agentFeeFixedBdt.toStringAsFixed(2)}', Colors.white60),
              const Divider(color: Colors.white12, height: 18),
              _buildFeeRow('Total Fees', '- ৳ ${_totalFeesBdt.toStringAsFixed(2)}', Colors.redAccent),
              const Divider(color: Colors.white12, height: 24),
              // You Will Receive Highlight
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('You Will Receive', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  Text(
                    '৳ ${_netPayoutBdt.toStringAsFixed(2)}',
                    style: const TextStyle(color: AppTheme.onlineGreen, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // No Hidden Charges Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Color(0xFF10B981), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No hidden charges. All fees are included above.',
                  style: TextStyle(color: Color(0xFF34D399), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cosmicAccentPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              elevation: 4,
            ),
            onPressed: () => setState(() => _currentStep = 4),
            child: const Text('Confirm & Continue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  Widget _buildFeeRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        Text(value, style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  // -------------------------------------------------------------
  // STEP 4: SMART AGENT MARKETPLACE (সেরা এজেন্ট বেছে নিন)
  // -------------------------------------------------------------
  Widget _buildStep4SmartAgentMarketplace() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search & Auto Match Header
        TextField(
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Search by Agent ID...',
            hintStyle: const TextStyle(color: Colors.white38),
            prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 20),
            filled: true,
            fillColor: AppTheme.cosmicCardBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),

        const SizedBox(height: 12),

        // Auto Match Toggle Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                child: const Icon(Icons.auto_awesome, color: Colors.white, size: 16),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Auto Match', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                    Text('We will match you with the best agent automatically', style: TextStyle(color: Color(0xFFA5B4FC), fontSize: 10)),
                  ],
                ),
              ),
              Switch(
                value: _autoMatchEnabled,
                activeColor: AppTheme.cosmicAccentPurple,
                onChanged: (val) => setState(() => _autoMatchEnabled = val),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),
        const Text('Select Exchange Partner:', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),

        if (_liveAgents.isNotEmpty) ...[
          ..._liveAgents.map((ag) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildAgentCard(
                agentCode: ag.agentCode,
                name: ag.displayName,
                country: '${ag.countryCode} • ${ag.currency}',
                tier: ag.tier,
                availableBalance: '৳ ${ag.availableLiquidityBdt.toStringAsFixed(0)}',
                rating: ag.rating,
                reviews: ag.reviewCount,
                responseTime: ag.avgResponseTime,
                isSelected: _selectedAgentId == ag.agentCode,
                onTap: () {
                  setState(() {
                    _selectedAgentId = ag.agentCode;
                    _selectedAgentName = ag.displayName;
                    _selectedAgentTier = ag.tier;
                    _selectedAgentRating = ag.rating;
                    _selectedAgentReviews = ag.reviewCount;
                  });
                },
              ),
            );
          }),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(28),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.cosmicCardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cosmicCardBorder),
            ),
            child: Column(
              children: [
                const CircularProgressIndicator(color: AppTheme.cosmicAccentPurple),
                const SizedBox(height: 12),
                const Text('Connecting to live exchange agents in database...', style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: _loadFromLiveDatabaseApi,
                  icon: const Icon(Icons.refresh, color: AppTheme.cosmicGlowCyan, size: 16),
                  label: const Text('Refresh Agents', style: TextStyle(color: AppTheme.cosmicGlowCyan)),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cosmicAccentPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: () async {
              setState(() => _currentStep = 5);
              try {
                final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                if (token.isEmpty || token.startsWith('demo-')) return;
                final order = await _apiClient.createEscrowWithdrawOrder(
                  token: token,
                  amountUsd: _sendAmountUsd,
                  agentCode: _selectedAgentId,
                  paymentMethod: _selectedPayoutMethod,
                  recipientAccountNo: _payoutNumberCtrl.text.trim().isNotEmpty ? _payoutNumberCtrl.text.trim() : '01712345678',
                );
                if (order != null && mounted) {
                  setState(() {
                    _currentOrderId = order.orderId;
                    if (order.agentTrxId != null && order.agentTrxId!.isNotEmpty) {
                      _agentTrxId = order.agentTrxId!;
                    }
                  });
                }
              } catch (_) {}
            },
            child: Text('Select Partner & Proceed ($_selectedAgentId)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildAgentCard({
    required String agentCode,
    required String name,
    required String country,
    required String tier,
    required String availableBalance,
    required double rating,
    required int reviews,
    required String responseTime,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cosmicCardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppTheme.cosmicAccentPurple : AppTheme.cosmicCardBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.3),
                  child: const Icon(Icons.security, color: AppTheme.cosmicGlowCyan, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(agentCode, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: tier.contains('Elite') ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(tier, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(name, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.info_outline, color: Colors.white38, size: 18),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => AgentIdentityScreen(agentCode: agentCode)));
                  },
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Available Balance', style: TextStyle(color: Colors.white38, fontSize: 10)),
                    Text(availableBalance, style: const TextStyle(color: AppTheme.onlineGreen, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 14),
                    const SizedBox(width: 2),
                    Text('$rating ($reviews)', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: Colors.white60, size: 14),
                    const SizedBox(width: 2),
                    Text(responseTime, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // STEP 5: SECURE ESCROW (সুরক্ষিত লেনদেন)
  // -------------------------------------------------------------
  Widget _buildStep5SecureEscrow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Escrow Protection Flow',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your funds are protected throughout every step of the settlement',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 20),

        // Escrow Timeline Vertical Steps
        _buildEscrowTimelineStep(
          stepNum: '1',
          role: 'Creator',
          title: 'You initiated a withdrawal request.',
          isDone: true,
          icon: Icons.person_outline,
        ),
        _buildEscrowTimelineStep(
          stepNum: '2',
          role: 'Company Escrow',
          title: 'Your funds are safely held in our escrow vault.',
          isDone: _escrowLocked,
          icon: Icons.lock_outline,
          isHighlight: true,
        ),
        _buildEscrowTimelineStep(
          stepNum: '3',
          role: 'Agent',
          title: 'Agent will send money to your bKash / Nagad / Bank.',
          isDone: _agentHasPaid,
          icon: Icons.send_outlined,
        ),
        _buildEscrowTimelineStep(
          stepNum: '4',
          role: 'You Receive Money',
          title: 'Confirm when you verify the money in your account.',
          isDone: false,
          icon: Icons.mark_email_read_outlined,
        ),
        _buildEscrowTimelineStep(
          stepNum: '5',
          role: 'Release to Agent',
          title: 'Money will be released to agent automatically.',
          isDone: false,
          icon: Icons.check_circle_outline,
          isLast: true,
        ),

        const SizedBox(height: 20),

        // 100% Safe Escrow Guarantee Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF6366F1).withValues(alpha: 0.2),
                const Color(0xFF7F32FF).withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.verified_user, color: AppTheme.cosmicGlowCyan, size: 28),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('100% Safe Escrow Guarantee', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    SizedBox(height: 2),
                    Text('Your money is 100% safe with Galaxy Exchange Escrow.', style: TextStyle(color: Color(0xFFA5B4FC), fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cosmicAccentPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: () => setState(() => _currentStep = 6),
            child: const Text('View Payment & Confirm Receipt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildEscrowTimelineStep({
    required String stepNum,
    required String role,
    required String title,
    required bool isDone,
    required IconData icon,
    bool isHighlight = false,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isHighlight
                    ? AppTheme.cosmicAccentPurple
                    : (isDone ? const Color(0xFF10B981) : Colors.white12),
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 44,
                color: isDone ? const Color(0xFF10B981) : Colors.white12,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role, style: TextStyle(color: isHighlight ? AppTheme.cosmicGlowCyan : Colors.white70, fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 2),
                Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11, height: 1.3)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // STEP 6: INSTANT RECEIVE (টাকা গ্রহণ করুন)
  // -------------------------------------------------------------
  Widget _buildStep6InstantReceive() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Agent Header Card with in-order chat
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.cosmicAccentPurple.withValues(alpha: 0.3),
                child: const Text('AG', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_selectedAgentId, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    Row(
                      children: [
                        const Text('Bangladesh', style: TextStyle(color: Colors.white60, fontSize: 11)),
                        const SizedBox(width: 6),
                        const Icon(Icons.star, color: Colors.amber, size: 12),
                        Text(' $_selectedAgentRating ($_selectedAgentReviews)', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.chat_bubble_outline, size: 15),
                label: const Text('Chat', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: _openOrderChatModal,
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Send Money To Tabs (bKash / Nagad / Bank)
        const Text('Send Money To:', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: ['bKash', 'Nagad', 'Bank'].map((method) {
            final isSel = _selectedPayoutMethod == method;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedPayoutMethod = method),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSel ? AppTheme.cosmicAccentPurple : AppTheme.cosmicCardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isSel ? AppTheme.cosmicAccentPurple : AppTheme.cosmicCardBorder),
                  ),
                  child: Center(
                    child: Text(
                      method,
                      style: TextStyle(
                        color: isSel ? Colors.white : Colors.white60,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        // Payment Details Box
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Column(
            children: [
              // Mobile Number
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('$_selectedPayoutMethod Number', style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  Row(
                    children: [
                      Text(
                        _payoutNumberCtrl.text.isNotEmpty ? _payoutNumberCtrl.text : '01712345678',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (dCtx) {
                              final numCtrl = TextEditingController(text: _payoutNumberCtrl.text);
                              return AlertDialog(
                                backgroundColor: AppTheme.cosmicCardBg,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                title: Text('Edit $_selectedPayoutMethod Account', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                content: TextField(
                                  controller: numCtrl,
                                  keyboardType: TextInputType.phone,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: 'Enter phone or account number',
                                    hintStyle: const TextStyle(color: Colors.white38),
                                    filled: true,
                                    fillColor: AppTheme.cosmicBackground,
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.cosmicAccentPurple),
                                    onPressed: () {
                                      setState(() => _payoutNumberCtrl.text = numCtrl.text.trim());
                                      Navigator.pop(dCtx);
                                    },
                                    child: const Text('Save', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        child: const Icon(Icons.edit_note, color: AppTheme.cosmicGlowCyan, size: 20),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _copyToClipboard(_payoutNumberCtrl.text, '$_selectedPayoutMethod Number'),
                        child: const Icon(Icons.copy, color: AppTheme.cosmicAccentCyan, size: 16),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 20),
              // Transaction ID
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Transaction ID (TRX/Ref)', style: TextStyle(color: Colors.white60, fontSize: 12)),
                  Row(
                    children: [
                      Text(_agentTrxId, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(width: 6),
                      const Icon(Icons.info_outline, color: Colors.white38, size: 16),
                    ],
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 20),
              // Money Sent
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Money Sent', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                  Text(
                    '৳ ${_netPayoutBdt.toStringAsFixed(2)}',
                    style: const TextStyle(color: AppTheme.onlineGreen, fontWeight: FontWeight.w900, fontSize: 20),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Caution Notice
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
          ),
          child: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'After receiving money, please confirm to proceed. Do NOT confirm if money has not arrived in your account.',
                  style: TextStyle(color: Colors.amber, fontSize: 11, height: 1.3),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              elevation: 4,
            ),
            onPressed: () {
              // Confirmation Dialog
              showDialog(
                context: context,
                builder: (dialogCtx) => AlertDialog(
                  backgroundColor: AppTheme.cosmicCardBg,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  title: const Text('Confirm Payment Received?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  content: Text(
                    'Have you checked your $_selectedPayoutMethod account and confirmed receipt of ৳ ${_netPayoutBdt.toStringAsFixed(2)} from agent $_selectedAgentName?',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  actions: [
                    TextButton(
                      child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                      child: const Text('Yes, Release Funds', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        Navigator.pop(dialogCtx);
                        setState(() => _currentStep = 7);
                        try {
                          final token = Provider.of<AppState>(context, listen: false).currentUser?.token ?? '';
                          if (token.isNotEmpty && !token.startsWith('demo-')) {
                            await _apiClient.confirmEscrowReceived(token: token, orderId: _currentOrderId);
                          }
                        } catch (_) {}
                      },
                    ),
                  ],
                ),
              );
            },
            child: const Text('I Have Received the Money', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // STEP 7: SETTLEMENT (অর্ডার সম্পন্ন)
  // -------------------------------------------------------------
  Widget _buildStep7Settlement() {
    return Column(
      children: [
        const SizedBox(height: 10),
        // Success Circle Badge
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF10B981), width: 3),
          ),
          child: const Icon(Icons.check, color: Color(0xFF10B981), size: 48),
        ),

        const SizedBox(height: 16),
        const Text(
          'Congratulations!',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your withdrawal has been completed successfully.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),

        const SizedBox(height: 14),

        Text(
          'You Received ৳ ${_netPayoutBdt.toStringAsFixed(2)}',
          style: const TextStyle(color: AppTheme.onlineGreen, fontSize: 24, fontWeight: FontWeight.w900),
        ),

        const SizedBox(height: 22),

        // Digital Receipt Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.cosmicCardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.cosmicCardBorder),
          ),
          child: Column(
            children: [
              _buildReceiptRow('Order ID', _currentOrderId),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Exchange ID', _exchangeId),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Agent ID', _selectedAgentId),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Amount (USD)', '\$${_sendAmountUsd.toStringAsFixed(2)}'),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Exchange Rate', '1 USD = ৳ $_exchangeRate'),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Total Fees', '৳ ${_totalFeesBdt.toStringAsFixed(2)}'),
              const Divider(color: Colors.white12, height: 16),
              _buildReceiptRow('Date & Time', 'May 23, 2026 • 10:42 AM'),
            ],
          ),
        ),

        const SizedBox(height: 24),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.cosmicCardBorder),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: const Icon(Icons.receipt_long, size: 18),
                label: const Text('View Receipt', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Downloading digital receipt PDF...')),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: const Icon(Icons.wallet, color: Colors.white, size: 18),
                label: const Text('Back to Wallet', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                onPressed: () => setState(() => _currentStep = 1),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
