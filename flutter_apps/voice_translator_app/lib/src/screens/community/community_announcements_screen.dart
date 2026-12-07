import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api_client.dart';
import '../../app_state.dart';
import '../../models/community_models.dart';
import '../../theme/app_theme.dart';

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

  static final RegExp _guidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<void> _loadAnnouncements() async {
    if (!_guidPattern.hasMatch(widget.communityId.trim())) {
      if (mounted) {
        setState(() {
          _announcements = [];
          _isLoading = false;
        });
      }
      return;
    }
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
    final imageUrlCtrl = TextEditingController();
    final isDark = AppTheme.isDark(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.cosmicCardBg : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          gradient: AppTheme.purpleGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Post Announcement',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: isDark ? Colors.white60 : Colors.black54),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Title (Optional)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: titleCtrl,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'e.g. Important Community Update',
                    hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8), fontSize: 13.5),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Message Content',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Write announcement message for all members...',
                    hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8), fontSize: 13.5),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Image URL (Optional)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFCBD5E1)),
                ),
                child: TextField(
                  controller: imageUrlCtrl,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'https://example.com/banner.jpg',
                    hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8), fontSize: 13.5),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.purpleGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      if (contentCtrl.text.trim().isEmpty) return;
                      final appState = Provider.of<AppState>(context, listen: false);
                      final imgText = imageUrlCtrl.text.trim();
                      final newAnn = await _api.postCommunityAnnouncement(
                        communityId: widget.communityId,
                        content: contentCtrl.text.trim(),
                        title: titleCtrl.text.trim().isEmpty ? null : titleCtrl.text.trim(),
                        imageUrl: imgText.isEmpty ? null : imgText,
                        authorName: appState.currentUser?.displayName ?? 'Community Member',
                        authorRole: 'Community Creator',
                        token: appState.currentUser?.token,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (!mounted) return;
                      if (newAnn != null) {
                        setState(() => _announcements.insert(0, newAnn));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: AppTheme.onlineGreen,
                            content: Text('Announcement broadcasted to all community groups!'),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: AppTheme.liveRed,
                            content: Text('Failed to broadcast announcement. Please sign in and retry.'),
                          ),
                        );
                      }
                    },
                    child: const Text('Broadcast Announcement', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      titleCtrl.dispose();
      contentCtrl.dispose();
      imageUrlCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.cosmicBackground : AppTheme.signalBackground,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.cosmicBackground : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Community Announcement',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: AppTheme.purpleGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add_comment_rounded, color: Colors.white, size: 18),
              ),
              tooltip: 'Post Announcement',
              onPressed: _showPostAnnouncementDialog,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.cosmicAccentPurple))
          : _announcements.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.campaign_outlined, size: 54, color: isDark ? AppTheme.textMutedDark : Colors.grey),
                      const SizedBox(height: 12),
                      Text(
                        'No announcements posted yet.',
                        style: TextStyle(
                          color: isDark ? AppTheme.textSecondaryDark : Colors.grey.shade600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                )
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
    final isDark = AppTheme.isDark(context);

    return Container(
      decoration: isDark
          ? AppTheme.cosmicCardDecoration(elevated: true)
          : BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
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
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.6), width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      a.authorAvatar ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.account_circle, size: 44),
                    ),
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
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              gradient: isDark ? AppTheme.cyanGlowGradient : null,
                              color: isDark ? null : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              a.authorRole,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF2563EB),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Community Creator • 2h ago',
                        style: TextStyle(fontSize: 11.5, color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF94A3B8)),
                      ),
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
              style: TextStyle(
                fontSize: 14,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                height: 1.5,
              ),
            ),
          ),

          // Attached Image
          if (a.imageUrl != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(0)),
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
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() => _hearted[a.id] = !isHearted);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          isHearted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: const Color(0xFFEF4444),
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${a.heartsCount + (isHearted ? 1 : 0)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() => _liked[a.id] = !isLiked);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          isLiked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                          color: isDark ? AppTheme.cosmicGlowCyan : const Color(0xFF2563EB),
                          size: 19,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${a.likesCount + (isLiked ? 1 : 0)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Row(
                  children: [
                    Icon(
                      Icons.mode_comment_outlined,
                      color: isDark ? AppTheme.textMutedDark : const Color(0xFF64748B),
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${a.commentsCount}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF475569),
                      ),
                    ),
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
