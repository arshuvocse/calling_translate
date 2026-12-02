import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../kyc/kyc_settings_screen.dart';
import '../settings/account_security_screen.dart';

class ExchangeIdentityScreen extends StatelessWidget {
  final String exchangeId;
  const ExchangeIdentityScreen({super.key, this.exchangeId = 'EX-9KDBP2'});

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.cosmicAccentPurple,
        content: Text('Copied: $text'),
        behavior: SnackBarBehavior.floating,
      ),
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
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('My Exchange Identity', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          children: [
            // Exchange Identity Big Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF311068), Color(0xFF4C1D95), Color(0xFF6D28D9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6D28D9).withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text('Your Exchange ID', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        exchangeId,
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 1),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.copy, color: Colors.white70, size: 20),
                        onPressed: () => _copy(context, exchangeId),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, color: AppTheme.onlineGreen, size: 16),
                        SizedBox(width: 6),
                        Text('Verified Creator', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Member Since  Jan 12, 2024', style: TextStyle(color: Colors.white60, fontSize: 11)),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Privacy Notice
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E143E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF6366F1).withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: Color(0xFFA5B4FC), size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your Exchange ID is used for all financial transactions. Keep it private to protect your account.',
                      style: TextStyle(color: Color(0xFFA5B4FC), fontSize: 11, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Settings Navigation Tiles
            _buildNavTile(
              icon: Icons.badge_outlined,
              title: 'Verification Level',
              subtitle: 'Level 2 (Identity & Mobile Verified)',
              trailing: 'Level 2 >',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KycSettingsScreen())),
            ),
            const SizedBox(height: 12),
            _buildNavTile(
              icon: Icons.tune,
              title: 'Limits & Permissions',
              subtitle: 'Daily Withdrawal Limit: \$5,000.00 USD',
              trailing: '>',
              onTap: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: AppTheme.cosmicCardBg,
                    title: const Text('Exchange Limits', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    content: const Text(
                      'Level 2 Verified Limits:\n• Daily Withdrawal: \$5,000.00 USD\n• Single Escrow Order: \$2,500.00 USD\n• P2P Monthly Volume: \$50,000.00 USD',
                      style: TextStyle(color: Colors.white70, height: 1.5),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            _buildNavTile(
              icon: Icons.lock_outline,
              title: 'Security Settings',
              subtitle: '2FA Authenticator & Anti-Phishing Code',
              trailing: '>',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountSecurityScreen())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String trailing,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.cosmicGlowCyan, size: 20),
        ),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: Text(trailing, style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontWeight: FontWeight.bold, fontSize: 13)),
        onTap: onTap,
      ),
    );
  }
}
