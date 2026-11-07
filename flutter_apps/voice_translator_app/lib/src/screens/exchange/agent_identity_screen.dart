import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'creator_escrow_flow_screen.dart';

class AgentIdentityScreen extends StatelessWidget {
  final String agentCode;
  const AgentIdentityScreen({super.key, this.agentCode = 'AG-BD-1028'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Agent Profile', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          children: [
            // Agent Shield / Banner Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F3B2C), Color(0xFF134E39), Color(0xFF065F46)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF065F46).withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_outlined, color: AppTheme.onlineGreen, size: 44),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    agentCode,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text('Bangladesh (BDT)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildPill('Verified', const Color(0xFF10B981)),
                      const SizedBox(width: 6),
                      _buildPill('Elite', const Color(0xFF6366F1)),
                      const SizedBox(width: 6),
                      _buildPill('● Online', const Color(0xFF34D399)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Rating & Reviews
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ...List.generate(5, (_) => const Icon(Icons.star, color: Colors.amber, size: 20)),
                const SizedBox(width: 8),
                const Text('5.0', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                const Text(' (215 Reviews)', style: TextStyle(color: Colors.white54, fontSize: 13)),
              ],
            ),

            const SizedBox(height: 20),

            // Stats Cards Row: Total Orders, Success Rate, Response Time
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.cosmicCardBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn('Total Orders', '1,245'),
                  Container(width: 1, height: 32, color: Colors.white12),
                  _buildStatColumn('Success Rate', '99.6%', valueColor: AppTheme.onlineGreen),
                  Container(width: 1, height: 32, color: Colors.white12),
                  _buildStatColumn('Response Time', '2-5 min'),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // About Agent
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.cosmicCardBorder),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About Agent', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text(
                    'Trusted exchange partner. Fast & secure transactions with instant mobile banking settlements. 24/7 online support guaranteed.',
                    style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Supported Payment Methods
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.cosmicCardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Supported Payment Methods', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMethodItem(Icons.phone_android, 'bKash', Colors.redAccent),
                      _buildMethodItem(Icons.wallet, 'Nagad', Colors.orangeAccent),
                      _buildMethodItem(Icons.account_balance, 'Bank', const Color(0xFF38BDF8)),
                      _buildMethodItem(Icons.credit_card, 'Rocket', AppTheme.cosmicAccentPurple),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cosmicAccentPurple,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  elevation: 4,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreatorEscrowFlowScreen(initialStep: 3),
                    ),
                  );
                },
                child: const Text('Select This Agent', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  static Widget _buildStatColumn(String label, String value, {Color? valueColor}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(color: valueColor ?? Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  static Widget _buildMethodItem(IconData icon, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}
