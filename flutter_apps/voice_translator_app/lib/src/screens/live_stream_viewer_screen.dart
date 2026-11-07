import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

/// Implements the exact Live Stream Viewer screen shown in Screen 6 of the mockup,
/// without showing any viewer counts ("কতজন লাইভে আছে এটা দেখানো যাবে না").
class LiveStreamViewerScreen extends StatefulWidget {
  final LiveStreamModel liveStream;
  final String? location;

  const LiveStreamViewerScreen({
    super.key,
    required this.liveStream,
    this.location,
  });

  @override
  State<LiveStreamViewerScreen> createState() => _LiveStreamViewerScreenState();
}

class _LiveStreamViewerScreenState extends State<LiveStreamViewerScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _chatController = TextEditingController();
  late LiveStreamModel _stream;
  bool _isFollowing = false;
  String _selectedSubLanguage = 'en-US';
  bool _audioTranslationEnabled = true;
  bool _showSubtitles = true;
  String _liveSubtitleText = '🔴 [Gemini AI Translation]: "Welcome everyone to our live broadcast! Streaming stunning scenery in real-time."';
  
  // Floating reactions counter
  int _reactionHearts = 48;
  int _starBalance = 150;
  bool _hasRequestedCoHost = false;

  void _showSendStarsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFEAB308)]),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.star_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Send Stars to ${_stream.hostName}',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Your Balance: ⭐ $_starBalance Stars',
                              style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          foregroundColor: const Color(0xFFF59E0B),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text('Buy Stars', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showBuyStarsStoreModal(context);
                        },
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12, height: 24),

                  // Preset Star Packs to Send
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStarSendTile(ctx, 10, 'Cheer 👏'),
                      _buildStarSendTile(ctx, 50, 'Supporter 🔥'),
                      _buildStarSendTile(ctx, 100, 'Super Fan 💖'),
                      _buildStarSendTile(ctx, 500, 'VIP 👑'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Star Explanation
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Stars are purchased from SkayHigh. 100% of star gifts support the host and appear prominently on the live stream.',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStarSendTile(BuildContext ctx, int count, String subtitle) {
    final canAfford = _starBalance >= count;
    return InkWell(
      onTap: () {
        if (!canAfford) {
          Navigator.pop(ctx);
          _showBuyStarsStoreModal(context);
          return;
        }
        setState(() {
          _starBalance -= count;
          _chatMessages.add({
            'name': '⭐ Superchat',
            'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100',
            'text': '🌟 Sent $count Stars to ${_stream.hostName}! Keep shining! ⭐',
          });
        });
        Navigator.pop(ctx);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFF59E0B),
            content: Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Text('⭐ Sent $count Stars to ${_stream.hostName}! Superchat highlighted.'),
              ],
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: canAfford ? const Color(0xFF2B3245) : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: canAfford ? const Color(0xFFF59E0B).withValues(alpha: 0.6) : Colors.white12,
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 26),
            const SizedBox(height: 4),
            Text('$count', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 9.5)),
          ],
        ),
      ),
    );
  }

  // Official SkayHigh Star Store Modal (Item 10)
  void _showBuyStarsStoreModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFF59E0B), size: 28),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SkayHigh Official Star Store', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('Purchase Stars to send live stream gifts & superchats', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white60),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 24),

              // Star Store Packs
              _buildStarPurchaseRow(ctx, stars: 100, price: '\$0.99 (৳120)', badge: null),
              _buildStarPurchaseRow(ctx, stars: 500, price: '\$4.49 (৳540)', badge: 'POPULAR (+50 BONUS)'),
              _buildStarPurchaseRow(ctx, stars: 1200, price: '\$9.99 (৳1,200)', badge: 'BEST VALUE (+200 BONUS)'),
              _buildStarPurchaseRow(ctx, stars: 3000, price: '\$24.99 (৳3,000)', badge: 'GALAXY PACK (+500 BONUS)'),

              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Payment supported via In-App Wallet, Google Play, bKash & Cards',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStarPurchaseRow(BuildContext ctx, {required int stars, required String price, String? badge}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: badge != null ? const Color(0xFFF59E0B) : Colors.white12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Color(0xFFF59E0B),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.star_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('⭐ $stars Stars', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFF59E0B), borderRadius: BorderRadius.circular(6)),
                        child: Text(badge, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 9)),
                      ),
                    ],
                  ],
                ),
                Text('Instant recharge for live streaming', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: () {
              setState(() => _starBalance += stars);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF10B981),
                  content: Text('✅ Successfully purchased $stars Stars! Current balance: $_starBalance Stars.'),
                ),
              );
            },
            child: Text(price, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // Comments matching Screen 6 mockup
  final List<Map<String, String>> _chatMessages = [
    {
      'name': 'Rafiq Hasan',
      'avatar': 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=100&q=80',
      'text': 'Wow! So beautiful 😍',
    },
    {
      'name': 'Nusrat Jahan',
      'avatar': 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=100&q=80',
      'text': 'Which place is this?',
    },
    {
      'name': 'Tanzim Ahmed',
      'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=100&q=80',
      'text': 'Amazing view bro! 🔥',
    },
    {
      'name': 'Sadia Islam',
      'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=100&q=80',
      'text': "Can't wait to visit here ❤️",
    },
    {
      'name': 'Arif Hossain',
      'avatar': 'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=100&q=80',
      'text': 'Looks so peaceful! ❤️',
    },
  ];

  @override
  void initState() {
    super.initState();
    _stream = widget.liveStream;
    _loadLiveChats();
  }

  Future<void> _loadLiveChats() async {
    final chats = await _api.fetchLiveStreamChats(_stream.id);
    if (chats.isNotEmpty && mounted) {
      setState(() {
        for (final c in chats) {
          _chatMessages.add({
            'name': c.senderName,
            'avatar': c.senderAvatar,
            'text': c.message,
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final userAvatar = 'https://i.pravatar.cc/150?u=${appState.currentUser?.userId ?? "guest"}';
    final streamLocation = widget.location ?? 'Bali, Indonesia';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full Screen Scenic Live Stream Background Video
          Image.network(
            _stream.thumbnailUrl ?? 'https://images.unsplash.com/photo-1537996194471-e657df975ab4?auto=format&fit=crop&w=1200&q=80',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF0F172A),
              child: const Center(child: Icon(Icons.live_tv_rounded, color: Colors.white38, size: 64)),
            ),
          ),

          // Dark vignette gradient overlay for text readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.65),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.85),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),

          // 2. Top Header Bar: Back Button, LIVE Badge (No viewer count!), More Options
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),

                // Clean Red LIVE Badge (Notice: strictly no viewer count numbers)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66EF4444), blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Audio Translation Toggle
                IconButton(
                  icon: Icon(
                    _audioTranslationEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: () {
                    setState(() => _audioTranslationEnabled = !_audioTranslationEnabled);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(_audioTranslationEnabled ? 'AI Voice Translation Audio Enabled' : 'Muted Voice Translation'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),

                // More Options Menu
                IconButton(
                  icon: const Icon(Icons.more_horiz_rounded, color: Colors.white, size: 24),
                  onPressed: () => _showLiveOptionsSheet(context),
                ),
              ],
            ),
          ),

          // 3. Broadcaster Profile Card (Avatar, Name, Verified, Location, Follow Button)
          Positioned(
            top: MediaQuery.of(context).padding.top + 54,
            left: 16,
            right: 16,
            child: Row(
              children: [
                // Host Avatar with emerald online ring
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      _stream.hostAvatar,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Host Name & Location
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _stream.hostName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified, color: Color(0xFF2563EB), size: 14),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: Colors.white70, size: 11),
                          const SizedBox(width: 3),
                          Text(
                            streamLocation,
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // "Follow" Pill Button
                InkWell(
                  onTap: () {
                    setState(() => _isFollowing = !_isFollowing);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: _isFollowing ? Colors.white24 : const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: Text(
                      _isFollowing ? 'Following' : 'Follow',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Real-Time Gemini AI Translation Subtitles Overlay (Expandable/Collapsible)
          if (_showSubtitles)
            Positioned(
              top: MediaQuery.of(context).padding.top + 108,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cosmicAccentCyan.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.translate_rounded, color: AppTheme.cosmicAccentCyan, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _liveSubtitleText,
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, height: 1.25),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(() => _showSubtitles = false),
                      child: const Icon(Icons.close_rounded, color: Colors.white54, size: 16),
                    ),
                  ],
                ),
              ),
            ),

          // 5. Floating Live Chat Stream (Bottom Left)
          Positioned(
            bottom: 74,
            left: 16,
            right: 70,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: _chatMessages.map((msg) => _buildLiveCommentBubble(msg)).toList(),
            ),
          ),

          // 6. Floating Reactions Stream (Bottom Right)
          Positioned(
            bottom: 74,
            right: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildReactionBubble('❤️'),
                const SizedBox(height: 6),
                _buildReactionBubble('👍'),
                const SizedBox(height: 6),
                _buildReactionBubble('😮'),
                const SizedBox(height: 6),
                _buildReactionBubble('🔥'),
                const SizedBox(height: 6),
                _buildReactionBubble('🎉'),
              ],
            ),
          ),

          // 7. Bottom Bar: User Avatar, "Add a comment...", Emoji, Share, Heart Button
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                // Current User Avatar
                CircleAvatar(
                  radius: 17,
                  backgroundImage: NetworkImage(userAvatar),
                ),
                const SizedBox(width: 8),

                // Comment Input Field
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            decoration: const InputDecoration(
                              hintText: 'Add a comment...',
                              hintStyle: TextStyle(color: Colors.white54, fontSize: 13),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(vertical: 10),
                            ),
                            onSubmitted: _sendComment,
                          ),
                        ),
                        // Emoji Smiley Icon
                        InkWell(
                          onTap: () {},
                          child: const Icon(Icons.sentiment_satisfied_alt_rounded, color: Colors.white70, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Send / Share Button
                InkWell(
                  onTap: () => _sendComment(_chatController.text),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Gold Star Donation Button (Item 10)
                InkWell(
                  onTap: () => _showSendStarsSheet(context),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFF59E0B), Color(0xFFEAB308)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x66F59E0B), blurRadius: 8),
                      ],
                    ),
                    child: const Center(
                      child: Icon(Icons.star_rounded, color: Colors.white, size: 21),
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Co-Host Talk Show Request Button (Item 5)
                InkWell(
                  onTap: () {
                    setState(() => _hasRequestedCoHost = !_hasRequestedCoHost);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: _hasRequestedCoHost ? const Color(0xFF7C3AED) : const Color(0xFF475569),
                        content: Text(
                          _hasRequestedCoHost
                              ? 'Co-Host request sent to ${_stream.hostName}! Talk show will start when approved.'
                              : 'Co-Host request cancelled.',
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _hasRequestedCoHost ? const Color(0xFF7C3AED) : Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _hasRequestedCoHost ? const Color(0xFFA78BFA) : Colors.white30,
                        width: 1.2,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        _hasRequestedCoHost ? Icons.group_rounded : Icons.person_add_alt_1_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Red Heart Button
                InkWell(
                  onTap: () {
                    setState(() => _reactionHearts++);
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Color(0x66EF4444), blurRadius: 8),
                      ],
                    ),
                    child: const Center(
                      child: Icon(Icons.favorite, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Floating live comment bubble with user avatar, name, and comment
  Widget _buildLiveCommentBubble(Map<String, String> msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 11,
              backgroundImage: NetworkImage(msg['avatar']!),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: RichText(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${msg['name']} ',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: msg['text']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Floating reaction bubble
  Widget _buildReactionBubble(String emoji) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(emoji, style: const TextStyle(fontSize: 14)),
      ),
    );
  }

  void _sendComment(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final appState = Provider.of<AppState>(context, listen: false);
    setState(() {
      _chatMessages.add({
        'name': appState.currentUser?.displayName ?? 'You',
        'avatar': 'https://i.pravatar.cc/150?u=${appState.currentUser?.userId ?? "guest"}',
        'text': trimmed,
      });
      _chatController.clear();
    });
    final token = appState.currentUser?.token;
    if (token != null && token.isNotEmpty) {
      await _api.sendLiveStreamChat(token, _stream.id, trimmed);
    }
  }

  void _showLiveOptionsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.translate_rounded, color: Color(0xFF2563EB)),
                title: const Text('Live Translation Subtitles Language'),
                subtitle: Text('Current: $_selectedSubLanguage'),
                onTap: () {
                  Navigator.pop(context);
                  _showLanguagePicker(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.report_problem_outlined, color: Colors.orangeAccent),
                title: const Text('Report Stream'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final languages = ['en-US', 'es-ES', 'fr-FR', 'ar-SA', 'hi-IN', 'bn-BD'];
    showDialog(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Select Subtitle Language'),
        children: languages.map((lang) {
          return SimpleDialogOption(
            onPressed: () {
              setState(() {
                _selectedSubLanguage = lang;
                _showSubtitles = true;
                _liveSubtitleText = '🔴 [Gemini AI Translation in $lang]: "Welcome everyone to our live broadcast! Streaming stunning scenery in real-time."';
              });
              Navigator.pop(context);
            },
            child: Text(lang),
          );
        }).toList(),
      ),
    );
  }
}
