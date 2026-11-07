import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final List<Map<String, dynamic>> _reports = [
    {
      'id': 'rep-1',
      'targetType': 'Post',
      'reason': 'Hate Speech & Harassment',
      'details': 'Inappropriate comments violating community guidelines.',
      'status': 'Pending',
      'reportedAt': '10m ago',
    },
    {
      'id': 'rep-2',
      'targetType': 'Video',
      'reason': 'Copyright Infringement',
      'details': 'Unauthorized music background in full video.',
      'status': 'Pending',
      'reportedAt': '30m ago',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: const Text('Admin & Moderation Console', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Overview Summary Cards
          Row(
            children: [
              Expanded(child: _buildMetricCard('Total Users', '12,450', Colors.cyanAccent)),
              const SizedBox(width: 8),
              Expanded(child: _buildMetricCard('Channels', '1,890', AppTheme.cosmicAccentPurple)),
              const SizedBox(width: 8),
              Expanded(child: _buildMetricCard('Pending Reports', '${_reports.length}', Colors.redAccent)),
            ],
          ),
          const SizedBox(height: 20),

          // Moderation Queue
          const Text('Pending Moderation Reports', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 10),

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
                          decoration: BoxDecoration(color: Colors.redAccent.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                          child: Text(report['targetType'] as String, style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                        Text(report['reportedAt'] as String, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(report['reason'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(report['details'] as String, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() => _reports.remove(report));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report dismissed.')));
                          },
                          child: const Text('Dismiss', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                          onPressed: () {
                            setState(() => _reports.remove(report));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Content removed and violation recorded.')));
                          },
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
