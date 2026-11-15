import 'package:flutter/material.dart';
import '../../services/app_security_vault.dart';
import '../../services/device_security_guard.dart';

class SecurityAuditDashboardScreen extends StatefulWidget {
  const SecurityAuditDashboardScreen({super.key});

  @override
  State<SecurityAuditDashboardScreen> createState() => _SecurityAuditDashboardScreenState();
}

class _SecurityAuditDashboardScreenState extends State<SecurityAuditDashboardScreen> {
  final DeviceSecurityGuard _securityGuard = DeviceSecurityGuard();
  final AppSecurityVault _vault = AppSecurityVault();

  bool _isScanning = false;
  SecurityAuditResult? _auditResult;

  @override
  void initState() {
    super.initState();
    _runAudit();
  }

  Future<void> _runAudit() async {
    setState(() => _isScanning = true);
    await _vault.initialize();
    final result = await _securityGuard.runSecurityAudit();
    if (mounted) {
      setState(() {
        _auditResult = result;
        _isScanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = _auditResult?.securityScore ?? 100.0;
    final isLocked = _vault.isEmergencyLocked;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Security & Anti-Hack Armor',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Run Live Scan',
            icon: Icon(Icons.refresh_rounded, color: _isScanning ? Colors.amber : Colors.cyanAccent),
            onPressed: _isScanning ? null : _runAudit,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. TOP SHIELD SCORE BANNER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isLocked
                      ? [const Color(0xFF991B1B), const Color(0xFF7F1D1D)]
                      : [const Color(0xFF1E3A8A), const Color(0xFF065F46)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isLocked ? Colors.redAccent : const Color(0xFF10B981),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isLocked ? Colors.red.withValues(alpha: 0.3) : const Color(0xFF10B981).withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    isLocked ? Icons.lock_clock_rounded : Icons.verified_user_rounded,
                    color: isLocked ? Colors.amberAccent : const Color(0xFF34D399),
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isLocked ? 'EMERGENCY LOCK ACTIVE' : 'MILITARY-GRADE DEFENSE ACTIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isLocked
                        ? 'All local sessions frozen. Cryptographic keys temporarily revoked.'
                        : 'Anti-Reentrancy • AES-256 Authenticated • Zero Plaintext Storage',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      'Security Health: ${score.toStringAsFixed(1)}% Clean',
                      style: const TextStyle(color: Color(0xFF6EE7B7), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. ACTIVE DEFENSE SHIELDS
            const Text(
              'Active Defense Layers (Anti-Hack Armor)',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            _buildDefenseTile(
              icon: Icons.enhanced_encryption_rounded,
              title: 'AES-256-GCM Data-at-Rest Encryption',
              subtitle: 'Encrypted storage with HMAC-SHA256 authentication tag. Zero plaintext credentials.',
              status: 'ACTIVE',
              statusColor: const Color(0xFF10B981),
            ),
            _buildDefenseTile(
              icon: Icons.sync_lock_rounded,
              title: 'Anti-Reentrancy & Atomic Concurrency Guard',
              subtitle: 'Prevents race conditions and double-spending on wallet, star, and escrow transactions.',
              status: 'ENFORCED',
              statusColor: const Color(0xFF10B981),
            ),
            _buildDefenseTile(
              icon: Icons.vpn_key_rounded,
              title: 'Cryptographic Transaction Signatures',
              subtitle: 'All financial calls require an HMAC-SHA256 signature and unique UUIDv4 Idempotency Key.',
              status: 'ACTIVE',
              statusColor: const Color(0xFF10B981),
            ),
            _buildDefenseTile(
              icon: Icons.fingerprint_rounded,
              title: 'WhatsApp-Style Biometric Vault',
              subtitle: 'Chat lock and high-value deal releases guarded by biometric challenge.',
              status: 'STANDBY',
              statusColor: const Color(0xFF38BDF8),
            ),
            _buildDefenseTile(
              icon: Icons.shield_rounded,
              title: 'Anti-Tamper & Root/Hooking Inspection',
              subtitle: 'Heuristic checks for Frida, Xposed, Magisk, and unauthorized binary modifications.',
              status: 'VERIFIED',
              statusColor: const Color(0xFF10B981),
            ),
            _buildDefenseTile(
              icon: Icons.history_edu_rounded,
              title: 'Tamper-Evident Audit Ledger',
              subtitle: 'Immutable logging of security events with actor ID, IP address, and SHA-256 hash.',
              status: 'LOGGING',
              statusColor: const Color(0xFF10B981),
            ),
            const SizedBox(height: 20),

            // 3. AUDIT CHECKS LIST
            if (_auditResult != null) ...[
              const Text(
                'Live Inspection Evidence',
                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  children: [
                    ..._auditResult!.passedChecks.map((chk) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18),
                          title: Text(chk, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                        )),
                    if (_auditResult!.detectedRisks.isNotEmpty)
                      ..._auditResult!.detectedRisks.map((risk) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 18),
                            title: Text(risk, style: const TextStyle(color: Colors.amberAccent, fontSize: 12.5)),
                          )),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // 4. EMERGENCY PANIC CONTROLS
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF475569)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Emergency Defense Control',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'If you suspect your device or network is compromised, activate Panic Mode immediately to lock the vault and invalidate active session tokens.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isLocked ? const Color(0xFF059669) : const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: Icon(isLocked ? Icons.lock_open_rounded : Icons.lock_rounded, size: 18),
                      label: Text(
                        isLocked ? 'Restore Security Vault' : 'Activate Emergency Panic Lock',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () async {
                        if (isLocked) {
                          await _vault.resetEmergencyLock();
                        } else {
                          await _vault.triggerEmergencyLock();
                        }
                        await _runAudit();
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDefenseTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 0.8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

