import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../theme/app_theme.dart';

class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityItem {
  final String id;
  final String type;
  final String title;
  final String detail;
  final String time;
  final IconData icon;
  final Color iconColor;

  _ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.time,
    required this.icon,
    required this.iconColor,
  });
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  final ApiClient _api = ApiClient();
  String _selectedCategory = 'all';
  bool _isLoading = true;
  List<_ActivityItem> _activities = [];

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    final token = context.read<AppState>().currentUser?.token;
    if (token == null || token.isEmpty || token.startsWith('demo-')) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final raw = await _api.fetchActivityLog(token);
    if (!mounted) return;
    setState(() {
      _activities = raw.map((item) {
        final rawType = (item['activityType']?.toString() ?? 'post').toLowerCase();
        IconData icon = Icons.post_add;
        Color color = const Color(0xFF2563EB);
        if (rawType == 'comment') {
          icon = Icons.chat_bubble_outline;
          color = const Color(0xFF0EA5E9);
        } else if (rawType == 'translation') {
          icon = Icons.translate_rounded;
          color = const Color(0xFF10B981);
        }
        return _ActivityItem(
          id: item['id']?.toString() ?? '',
          type: rawType,
          title: item['title']?.toString() ?? 'Activity',
          detail: item['details']?.toString() ?? '',
          time: item['createdAt']?.toString().split('T').first ?? '',
          icon: icon,
          iconColor: color,
        );
      }).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == 'all'
        ? _activities
        : _activities.where((a) => a.type == _selectedCategory).toList();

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
          'Activity Log',
          style: TextStyle(color: AppTheme.textPrimary(context), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppTheme.cardBorderColor(context), height: 1),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _buildFilterChip('All Activity', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Posts', 'post'),
                const SizedBox(width: 8),
                _buildFilterChip('Comments', 'comment'),
                const SizedBox(width: 8),
                _buildFilterChip('Translations', 'translation'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadActivities,
                    child: filtered.isEmpty
                        ? ListView(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
                                child: Column(
                                  children: [
                                    Icon(Icons.history_toggle_off, size: 48, color: AppTheme.textMuted(context)),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No activity recorded yet',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Your posts, comments, and live translations will appear here.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (ctx, i) {
                              final item = filtered[i];
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardBg(context),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.cardBorderColor(context)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: item.iconColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(item.icon, color: item.iconColor, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary(context))),
                                          if (item.detail.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              item.detail,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
                                            ),
                                          ],
                                          const SizedBox(height: 4),
                                          Text(item.time, style: TextStyle(fontSize: 11, color: AppTheme.textMuted(context))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final selected = _selectedCategory == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedCategory = value),
      selectedColor: const Color(0xFF2563EB),
      backgroundColor: AppTheme.cardBg(context),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppTheme.textPrimary(context),
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
    );
  }
}
