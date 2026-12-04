import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ApiClient _api = ApiClient();
  bool _loading = true;
  String? _errorMessage;

  int _totalUsers = 0;
  int _totalChannels = 0;
  int _pendingReportsCount = 0;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _pendingKycs = [];
  List<AppUser> _adminUsers = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final token = context.read<AppState>().currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMessage = 'Admin authentication required to view live moderation metrics.';
        });
      }
      return;
    }

    final results = await Future.wait([
      _api.fetchAdminDashboard(token),
      _api.fetchPendingKycs(token),
      _api.fetchAdminUsers(token),
    ]);
    final data = results[0] as Map<String, dynamic>?;
    final kycs = results[1] as List<Map<String, dynamic>>;
    final users = results[2] as List<AppUser>;
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _loading = false;
        _errorMessage = 'Unable to load admin metrics (requires Admin role permissions).';
      });
      return;
    }

    final rawReports = (data['recentReports'] as List<dynamic>?) ?? const [];
    setState(() {
      _totalUsers = (data['totalUsers'] as num?)?.toInt() ?? 0;
      _totalChannels = (data['totalChannels'] as num?)?.toInt() ?? 0;
      _pendingReportsCount = (data['pendingReports'] as num?)?.toInt() ?? 0;
      _reports = rawReports
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((r) => (r['status']?.toString() ?? 'Pending') == 'Pending')
          .toList();
      _pendingKycs = kycs;
      _adminUsers = users;
      _loading = false;
    });
  }

  Future<void> _reviewKyc(Map<String, dynamic> kyc, bool approve) async {
    final token = context.read<AppState>().currentUser?.token;
    final kycId = kyc['id']?.toString() ?? '';
    if (token == null || token.isEmpty || kycId.isEmpty) return;
    final ok = await _api.reviewKyc(token, kycId: kycId, approve: approve);
    if (!mounted) return;
    if (ok) {
      await _loadDashboard();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: approve ? AppTheme.onlineGreen : Colors.redAccent,
          content: Text(approve ? 'KYC approved & Verified badge granted.' : 'KYC rejected.'),
        ),
      );
    }
  }

  Future<void> _toggleUserVerified(AppUser user) async {
    final token = context.read<AppState>().currentUser?.token;
    if (token == null || token.isEmpty) return;
    final nextVal = !user.isVerified;
    final ok = await _api.verifyAdminUser(token, user.id, isVerified: nextVal);
    if (!mounted) return;
    if (ok) {
      await _loadDashboard();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: nextVal ? const Color(0xFF2563EB) : Colors.orange,
          content: Text('${user.displayName} ${nextVal ? 'verified ✓' : 'unverified'}.'),
        ),
      );
    }
  }

  Future<void> _resolveReport(Map<String, dynamic> report, {required bool takeAction}) async {
    final token = context.read<AppState>().currentUser?.token;
    final id = report['id']?.toString() ?? '';
    if (token == null || token.isEmpty || id.isEmpty) return;

    final ok = await _api.resolveAdminReport(
      token,
      id,
      resolution: takeAction ? 'ActionTaken' : 'Dismissed',
      adminNotes: takeAction ? 'Removed via Admin Console' : 'Dismissed by moderator',
      takeAction: takeAction,
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _reports.remove(report);
        if (_pendingReportsCount > 0) _pendingReportsCount--;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(takeAction ? 'Content removed and violation recorded.' : 'Report dismissed.'),
          backgroundColor: takeAction ? Colors.redAccent : AppTheme.onlineGreen,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update report. Check admin permissions.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: const Text(
          'Admin & Moderation Console',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh metrics',
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _loadDashboard,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(child: _buildMetricCard('Total Users', '$_totalUsers', Colors.cyanAccent)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricCard('Channels', '$_totalChannels', AppTheme.cosmicAccentPurple)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildMetricCard('Pending Reports', '$_pendingReportsCount', Colors.redAccent)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                      ),
                      child: Text(_errorMessage!, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ),
                  const Text(
                    'Pending KYC Verification Queue',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (_pendingKycs.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: AppTheme.cosmicCardDecoration(),
                      child: const Center(
                        child: Text('No pending KYC applications.', style: TextStyle(color: Colors.white54, fontSize: 13)),
                      ),
                    )
                  else
                    ..._pendingKycs.map((k) => Card(
                          color: AppTheme.cosmicCardBg,
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF1E3A8A),
                              child: Icon(Icons.verified_user_outlined, color: Colors.white),
                            ),
                            title: Text(k['fullName']?.toString() ?? 'Applicant', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            subtitle: Text('${k['documentType'] ?? 'ID'} • ${k['nationality'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Reject KYC',
                                  icon: const Icon(Icons.close, color: Colors.redAccent),
                                  onPressed: () => _reviewKyc(k, false),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.onlineGreen),
                                  onPressed: () => _reviewKyc(k, true),
                                  child: const Text('Approve', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        )),
                  const SizedBox(height: 16),
                  const Text(
                    'User Verification Badges',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  ..._adminUsers.take(15).map((u) => Card(
                        color: AppTheme.cosmicCardBg,
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          title: Row(
                            children: [
                              Flexible(child: Text(u.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14))),
                              if (u.isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.verified, color: Color(0xFF38BDF8), size: 16),
                              ],
                            ],
                          ),
                          subtitle: Text('${u.email}${u.phoneNumber != null ? ' • ${u.phoneNumber}' : ''}', style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
                          trailing: OutlinedButton(
                            onPressed: () => _toggleUserVerified(u),
                            child: Text(u.isVerified ? 'Revoke Badge' : 'Grant Badge ✓', style: const TextStyle(fontSize: 11.5)),
                          ),
                        ),
                      )),
                  const SizedBox(height: 20),
                  const Text(
                    'Pending Moderation Reports',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  if (_reports.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: AppTheme.cosmicCardDecoration(),
                      child: const Center(
                        child: Text(
                          'No pending moderation reports.',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ..._reports.map((report) {
                      return Card(
                        color: AppTheme.cosmicCardBg,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      report['targetType']?.toString() ?? 'Content',
                                      style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(
                                    report['createdAt']?.toString().split('T').first ?? '',
                                    style: const TextStyle(color: Colors.white38, fontSize: 10),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                report['reason']?.toString() ?? 'Reported violation',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                report['details']?.toString() ?? '',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => _resolveReport(report, takeAction: false),
                                    child: const Text('Dismiss', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                    onPressed: () => _resolveReport(report, takeAction: true),
                                    child: const Text('Remove Content', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }

  Widget _buildMetricCard(String title, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cosmicCardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(val, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ],
      ),
    );
  }
}
