import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api_client.dart';
import '../../app_state.dart';
import 'kyc_models.dart';

class KycHistoryScreen extends StatefulWidget {
  const KycHistoryScreen({super.key});

  @override
  State<KycHistoryScreen> createState() => _KycHistoryScreenState();
}

class _KycHistoryScreenState extends State<KycHistoryScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = true;
  List<KycHistoryItemModel> _historyList = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final token = Provider.of<AppState>(context, listen: false).currentUser?.token;
      final rawHistory = await _api.fetchKycHistory(token: token);
      if (rawHistory.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _historyList = rawHistory.map(KycHistoryItemModel.fromJson).toList();
          _isLoading = false;
        });
        return;
      }
      final statusJson = await _api.getKycStatus(token: token);
      if (statusJson != null) {
        final statusModel = KycStatusModel.fromJson(statusJson);
        if (!mounted) return;
        setState(() {
          _historyList = statusModel.verificationHistory;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _historyList = [];
      _isLoading = false;
    });
  }

  IconData _getStepIcon(String stepName) {
    final lower = stepName.toLowerCase();
    if (lower.contains('profile')) return Icons.person_outline;
    if (lower.contains('document') || lower.contains('id') || lower.contains('passport')) return Icons.badge_outlined;
    if (lower.contains('face') || lower.contains('liveness')) return Icons.face_retouching_natural;
    if (lower.contains('passkey')) return Icons.fingerprint;
    if (lower.contains('phone')) return Icons.phone_iphone;
    if (lower.contains('email')) return Icons.email_outlined;
    return Icons.verified_user_outlined;
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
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
          'KYC History',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF2563EB)),
            onPressed: _loadHistory,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
          : RefreshIndicator(
              onRefresh: _loadHistory,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.history_toggle_off, color: Color(0xFF2563EB), size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Audit trail of all identity verification checks performed on your SkayHigh account.',
                            style: TextStyle(color: Color(0xFF1E40AF), fontSize: 13, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_historyList.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.history_rounded, color: Color(0xFF94A3B8), size: 32),
                          SizedBox(height: 8),
                          Text(
                            'No KYC verification logs yet',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF334155)),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Submit or complete KYC verification steps to view your audit history.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  ..._historyList.map((item) {
                    final isCompleted = item.isCompleted;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(_getStepIcon(item.stepName), color: const Color(0xFF2563EB), size: 22),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.stepName,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF0F172A)),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isCompleted ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isCompleted ? Icons.check_circle : Icons.access_time,
                                            color: isCompleted ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                                            size: 12,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            item.status,
                                            style: TextStyle(
                                              color: isCompleted ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (item.details != null && item.details!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.details!,
                                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  _formatDate(item.completedAt),
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                              ],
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
