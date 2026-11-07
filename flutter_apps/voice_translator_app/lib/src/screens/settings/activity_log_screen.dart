import 'package:flutter/material.dart';

class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityItem {
  final String id;
  final String type; // 'post', 'comment', 'like', 'reaction', 'public_post', 'search'
  final String title;
  final String detail;
  final String time;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  _ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.time,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  String _selectedCategory = 'all';

  final List<_ActivityItem> _activities = [
    _ActivityItem(
      id: '1',
      type: 'post',
      title: 'You published a new post',
      detail: '"Beautiful place in Dubai 💙 #Dubai #Travel #Life"',
      time: '2 hours ago',
      icon: Icons.post_add,
      iconColor: const Color(0xFF2563EB),
      iconBg: const Color(0xFFEFF6FF),
    ),
    _ActivityItem(
      id: '2',
      type: 'comment',
      title: 'You commented on Sadia\'s post',
      detail: '"Congratulations on the new achievement! 🎉"',
      time: '5 hours ago',
      icon: Icons.chat_bubble_outline,
      iconColor: const Color(0xFF0EA5E9),
      iconBg: const Color(0xFFE0F2FE),
    ),
    _ActivityItem(
      id: '3',
      type: 'like',
      title: 'You liked Rafi Khan\'s photo',
      detail: 'Sunset over the Meghna river',
      time: 'Yesterday',
      icon: Icons.favorite,
      iconColor: const Color(0xFFEF4444),
      iconBg: const Color(0xFFFEE2E2),
    ),
    _ActivityItem(
      id: '4',
      type: 'reaction',
      title: 'You reacted "Love" ❤️ to Tech Talks BD',
      detail: 'React Native vs Flutter in 2026',
      time: 'Yesterday',
      icon: Icons.sentiment_very_satisfied,
      iconColor: const Color(0xFFF59E0B),
      iconBg: const Color(0xFFFEF3C7),
    ),
    _ActivityItem(
      id: '5',
      type: 'public_post',
      title: 'Shared a public video update',
      detail: 'Live testing SkayHigh AI Voice Translator!',
      time: 'Oct 28',
      icon: Icons.public,
      iconColor: const Color(0xFF10B981),
      iconBg: const Color(0xFFD1FAE5),
    ),
    _ActivityItem(
      id: '6',
      type: 'search',
      title: 'You searched for "Flutter UI design"',
      detail: 'Keyword search query',
      time: 'Oct 27',
      icon: Icons.search,
      iconColor: const Color(0xFF8B5CF6),
      iconBg: const Color(0xFFEDE9FE),
    ),
    _ActivityItem(
      id: '7',
      type: 'search',
      title: 'You searched for "SkayHigh Boost System"',
      detail: 'Keyword search query',
      time: 'Oct 26',
      icon: Icons.search,
      iconColor: const Color(0xFF8B5CF6),
      iconBg: const Color(0xFFEDE9FE),
    ),
  ];

  void _deleteActivity(String id) {
    setState(() {
      _activities.removeWhere((item) => item.id == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Activity removed from log'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _clearSearchHistory() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Clear Search History?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        content: const Text(
          'This will remove all recent searches from your activity log across all devices.',
          style: TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _activities.removeWhere((item) => item.type == 'search');
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Search history cleared'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == 'all'
        ? _activities
        : _activities.where((a) => a.type == _selectedCategory).toList();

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
          'Activity Log',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (_selectedCategory == 'search' || _selectedCategory == 'all')
            TextButton.icon(
              onPressed: _clearSearchHistory,
              icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
              label: const Text(
                'Clear Search',
                style: TextStyle(color: Color(0xFFEF4444), fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter horizontal scrollable pills
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All Activity', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Posts', 'post'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Comments', 'comment'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Likes', 'like'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Reactions', 'reaction'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Public Posts', 'public_post'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Search History', 'search'),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Activity List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.history, color: Color(0xFF94A3B8), size: 30),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No activities found',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'There is no recorded activity in this category.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      final item = filtered[index];
                      return Container(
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
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.iconBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(item.icon, color: item.iconColor, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.detail,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.time,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, color: Color(0xFF94A3B8), size: 20),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              onSelected: (val) {
                                if (val == 'delete') {
                                  _deleteActivity(item.id);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 18),
                                      SizedBox(width: 8),
                                      Text(
                                        'Delete from log',
                                        style: TextStyle(color: Color(0xFFEF4444), fontSize: 13),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String category) {
    final isSelected = _selectedCategory == category;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedCategory = category);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF475569),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

