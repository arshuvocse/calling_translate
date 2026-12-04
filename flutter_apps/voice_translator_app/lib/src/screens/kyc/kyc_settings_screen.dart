import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api_client.dart';
import '../../app_state.dart';
import 'kyc_history_screen.dart';
import 'kyc_wizard_flow_screen.dart';

class KycSettingsScreen extends StatefulWidget {
  const KycSettingsScreen({super.key});

  @override
  State<KycSettingsScreen> createState() => _KycSettingsScreenState();
}

class _KycSettingsScreenState extends State<KycSettingsScreen> {
  final ApiClient _api = ApiClient();
  String _kycStatus = 'NotStarted';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      final data = await _api.getKycStatus(token: token);
      if (data != null && mounted) {
        setState(() {
          _kycStatus = data['verificationStatus']?.toString() ?? 'NotStarted';
        });
      }
    });
  }

  void _showPasskeyManageDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.fingerprint, color: Color(0xFF2563EB), size: 24),
            SizedBox(width: 10),
            Text('Passkey Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Linked Passkeys:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.laptop_chromebook, color: Color(0xFF2563EB), size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Windows Hello / FIDO2', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                        Text('Created: 12 Jan 2025 • Active', style: TextStyle(fontSize: 11, color: Color(0xFF16A34A))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
              final ok = await _api.registerPasskey(token: token);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'New device passkey registered & activated successfully!' : 'Could not register passkey right now.'),
                    backgroundColor: ok ? const Color(0xFF16A34A) : Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Add Another Passkey', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'KYC Settings',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // KYC Status Highlight Card (Real Server Status)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _kycStatus.toLowerCase() == 'verified'
                    ? const [Color(0xFFEFF6FF), Color(0xFFDBEAFE)]
                    : const [Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _kycStatus.toLowerCase() == 'verified' ? const Color(0xFFBFDBFE) : const Color(0xFFCBD5E1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _kycStatus.toLowerCase() == 'verified' ? const Color(0xFF2563EB) : const Color(0xFF64748B),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _kycStatus.toLowerCase() == 'verified' ? Icons.verified : Icons.verified_user_outlined,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _kycStatus.toLowerCase() == 'verified'
                            ? 'Full KYC Active'
                            : 'KYC Status: $_kycStatus',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E3A8A)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _kycStatus.toLowerCase() == 'verified'
                            ? 'Your identity is verified on SkayHigh.'
                            : 'Complete or await admin review to unlock Verified Badge.',
                        style: const TextStyle(color: Color(0xFF1E40AF), fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Verification Management',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildTile(
                  icon: Icons.edit_note,
                  title: 'Update Personal Information',
                  subtitle: 'Name, DOB, Gender, Nationality',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KycWizardFlowScreen(initialStepIndex: 2)),
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildTile(
                  icon: Icons.document_scanner_outlined,
                  title: 'Update ID Documents',
                  subtitle: 'Passport, National ID, Driver\'s License',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KycWizardFlowScreen(initialStepIndex: 3)),
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildTile(
                  icon: Icons.face_retouching_natural,
                  title: 'Biometric Verification',
                  subtitle: 'Face ID & 3D Liveness check',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KycWizardFlowScreen(initialStepIndex: 5)),
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildTile(
                  icon: Icons.fingerprint,
                  title: 'Passkey Management',
                  subtitle: 'FIDO2 biometric credentials',
                  onTap: _showPasskeyManageDialog,
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _buildTile(
                  icon: Icons.history,
                  title: 'KYC History',
                  subtitle: 'View verification logs and audit records',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const KycHistoryScreen()),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Support & Account',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 8),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _buildTile(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  subtitle: 'KYC & compliance assistance',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Support team is available 24/7 at support@skayhigh.com')),
                    );
                  },
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.logout, color: Color(0xFFEF4444), size: 20),
                  ),
                  title: const Text(
                    'Log Out',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFEF4444)),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF2563EB), size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
      subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
      onTap: onTap,
    );
  }
}
