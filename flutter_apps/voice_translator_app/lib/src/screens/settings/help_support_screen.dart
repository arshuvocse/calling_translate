import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final List<Map<String, String>> _faqs = [
    {
      'question': 'How do I boost my post for more reach?',
      'answer': 'Tap on any of your posts and select "Boost Post". Choose your budget (\$5 or \$10), select your target location and audience radius, review the order, and complete payment via SkayHigh Wallet.',
    },
    {
      'question': 'How do I change my privacy settings?',
      'answer': 'Go to Settings > Privacy. Here you can choose who can view your posts, who can contact you, toggle your profile visibility, and hide your active status.',
    },
    {
      'question': 'What happens when I block someone?',
      'answer': 'When you block a user, they will no longer be able to see your profile, posts, stories, tag you, or send you messages. They are also not notified of the block.',
    },
    {
      'question': 'How do I enable Two-Factor Authentication (2FA)?',
      'answer': 'Navigate to Settings > Account & Security > Two-Factor Authentication. Toggle the switch to ON to set up SMS verification or an authenticator app.',
    },
    {
      'question': 'How do I report copyright or community violations?',
      'answer': 'Tap the three dots on any post or profile and select "Report", or tap "Report a Problem" below to describe the issue to our safety moderation team.',
    },
  ];

  void _openReportProblemModal() {
    String selectedCategory = 'Bug / Technical Issue';
    final descriptionController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                      Icon(Icons.report_problem_outlined, color: Color(0xFFEF4444), size: 24),
                      SizedBox(width: 10),
                      Text(
                        'Report a Problem',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Encountered an issue or glitch? Let us know so our engineering team can fix it.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  const Text('Issue Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedCategory,
                        items: const [
                          DropdownMenuItem(value: 'Bug / Technical Issue', child: Text('Bug / Technical Issue')),
                          DropdownMenuItem(value: 'Account Access', child: Text('Account Access')),
                          DropdownMenuItem(value: 'Payment / Wallet / Boost', child: Text('Payment / Wallet / Boost')),
                          DropdownMenuItem(value: 'Harassment / Safety', child: Text('Harassment / Safety')),
                          DropdownMenuItem(value: 'Other Feedback', child: Text('Other Feedback')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedCategory = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Briefly explain what happened, steps to reproduce, or what went wrong...',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0), style: BorderStyle.solid),
                      borderRadius: BorderRadius.circular(10),
                      color: const Color(0xFFF8FAFC),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, color: Color(0xFF2563EB), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Attach Screenshot (Optional)',
                          style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => Navigator.pop(sheetCtx),
                          child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () async {
                            final details = descriptionController.text.trim();
                            final messenger = ScaffoldMessenger.of(context);
                            if (details.isEmpty) {
                              messenger.showSnackBar(
                                const SnackBar(content: Text('Please describe the problem')),
                              );
                              return;
                            }
                            final token = context.read<AppState>().currentUser?.token;
                            if (token == null || token.isEmpty || token.startsWith('demo-')) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Please sign in to submit a support report.'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }
                            final ok = await ApiClient().submitReport(
                              token,
                              targetType: 'support',
                              targetId: 'app',
                              reason: selectedCategory,
                              details: details,
                            );
                            if (!mounted) return;
                            if (!ok) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to submit report. Please try again.'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }
                            if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            messenger.showSnackBar(
                              SnackBar(
                                content: const Text('Thank you! Your report has been submitted to support.'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: const Color(0xFF16A34A),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          },
                          child: const Text('Submit Report', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() => Future<void>.delayed(const Duration(milliseconds: 350), descriptionController.dispose));
  }

  void _openGuidelinesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.gavel_outlined, color: Color(0xFF2563EB), size: 22),
            SizedBox(width: 8),
            Text('Community Guidelines', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF0F172A))),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. Mutual Respect & Safety\nWe do not tolerate harassment, hate speech, bullying, or violence on SkayHigh.\n\n'
                '2. Intellectual Property\nOnly share content that belongs to you or that you have authorization to publish.\n\n'
                '3. Authentic Identity\nDo not impersonate other creators, individuals, or organizations.\n\n'
                '4. Honest Commerce & Boosting\nAll ads and promoted posts must follow advertising guidelines and deliver genuine value.',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _openSafetyCenterDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF16A34A), size: 22),
            SizedBox(width: 8),
            Text('Safety Center', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Color(0xFF0F172A))),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '• Keep your 2FA enabled at all times to prevent unauthorized access.\n'
                '• Never share your one-time SMS verification codes with anyone.\n'
                '• Block and report any users that make you feel uncomfortable.\n'
                '• Check your active sessions in "Account & Security" regularly.',
                style: TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.5),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Understood', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
          'Help & Support',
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
          // Four Quick Navigation Action Cards
          Row(
            children: [
              Expanded(
                child: _buildActionTile(
                  icon: Icons.support_agent_outlined,
                  color: const Color(0xFF2563EB),
                  bg: const Color(0xFFEFF6FF),
                  title: 'Help Center',
                  subtitle: 'FAQs & Guides',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Browse the Frequently Asked Questions below or submit a support ticket.'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionTile(
                  icon: Icons.report_problem_outlined,
                  color: const Color(0xFFEF4444),
                  bg: const Color(0xFFFEF2F2),
                  title: 'Report Problem',
                  subtitle: 'Submit a ticket',
                  onTap: _openReportProblemModal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildActionTile(
                  icon: Icons.security_outlined,
                  color: const Color(0xFF10B981),
                  bg: const Color(0xFFECFDF5),
                  title: 'Safety Center',
                  subtitle: 'Tips & Controls',
                  onTap: _openSafetyCenterDialog,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionTile(
                  icon: Icons.menu_book_outlined,
                  color: const Color(0xFF8B5CF6),
                  bg: const Color(0xFFF5F3FF),
                  title: 'Guidelines',
                  subtitle: 'Rules & Terms',
                  onTap: _openGuidelinesDialog,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          const Text(
            'Frequently Asked Questions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 12),

          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _faqs.length,
              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
              itemBuilder: (ctx, index) {
                final item = _faqs[index];
                return ExpansionTile(
                  shape: const Border(),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    item['question']!,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF0F172A)),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 14),
                      child: Text(
                        item['answer']!,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.45),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A))),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }
}

