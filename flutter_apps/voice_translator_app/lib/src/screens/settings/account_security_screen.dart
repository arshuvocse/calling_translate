import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';
import '../kyc/kyc_intro_landing_screen.dart';
import 'security_audit_dashboard_screen.dart';

class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({super.key});

  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _LoginSession {
  final String id;
  final String device;
  final String browserOrApp;
  final String location;
  final String time;
  final bool isCurrent;
  final IconData icon;

  _LoginSession({
    required this.id,
    required this.device,
    required this.browserOrApp,
    required this.location,
    required this.time,
    required this.isCurrent,
    required this.icon,
  });
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final ApiClient _api = ApiClient();
  bool _twoFactorEnabled = false;
  String _recoveryEmail = 'Not set';
  List<_LoginSession> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSecuritySettings();
  }

  Future<void> _loadSecuritySettings() async {
    final appState = context.read<AppState>();
    final user = appState.currentUser;
    if (mounted && user != null) {
      setState(() {
        _recoveryEmail = user.email.isNotEmpty ? user.email : 'Not set';
        _sessions = [
          _LoginSession(
            id: 'current',
            device: 'Current Device',
            browserOrApp: 'SkayHigh Client',
            location: 'Active Session',
            time: 'Active Now',
            isCurrent: true,
            icon: Icons.devices_rounded,
          ),
        ];
      });
    }

    final token = user?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) return;
    final settings = await _api.fetchUserSettings(token);
    if (settings != null && mounted) {
      setState(() {
        _twoFactorEnabled = settings['twoFactorEnabled'] == true;
        final email = settings['email']?.toString();
        if (email != null && email.isNotEmpty) _recoveryEmail = email;
      });
    }
  }

  void _openChangePasswordDialog() {
    final currentPw = TextEditingController();
    final newPw = TextEditingController();
    final confirmPw = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Change Password',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary(context)),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
              const SizedBox(height: 6),
              TextField(
                controller: currentPw,
                obscureText: true,
                style: TextStyle(color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Enter current password',
                  hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted(context)),
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(context),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Text('New Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
              const SizedBox(height: 6),
              TextField(
                controller: newPw,
                obscureText: true,
                style: TextStyle(color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'At least 6 characters',
                  hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted(context)),
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(context),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Text('Confirm New Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
              const SizedBox(height: 6),
              TextField(
                controller: confirmPw,
                obscureText: true,
                style: TextStyle(color: AppTheme.textPrimary(context)),
                decoration: InputDecoration(
                  hintText: 'Re-enter new password',
                  hintStyle: TextStyle(fontSize: 13, color: AppTheme.textMuted(context)),
                  filled: true,
                  fillColor: AppTheme.surfaceElevated(context),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              if (currentPw.text.isEmpty || newPw.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter your current password and a 6+ character new password')),
                );
                return;
              }
              if (newPw.text != confirmPw.text) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New passwords do not match')));
                return;
              }
              final token = context.read<AppState>().currentUser?.token;
              if (token == null || token.isEmpty || token.startsWith('demo-')) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please sign in to change your password.'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
                return;
              }
              final err = await _api.changePassword(token, currentPw.text, newPw.text);
              if (!mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.redAccent));
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Password updated successfully!'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF16A34A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Update', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        currentPw.dispose();
        newPw.dispose();
        confirmPw.dispose();
      });
    });
  }

  void _logOutOfOtherSessions() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Log Out of Other Sessions?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary(context))),
        content: Text(
          'This will disconnect your account on all devices except this one.',
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _sessions.removeWhere((s) => !s.isCurrent));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All other sessions terminated.')),
              );
            },
            child: const Text('Log Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openRecoveryInfoSheet({required String title, required String currentValue}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary(context))),
        content: Text(
          'Current value: $currentValue\n\nTo update verified recovery contacts, complete identity verification in KYC Settings.',
          style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const KycIntroLandingScreen()));
            },
            child: const Text('Open KYC'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg(context),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppTheme.textPrimary(context)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Account & Security',
          style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.cardBorderColor(context), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SecurityAuditDashboardScreen())),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF10B981), width: 1.2),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_rounded, color: Color(0xFF34D399), size: 28),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Anti-Hack Defense Armor', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        SizedBox(height: 3),
                        Text('AES-256-GCM Vault • Anti-Reentrancy Guard • Hardware Biometrics', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF34D399), size: 16),
                ],
              ),
            ),
          ),
          Text('Login & Security', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.key_outlined, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text('Change Password', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Update your account password securely', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                  trailing: Icon(Icons.chevron_right, color: AppTheme.textMuted(context)),
                  onTap: _openChangePasswordDialog,
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                SwitchListTile(
                  activeColor: const Color(0xFF2563EB),
                  value: _twoFactorEnabled,
                  onChanged: (val) async {
                    final messenger = ScaffoldMessenger.of(context);
                    final token = context.read<AppState>().currentUser?.token;
                    if (token == null || token.isEmpty || token.startsWith('demo-')) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Please sign in to configure Two-Factor Authentication.'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }
                    setState(() => _twoFactorEnabled = val);
                    final ok = await _api.updateUserSettings(token, {'twoFactorEnabled': val});
                    if (!mounted) return;
                    if (!ok) {
                      setState(() => _twoFactorEnabled = !val);
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Failed to update Two-Factor Authentication setting.'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }
                    messenger.showSnackBar(
                      SnackBar(content: Text(_twoFactorEnabled ? '2FA Enabled' : '2FA Disabled')),
                    );
                  },
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.security, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text('Two-Factor Authentication', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Requires a code from your device when signing in', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.verified_user_outlined, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text('Identity Verification (KYC)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('International KYC, AML compliance & Verified Badge', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                  trailing: Icon(Icons.chevron_right, color: AppTheme.textMuted(context)),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KycIntroLandingScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Login Activity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
              if (_sessions.length > 1)
                GestureDetector(
                  onTap: _logOutOfOtherSessions,
                  child: const Text('Log out of all others', style: TextStyle(fontSize: 12, color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: _sessions.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Sign in to view active login sessions.', style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 13)),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _sessions.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                    itemBuilder: (ctx, index) {
                      final session = _sessions[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(10)),
                              child: Icon(session.icon, color: const Color(0xFF2563EB), size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(session.device, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary(context))),
                                      if (session.isCurrent) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(10)),
                                          child: const Text('Active Now', style: TextStyle(color: Color(0xFF16A34A), fontSize: 10, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text('${session.browserOrApp} • ${session.location}', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 24),
          Text('Recovery Options', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textSecondary(context))),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorderColor(context)),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.email_outlined, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text('Recovery Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text(_recoveryEmail, style: const TextStyle(fontSize: 12, color: Color(0xFF16A34A))),
                  trailing: Icon(Icons.chevron_right, color: AppTheme.textMuted(context)),
                  onTap: () => _openRecoveryInfoSheet(title: 'Recovery Email', currentValue: _recoveryEmail),
                ),
                Divider(height: 1, color: AppTheme.cardBorderColor(context)),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: AppTheme.surfaceElevated(context), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.phone_outlined, color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text('Recovery Phone', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textPrimary(context))),
                  subtitle: Text('Managed via KYC Verification', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context))),
                  trailing: Icon(Icons.chevron_right, color: AppTheme.textMuted(context)),
                  onTap: () => _openRecoveryInfoSheet(title: 'Recovery Phone', currentValue: 'Configured in KYC'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
