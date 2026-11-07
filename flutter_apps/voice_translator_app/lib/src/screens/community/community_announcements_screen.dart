import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/community_models.dart';

class CommunityAnnouncementsScreen extends StatefulWidget {
  final String communityId;

  const CommunityAnnouncementsScreen({super.key, required this.communityId});

  @override
  State<CommunityAnnouncementsScreen> createState() => _CommunityAnnouncementsScreenState();
}

class _CommunityAnnouncementsScreenState extends State<CommunityAnnouncementsScreen> {
  final ApiClient _api = ApiClient();
  List<CommunityAnnouncementModel> _announcements = [];
  bool _isLoading = true;
  final Map<String, bool> _liked = {};
  final Map<String, bool> _hearted = {};

  @override
  void initState() {
    super.initState();
    _loadAnnouncements();
  }

  Future<void> _loadAnnouncements() async {
    setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);
    final list = await _api.fetchCommunityAnnouncements(widget.communityId, token: appState.currentUser?.token);
    if (mounted) {
      setState(() {
        _announcements = list;
        _isLoading = false;
      });
    }
  }

  void _showPostAnnouncementDialog() {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String? imageUrl = 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Post Announcement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Title (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(hintText: 'e.g. Important Community Update', border: InputBorder.none),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Message Content', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(hintText: 'Write announcement message for all members...', border: InputBorder.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    if (contentCtrl.text.trim().isEmpty) return;
                    final appState = Provider.of<AppState>(context, listen: false);
                    final newAnn = await _api.postCommunityAnnouncement(
                      communityId: widget.communityId,
                      content: contentCtrl.text.trim(),
                      title: titleCtrl.text.trim().isEmpty ? null : titleCtrl.text.trim(),
                      imageUrl: imageUrl,
                      authorName: appState.currentUser?.displayName ?? 'Rafiqul Hasan',
                      authorRole: 'Community Creator',
                      token: appState.currentUser?.token,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                    }
                    if (!mounted) return;
                    if (newAnn != null) {
                      setState(() => _announcements.insert(0, newAnn));
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF16A34A),
                        content: Text('Announcement broadcasted to all community groups!'),
                      ),
                    );
                  },
                  child: const Text('Broadcast Announcement', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Community Announcement',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_comment_rounded, color: Color(0xFF2563EB)),
            tooltip: 'Post Announcement',
            onPressed: _showPostAnnouncementDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
          : _announcements.isEmpty
              ? const Center(child: Text('No announcements posted yet.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _announcements.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final a = _announcements[index];
                    return _buildAnnouncementFullCard(a);
                  },
                ),
    );
  }

  Widget _buildAnnouncementFullCard(CommunityAnnouncementModel a) {
    final isHearted = _hearted[a.id] ?? false;
    final isLiked = _liked[a.id] ?? false;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.network(
                    a.authorAvatar ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.account_circle, size: 44),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            a.authorName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              a.authorRole,
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text('Community Creator • 2h ago', style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8))),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Message Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              a.content,
              style: const TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.45),
            ),
          ),

          // Attached Image (Screen 14)
          if (a.imageUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              child: Image.network(
                a.imageUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            ),
          ],

          // Reaction Counters Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    setState(() => _hearted[a.id] = !isHearted);
                  },
                  child: Row(
                    children: [
                      Icon(
                        isHearted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: const Color(0xFFEF4444),
                        size: 20,
                      ),
                      const SizedBox(width: 5),
                      Text('${a.heartsCount + (isHearted ? 1 : 0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                InkWell(
                  onTap: () {
                    setState(() => _liked[a.id] = !isLiked);
                  },
                  child: Row(
                    children: [
                      Icon(
                        isLiked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                        color: const Color(0xFF2563EB),
                        size: 19,
                      ),
                      const SizedBox(width: 5),
                      Text('${a.likesCount + (isLiked ? 1 : 0)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Row(
                  children: [
                    const Icon(Icons.mode_comment_outlined, color: Color(0xFF64748B), size: 19),
                    const SizedBox(width: 5),
                    Text('${a.commentsCount}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF475569))),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

