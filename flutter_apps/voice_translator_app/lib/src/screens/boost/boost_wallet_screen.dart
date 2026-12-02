import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/boost_models.dart';
import 'boost_analytics_screen.dart';

class BoostWalletScreen extends StatefulWidget {
  const BoostWalletScreen({super.key});

  @override
  State<BoostWalletScreen> createState() => _BoostWalletScreenState();
}

class _BoostWalletScreenState extends State<BoostWalletScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  bool _hideBalance = false;
  BoostWalletModel? _wallet;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final data = await _api.fetchBoostWallet(token: appState.currentUser?.token);

    if (mounted) {
      setState(() {
        _wallet = data ?? BoostWalletModel(
          userId: appState.currentUser?.userId ?? 'demo-user',
          balanceUsd: 12.50,
          balanceBdt: 1500.00,
          totalDepositedUsd: 25.00,
          totalSpentUsd: 12.50,
          currency: 'USD',
          transactions: [
            BoostTransactionModel(
              id: 'txn-1',
              userId: 'demo-user',
              transactionType: 'TopUp',
              amountUsd: 10.00,
              paymentMethod: 'PayPal',
              referenceId: 'TXN-PAYPAL-1024',
              status: 'Completed',
              description: 'Added via PayPal',
              createdAt: DateTime.now().subtract(const Duration(hours: 2)),
            ),
            BoostTransactionModel(
              id: 'txn-2',
              userId: 'demo-user',
              transactionType: 'AdSpend',
              amountUsd: 5.00,
              paymentMethod: 'Wallet',
              referenceId: 'BOOST-AD-7701',
              status: 'Completed',
              description: 'Ad Spend - Dhaka Campaign',
              createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
            ),
            BoostTransactionModel(
              id: 'txn-3',
              userId: 'demo-user',
              transactionType: 'AdSpend',
              amountUsd: 5.00,
              paymentMethod: 'Wallet',
              referenceId: 'BOOST-AD-7702',
              status: 'Completed',
              description: 'Ad Spend - Video Boost',
              createdAt: DateTime.now().subtract(const Duration(days: 4)),
            ),
          ],
        );
        _isLoading = false;
      });
    }
  }

  void _showAddMoneyModal() {
    final amountController = TextEditingController(text: '10.00');
    String selectedMethod = 'PayPal';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                        'Add Money to Wallet',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Amount (USD)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        prefixText: r'$ ',
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Payment Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: selectedMethod,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: ['PayPal', 'Credit / Debit Card', 'Apple Pay', 'Google Pay', 'Wise', 'bKash / Nagad', 'Crypto (USDT)'].map((m) {
                      return DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13.5)));
                    }).toList(),
                    onChanged: (val) => setModalState(() => selectedMethod = val ?? 'PayPal'),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        final amt = double.tryParse(amountController.text) ?? 10.0;
                        final appState = Provider.of<AppState>(context, listen: false);
                        final nav = Navigator.of(ctx);
                        final messenger = ScaffoldMessenger.of(context);
                        await _api.topUpBoostWallet(
                          amountUsd: amt,
                          paymentMethod: selectedMethod,
                          token: appState.currentUser?.token,
                        );
                        if (mounted) {
                          nav.pop();
                          _loadWallet();
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFF16A34A),
                              content: Text('Successfully deposited \$$amt via $selectedMethod!'),
                            ),
                          );
                        }
                      },
                      child: const Text('Confirm & Deposit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() => amountController.dispose());
  }

  void _showWithdrawModal() {
    final amountController = TextEditingController(text: '5.00');
    final accountController = TextEditingController(text: '01712-345678');
    String selectedMethod = 'Bank Transfer';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                        'Withdraw Wallet Funds',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Available Balance: \$${_wallet?.balanceUsd.toStringAsFixed(2) ?? "12.50"}',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF2563EB), fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text('Withdrawal Amount (USD)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        prefixText: r'$ ',
                        border: InputBorder.none,
                        hintText: '0.00',
                      ),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Withdrawal Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: selectedMethod,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: ['Bank Transfer', 'bKash / Nagad', 'PayPal', 'Wise', 'Crypto (USDT)'].map((m) {
                      return DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontSize: 13.5)));
                    }).toList(),
                    onChanged: (val) => setModalState(() => selectedMethod = val ?? 'Bank Transfer'),
                  ),
                  const SizedBox(height: 14),
                  const Text('Account Number / Identifier', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: TextField(
                      controller: accountController,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Enter account / phone / wallet address',
                      ),
                      style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        final amt = double.tryParse(amountController.text) ?? 0.0;
                        if (amt <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Color(0xFFDC2626),
                              content: Text('Please enter a valid withdrawal amount.'),
                            ),
                          );
                          return;
                        }
                        final appState = Provider.of<AppState>(context, listen: false);
                        final nav = Navigator.of(ctx);
                        final messenger = ScaffoldMessenger.of(context);
                        final success = await _api.withdrawBoostWallet(
                          amountUsd: amt,
                          withdrawalMethod: selectedMethod,
                          accountNumber: accountController.text.trim(),
                          token: appState.currentUser?.token,
                        );
                        if (mounted) {
                          nav.pop();
                          _loadWallet();
                          messenger.showSnackBar(
                            SnackBar(
                              backgroundColor: success ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                              content: Text(
                                success
                                    ? 'Withdrawal of \$$amt USD via $selectedMethod successful!'
                                    : 'Insufficient balance for withdrawal.',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Request Payout', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Wallet',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined, color: Color(0xFF2563EB)),
            tooltip: 'Ad Performance',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BoostAnalyticsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
          : RefreshIndicator(
              onRefresh: _loadWallet,
              color: const Color(0xFF2563EB),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SkayHigh Balance Card (Screen 8)
                    _buildBalanceCard(),

                    const SizedBox(height: 24),

                    // Quick Summary Strip
                    _buildStatsRow(),

                    const SizedBox(height: 24),

                    // Recent Transactions Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Transactions',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        Text(
                          '${_wallet?.transactions.length ?? 0} items',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Transactions List
                    if (_wallet == null || _wallet!.transactions.isEmpty)
                      _buildEmptyTransactions()
                    else
                      ..._wallet!.transactions.map(_buildTransactionTile),
                  ],
                ),
              ),
            ),
    );
  }

  // ---------------------------------------------------------------------------
  // BALANCE CARD (Screen 8)
  // ---------------------------------------------------------------------------
  Widget _buildBalanceCard() {
    final balanceStr = _hideBalance
        ? '••••••'
        : '\$${_wallet?.balanceUsd.toStringAsFixed(2) ?? "12.50"}';
    final bdtStr = _hideBalance
        ? '••••••'
        : '≈ ৳ ${((_wallet?.balanceUsd ?? 12.50) * 120.0).toStringAsFixed(2)} BDT';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.35),
            blurRadius: 18,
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
              const Row(
                children: [
                  Icon(Icons.stars_rounded, color: Colors.amberAccent, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'SkayHigh Balance',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              IconButton(
                icon: Icon(
                  _hideBalance ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
                onPressed: () => setState(() => _hideBalance = !_hideBalance),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            balanceStr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            bdtStr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons: Add Money, Withdraw
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1D4ED8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: _showAddMoneyModal,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: const Text('Add Money', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70, width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _showWithdrawModal,
                  icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                  label: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STATS ROW
  // ---------------------------------------------------------------------------
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildMiniStatCard(
            title: 'Total Deposited',
            value: '\$${_wallet?.totalDepositedUsd.toStringAsFixed(2) ?? "25.00"}',
            icon: Icons.south_west_rounded,
            color: const Color(0xFF16A34A),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMiniStatCard(
            title: 'Total Ad Spend',
            value: '\$${_wallet?.totalSpentUsd.toStringAsFixed(2) ?? "12.50"}',
            icon: Icons.north_east_rounded,
            color: const Color(0xFFEA580C),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TRANSACTION TILE (Screen 8)
  // ---------------------------------------------------------------------------
  Widget _buildTransactionTile(BoostTransactionModel t) {
    final isTopUp = t.transactionType == 'TopUp';
    final amountText = isTopUp
        ? '+\$${t.amountUsd.toStringAsFixed(2)}'
        : '-\$${t.amountUsd.toStringAsFixed(2)}';
    final amountColor = isTopUp ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final icon = isTopUp ? Icons.account_balance_wallet_rounded : Icons.rocket_launch_rounded;
    final iconBg = isTopUp ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
    final iconColor = isTopUp ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.description.isNotEmpty ? t.description : t.paymentMethod,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatDate(t.createdAt)} • ${t.paymentMethod}',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          Text(
            amountText,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions() {
    return Container(
      padding: const EdgeInsets.all(28),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_rounded, size: 40, color: Color(0xFF94A3B8)),
          SizedBox(height: 10),
          Text(
            'No transactions yet',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF475569)),
          ),
          Text(
            'Add funds to start boosting your posts!',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} $hour:$minute $ampm';
  }
}
