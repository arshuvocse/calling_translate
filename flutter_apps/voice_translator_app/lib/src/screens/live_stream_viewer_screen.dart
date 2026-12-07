import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../api_client.dart';
import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../services/live_tv_conference_service.dart';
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
  String _liveSubtitleText = '';
  signalr.HubConnection? _viewerHub;
  
  // Floating reactions counter
  int _reactionHearts = 0;
  int _starBalance = 250;
  bool _hasRequestedCoHost = false;
  Map<String, dynamic>? _activeGiftBanner;
  Timer? _giftBannerTimer;
  final List<_ReactionItem> _activeReactionParticles = [];
  int _reactionParticleId = 0;
  final List<Map<String, dynamic>> _activeGuests = [];
  LiveTvConferenceService? _tvConf;
  MediaStream? _coHostLocalStream;
  final RTCVideoRenderer _coHostLocalRenderer = RTCVideoRenderer();
  bool _isJoinedAsCoHost = false;

  Future<void> _joinAsCoHostSpeaker() async {
    if (_isJoinedAsCoHost || _viewerHub == null) return;
    _isJoinedAsCoHost = true;
    try {
      await _coHostLocalRenderer.initialize();
      final stream = await navigator.mediaDevices.getUserMedia({'audio': true, 'video': true});
      _coHostLocalStream = stream;
      _coHostLocalRenderer.srcObject = stream;
    } catch (_) {}
    if (!mounted) return;
    final user = Provider.of<AppState>(context, listen: false).currentUser;
    final tv = LiveTvConferenceService(
      streamId: _stream.id,
      myUserId: user?.userId ?? 'guest',
      myDisplayName: user?.displayName ?? 'Co-Host',
      hub: _viewerHub!,
      getLocalStream: () => _coHostLocalStream,
    );
    tv.addListener(() {
      if (mounted) setState(() {});
    });
    await tv.joinRoom();
    if (mounted) setState(() => _tvConf = tv);
  }

  Future<void> _leaveCoHostSpeaker() async {
    await _tvConf?.leaveRoom();
    _tvConf?.dispose();
    _tvConf = null;
    _coHostLocalStream?.getTracks().forEach((t) => t.stop());
    await _coHostLocalStream?.dispose();
    _coHostLocalStream = null;
    _isJoinedAsCoHost = false;
    if (mounted) setState(() {});
  }

  final List<Map<String, dynamic>> _liveGiftsList = [
    {'name': 'Rose', 'icon': '🌹', 'stars': 10, 'subtitle': 'Cheer'},
    {'name': 'Chocolate', 'icon': '🍫', 'stars': 30, 'subtitle': 'Sweet'},
    {'name': 'Love Heart', 'icon': '💖', 'stars': 50, 'subtitle': 'Love'},
    {'name': 'Diamond', 'icon': '💎', 'stars': 100, 'subtitle': 'Sparkle'},
    {'name': 'Rocket', 'icon': '🚀', 'stars': 500, 'subtitle': 'Fly High'},
    {'name': 'Sports Car', 'icon': '🏎️', 'stars': 1000, 'subtitle': 'Luxury'},
    {'name': 'Crown', 'icon': '👑', 'stars': 2000, 'subtitle': 'Royalty'},
    {'name': 'Super Star', 'icon': '⭐', 'stars': 5000, 'subtitle': 'Galaxy'},
  ];

  void _triggerFloatingReaction(String emoji, {bool broadcast = true}) {
    final rand = Random();
    final xOffset = (rand.nextDouble() * 70) - 35;
    final item = _ReactionItem(
      id: ++_reactionParticleId,
      emoji: emoji,
      xOffset: xOffset,
    );
    setState(() {
      _reactionHearts++;
      _activeReactionParticles.add(item);
    });
    if (broadcast) {
      if (_viewerHub != null) {
        try {
          _viewerHub!.invoke('SendLiveReaction', args: <Object>[_stream.id, emoji]);
        } catch (_) {}
      }
      final appState = Provider.of<AppState>(context, listen: false);
      final token = appState.currentUser?.token;
      if (token != null && emoji == '❤️') {
        _api.likeLiveStream(token, _stream.id);
      }
    }
  }

  void _showSendStarsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final appState = Provider.of<AppState>(context, listen: false);
          final rawAv = appState.currentUser?.avatarUrl ?? '';
          final userAvatar = rawAv.contains('pravatar.cc') ? '' : rawAv;
          final userName = appState.currentUser?.displayName ?? 'You';

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
                        child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Send Live Gift to ${_stream.hostName}',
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
                  const Divider(color: Colors.white12, height: 20),

                  // 8 Gift Grid (Facebook / TikTok style)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _liveGiftsList.length,
                    itemBuilder: (context, index) {
                      final gift = _liveGiftsList[index];
                      final cost = gift['stars'] as int;
                      final canAfford = _starBalance >= cost;

                      return InkWell(
                        onTap: () {
                          if (!canAfford) {
                            Navigator.pop(ctx);
                            _showBuyStarsStoreModal(context);
                            return;
                          }
                          final giftMsg = 'Sent Gift: ${gift['icon']} ${gift['name']} ($cost Stars) to ${_stream.hostName}!';
                          setState(() {
                            _starBalance -= cost;
                            _activeGiftBanner = {
                              'sender': userName,
                              'avatar': userAvatar,
                              'giftName': gift['name'],
                              'icon': gift['icon'],
                              'stars': cost,
                            };
                            _chatMessages.add({
                              'id': 'gift-${DateTime.now().millisecondsSinceEpoch}',
                              'name': '⭐ ${gift['name']} Gift',
                              'avatar': userAvatar,
                              'text': '🎁 $giftMsg',
                            });
                          });

                          if (_viewerHub != null) {
                            try {
                              _viewerHub!.invoke('SendLiveComment', args: <Object>[_stream.id, giftMsg]);
                            } catch (_) {}
                          }
                          final token = appState.currentUser?.token;
                          if (token != null && token.isNotEmpty) {
                            _api.sendLiveStreamChat(token, _stream.id, giftMsg);
                            if (!token.startsWith('demo-')) {
                              _api.recordStarGift(
                                token,
                                creatorUserId: _stream.hostUserId,
                                sourceType: 'Gift',
                                starsCount: cost,
                                giftName: gift['name'] as String?,
                                giftIcon: gift['icon'] as String?,
                                giftCount: 1,
                                liveStreamId: _stream.id,
                              );
                            }
                          }

                          _giftBannerTimer?.cancel();
                          _giftBannerTimer = Timer(const Duration(milliseconds: 3500), () {
                            if (mounted) setState(() => _activeGiftBanner = null);
                          });

                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: const Color(0xFFF59E0B),
                              content: Row(
                                children: [
                                  Text(gift['icon'] as String, style: const TextStyle(fontSize: 20)),
                                  const SizedBox(width: 8),
                                  Text('Sent ${gift['name']} ($cost Stars) to ${_stream.hostName}!'),
                                ],
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: canAfford ? const Color(0xFF2B3245) : Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: canAfford ? const Color(0xFFF59E0B).withValues(alpha: 0.6) : Colors.white12,
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(gift['icon'] as String, style: const TextStyle(fontSize: 28)),
                              const SizedBox(height: 4),
                              Text(
                                gift['name'] as String,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '⭐ $cost',
                                style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Star Info Card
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
                            '100% of gift stars support the host directly and trigger instant animated badges on the live broadcast.',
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

  final List<Map<String, String>> _chatMessages = [];

  @override
  void initState() {
    super.initState();
    _stream = widget.liveStream;
    _reactionHearts = _stream.likesCount;
    _liveSubtitleText = _stream.title.isNotEmpty
        ? 'Live Stream (${_stream.speakingLanguage}): ${_stream.title}'
        : 'Live Stream Active';
    _loadLiveChats();
    _connectViewerHub();
  }

  Future<void> _connectViewerHub() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token == null || token.isEmpty) return;

    try {
      final conn = signalr.HubConnectionBuilder()
          .withUrl(
            AppConfig.hub('/hubs/calls'),
            options: signalr.HttpConnectionOptions(
              accessTokenFactory: () async => token,
            ),
          )
          .withAutomaticReconnect()
          .build();

      conn.on('LiveCommentReceived', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final id = (raw['id'] ?? raw['Id'] ?? '').toString();
          final senderId =
              (raw['senderId'] ?? raw['SenderId'] ?? raw['userId'] ?? raw['UserId'] ?? '')
                  .toString();
          final name = (raw['senderName'] ??
                  raw['SenderName'] ??
                  raw['userName'] ??
                  raw['UserName'] ??
                  'Viewer')
              .toString();
          final avatar = (raw['senderAvatar'] ??
                  raw['SenderAvatar'] ??
                  raw['userAvatar'] ??
                  raw['UserAvatar'] ??
                  '')
              .toString();
          final text = (raw['message'] ?? raw['Message'] ?? '').toString();
          if (text.isEmpty) return;
          if (id.isNotEmpty && _chatMessages.any((m) => m['id'] == id)) return;

          final appState = Provider.of<AppState>(context, listen: false);
          final myId = appState.currentUser?.userId ?? '';
          final existingLocalIdx = _chatMessages.indexWhere(
            (m) =>
                (m['id'] ?? '').startsWith('local-') &&
                m['text'] == text &&
                (senderId.isEmpty || senderId == myId || m['name'] == name),
          );
          if (existingLocalIdx >= 0) {
            setState(() {
              if (id.isNotEmpty) {
                _chatMessages[existingLocalIdx]['id'] = id;
              }
            });
            return;
          }

          setState(() {
            _chatMessages.add({
              'id': id,
              'name': name,
              'avatar': avatar,
              'text': text,
            });
          });
        }
      });

      conn.on('LiveReactionReceived', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final emoji =
              (raw['reactionType'] ?? raw['ReactionType'] ?? '❤️').toString();
          _triggerFloatingReaction(emoji, broadcast: false);
        }
      });

      conn.on('LiveCommentDeleted', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final id = (raw['commentId'] ?? raw['CommentId'] ?? '').toString();
          setState(() {
            _chatMessages.removeWhere((m) => m['id'] == id);
          });
        }
      });

      conn.on('LiveGuestJoined', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final guest = Map<String, dynamic>.from(raw);
          setState(() {
            _activeGuests.removeWhere((g) => g['guestUserId'] == guest['guestUserId']);
            _activeGuests.add(guest);
          });
          final myId = Provider.of<AppState>(context, listen: false).currentUser?.userId ?? '';
          if (myId.isNotEmpty && guest['guestUserId']?.toString() == myId) {
            _joinAsCoHostSpeaker();
          }
        }
      });

      conn.on('LiveGuestInvited', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map && mounted) {
          final streamTitle = raw['title']?.toString() ?? _stream.title;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF7C3AED),
              duration: const Duration(seconds: 8),
              content: Text('You were invited to join "$streamTitle" LIVE!'),
              action: SnackBarAction(
                label: 'Join Live TV',
                textColor: Colors.white,
                onPressed: _joinAsCoHostSpeaker,
              ),
            ),
          );
        }
      });

      conn.on('LiveGuestLeft', (args) {
        if (args == null || args.isEmpty || !mounted) return;
        final raw = args.first;
        if (raw is Map) {
          final gid = raw['guestUserId']?.toString();
          setState(() {
            _activeGuests.removeWhere((g) => g['guestUserId'] == gid);
          });
          final myId = Provider.of<AppState>(context, listen: false).currentUser?.userId ?? '';
          if (myId.isNotEmpty && gid == myId) {
            _leaveCoHostSpeaker();
          }
        }
      });

      await conn.start();
      await conn.invoke('JoinLiveStream', args: <Object>[_stream.id]);
      _viewerHub = conn;

      // Sync existing live guests from REST + join signaling listener
      final initialGuests = await _api.fetchLiveStreamGuests(
        _stream.id,
        token: token,
      );
      if (mounted && initialGuests.isNotEmpty) {
        setState(() {
          _activeGuests
            ..clear()
            ..addAll(initialGuests);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadLiveChats() async {
    final chats = await _api.fetchLiveStreamChats(_stream.id);
    if (chats.isNotEmpty && mounted) {
      setState(() {
        for (final c in chats) {
          if (!_chatMessages.any((m) => m['id'] == c.id)) {
            _chatMessages.add({
              'id': c.id,
              'name': c.senderName,
              'avatar': c.senderAvatar,
              'text': c.message,
            });
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _tvConf?.dispose();
    _coHostLocalStream?.getTracks().forEach((t) => t.stop());
    _coHostLocalStream?.dispose();
    _coHostLocalRenderer.dispose();
    final conn = _viewerHub;
    _viewerHub = null;
    if (conn != null) {
      () async {
        try {
          await conn.invoke('LeaveLiveStream', args: <Object>[_stream.id]);
          await conn.stop();
        } catch (_) {}
      }();
    }
    _giftBannerTimer?.cancel();
    _chatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final rawAv = appState.currentUser?.avatarUrl ?? '';
    final userAvatar = rawAv.contains('pravatar.cc') ? '' : rawAv;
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

          // Multi-Guest Live TV Split Screen (when co-hosts/speakers are live)
          if (_activeGuests.isNotEmpty || _isJoinedAsCoHost)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 106, 6, 145),
                child: buildTvBroadcastSplitGrid(
                  hostName: _stream.hostName,
                  hostAvatar: _stream.hostAvatar,
                  localRenderer: _isJoinedAsCoHost ? _coHostLocalRenderer : _tvConf?.rendererFor(_stream.hostUserId),
                  showLocalVideo: _isJoinedAsCoHost
                      ? (_coHostLocalStream != null)
                      : (_tvConf?.rendererFor(_stream.hostUserId)?.srcObject != null),
                  mirrorLocal: _isJoinedAsCoHost,
                  guests: _activeGuests,
                  remoteRendererLookup: (uid) => _tvConf?.rendererFor(uid),
                  myUserId: appState.currentUser?.userId,
                ),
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
                  onTap: () async {
                    final appState = Provider.of<AppState>(context, listen: false);
                    final token = appState.currentUser?.token;
                    setState(() => _isFollowing = !_isFollowing);
                    if (token != null && token.isNotEmpty && !token.startsWith('demo-') && _stream.hostUserId.isNotEmpty) {
                      await _api.toggleFollow(token, _stream.hostUserId);
                    }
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

          // 4b. Radiant Animated Gift Banner in the center of the video
          if (_activeGiftBanner != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 160,
              left: 20,
              right: 20,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                builder: (context, val, child) {
                  return Transform.scale(
                    scale: val,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFEF4444), Color(0xFF8B5CF6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                            blurRadius: 16,
                            spreadRadius: 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundImage: NetworkImage(_activeGiftBanner!['avatar'] as String),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${_activeGiftBanner!['sender']} sent ${_activeGiftBanner!['giftName']}!',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                ),
                                Text(
                                  '⭐ ${_activeGiftBanner!['stars']} Stars to ${_stream.hostName}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          Text(_activeGiftBanner!['icon'] as String, style: const TextStyle(fontSize: 32)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

          // Floating animated reactions
          ..._activeReactionParticles.map((item) {
            return _FloatingParticleAnimationWidget(
              key: ValueKey(item.id),
              item: item,
              onDismiss: () {
                if (mounted) {
                  setState(() => _activeReactionParticles.removeWhere((r) => r.id == item.id));
                }
              },
            );
          }),

          // 5. Floating Live Chat Stream (Bottom Left)
          Positioned(
            bottom: 74,
            left: 16,
            right: 70,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: SingleChildScrollView(
                reverse: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: _chatMessages.map((msg) => _buildLiveCommentBubble(msg)).toList(),
                ),
              ),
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
                          onTap: () {
                            const emojis = ['🔥', '❤️', '👏', '😂', '🎉'];
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: AppTheme.cosmicCardBg,
                              builder: (ctx) => SafeArea(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                    children: emojis
                                        .map((e) => InkWell(
                                              onTap: () {
                                                _chatController.text = '${_chatController.text}$e';
                                                Navigator.pop(ctx);
                                              },
                                              child: Text(e, style: const TextStyle(fontSize: 28)),
                                            ))
                                        .toList(),
                                  ),
                                ),
                              ),
                            );
                          },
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
                    final nextState = !_hasRequestedCoHost;
                    setState(() => _hasRequestedCoHost = nextState);
                    if (nextState && _viewerHub != null) {
                      try {
                        _viewerHub!.invoke('RequestJoinLiveStream', args: <Object>[_stream.id]);
                      } catch (_) {}
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: nextState ? const Color(0xFF7C3AED) : const Color(0xFF475569),
                        content: Text(
                          nextState
                              ? 'Co-Host request sent to ${_stream.hostName}! Live co-host will connect when approved.'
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

                // Red Heart Button with live counter
                InkWell(
                  onTap: () => _triggerFloatingReaction('❤️'),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(color: Color(0x66EF4444), blurRadius: 8),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite, color: Colors.white, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          '$_reactionHearts',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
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
    final isGift = msg['name']?.contains('Gift') == true || msg['name']?.contains('Superchat') == true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: isGift
              ? const LinearGradient(
                  colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
                )
              : null,
          color: isGift ? null : Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: isGift ? Border.all(color: const Color(0xFFFBBF24), width: 1.2) : null,
          boxShadow: isGift
              ? [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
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
                      style: TextStyle(
                        color: isGift ? Colors.white : Colors.white70,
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
    return InkWell(
      onTap: () => _triggerFloatingReaction(emoji),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(emoji, style: const TextStyle(fontSize: 16)),
        ),
      ),
    );
  }

  void _sendComment(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final appState = Provider.of<AppState>(context, listen: false);
    final localId = 'local-${DateTime.now().millisecondsSinceEpoch}';
    final rawUserAv = appState.currentUser?.avatarUrl ?? '';
    final cleanUserAv = rawUserAv.contains('pravatar.cc') ? '' : rawUserAv;
    setState(() {
      _chatMessages.add({
        'id': localId,
        'name': appState.currentUser?.displayName ?? 'You',
        'avatar': cleanUserAv,
        'text': trimmed,
      });
      _chatController.clear();
    });
    if (_viewerHub != null) {
      try {
        await _viewerHub!.invoke('SendLiveComment', args: <Object>[_stream.id, trimmed]);
      } catch (_) {}
    }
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
                onTap: () async {
                  Navigator.pop(context);
                  final appState = Provider.of<AppState>(context, listen: false);
                  final token = appState.currentUser?.token;
                  final messenger = ScaffoldMessenger.of(context);
                  if (token != null && token.isNotEmpty && !token.startsWith('demo-')) {
                    final ok = await _api.submitReport(
                      token,
                      targetType: 'LiveStream',
                      targetId: _stream.id,
                      reason: 'Inappropriate Live Stream',
                    );
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text(ok ? 'Stream reported for moderation review.' : 'Could not submit stream report.')),
                    );
                  }
                },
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
            onPressed: () async {
              Navigator.pop(context);
              setState(() {
                _selectedSubLanguage = lang;
                _showSubtitles = true;
                _liveSubtitleText = 'Translating stream captions to $lang...';
              });
              final sampleText = _chatMessages.isNotEmpty
                  ? (_chatMessages.last['text'] ?? _stream.title)
                  : _stream.title;
              final translated = await _api.translateText(
                sampleText,
                sourceLanguage: _stream.speakingLanguage,
                targetLanguage: lang,
              );
              if (mounted) {
                setState(() {
                  _liveSubtitleText = translated != null && translated.isNotEmpty
                      ? '[$lang] $translated'
                      : '[$lang] Live captions active for "${_stream.title}"';
                });
              }
            },
            child: Text(lang),
          );
        }).toList(),
      ),
    );
  }
}

class _ReactionItem {
  final int id;
  final String emoji;
  final double xOffset;
  _ReactionItem({required this.id, required this.emoji, required this.xOffset});
}

class _FloatingParticleAnimationWidget extends StatefulWidget {
  final _ReactionItem item;
  final VoidCallback onDismiss;

  const _FloatingParticleAnimationWidget({
    super.key,
    required this.item,
    required this.onDismiss,
  });

  @override
  State<_FloatingParticleAnimationWidget> createState() => _FloatingParticleAnimationWidgetState();
}

class _FloatingParticleAnimationWidgetState extends State<_FloatingParticleAnimationWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bottomAnim;
  late final Animation<double> _opacityAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _bottomAnim = Tween<double>(begin: 80, end: 380).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutQuad),
    );
    _opacityAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.5, 1.0, curve: Curves.easeIn)),
    );
    _scaleAnim = Tween<double>(begin: 0.7, end: 1.4).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.4, curve: Curves.easeOutBack)),
    );

    _controller.forward().then((_) {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Positioned(
          bottom: _bottomAnim.value,
          right: 25 + widget.item.xOffset,
          child: Opacity(
            opacity: _opacityAnim.value,
            child: Transform.scale(
              scale: _scaleAnim.value,
              child: Text(widget.item.emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
        );
      },
    );
  }
}
