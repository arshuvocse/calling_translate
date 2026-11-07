import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

class SavedContentScreen extends StatefulWidget {
  const SavedContentScreen({super.key});

  @override
  State<SavedContentScreen> createState() => _SavedContentScreenState();
}

class _SavedContentScreenState extends State<SavedContentScreen> {
  final ApiClient _api = ApiClient();
  List<Map<String, dynamic>> _savedItems = [];
  bool _isLoading = true;
  String _selectedTab = 'All';

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      final items = await _api.fetchSavedContent(token, category: _selectedTab);
      if (mounted) {
        setState(() {
          _savedItems = items;
          _isLoading = false;
        });
      }
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.cosmicCardBg,
        elevation: 0,
        title: const Text('Saved & Bookmarks', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: ['All', 'Post', 'QuickVideo', 'FullVideo'].map((tab) {
                final isSel = _selectedTab == tab;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tab, style: TextStyle(color: isSel ? Colors.white : Colors.white60, fontSize: 12)),
                    selected: isSel,
                    selectedColor: AppTheme.cosmicAccentPurple,
                    backgroundColor: AppTheme.cosmicCardBg,
                    onSelected: (val) {
                      setState(() => _selectedTab = tab);
                      _loadSaved();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
                : _savedItems.isEmpty
                    ? const Center(child: Text('No saved content yet. Bookmark posts and videos to view here!', style: TextStyle(color: Colors.white54, fontSize: 12)))
                    : ListView.builder(
                        itemCount: _savedItems.length,
                        itemBuilder: (context, index) {
                          final item = _savedItems[index];
                          return Card(
                            color: AppTheme.cosmicCardBg,
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              leading: const Icon(Icons.bookmark, color: AppTheme.cosmicAccentCyan),
                              title: Text('Saved ${item['contentType']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text('Saved on ${item['createdAt']}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                              trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 14),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
