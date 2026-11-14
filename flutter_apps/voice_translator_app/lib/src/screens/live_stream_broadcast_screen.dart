import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api_client.dart';
import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';

class LiveStreamBroadcastScreen extends StatefulWidget {
  final String title;
  final String? channelId;

  const LiveStreamBroadcastScreen({super.key, required this.title, this.channelId});

  @override
  State<LiveStreamBroadcastScreen> createState() => _LiveStreamBroadcastScreenState();
}

class _LiveStreamBroadcastScreenState extends State<LiveStreamBroadcastScreen> {
  final ApiClient _api = ApiClient();
  final TextEditingController _chatController = TextEditingController();
  LiveStreamModel? _liveStream;
  bool _isLive = false;
  bool _isFrontCamera = true;
  final int _viewerCount = 1420;
  int _likesCount = 380;
  int _earnedStars = 1450;
  final String _speakingLanguage = 'bn-BD';
  final List<LiveChatMessageModel> _chatMessages = [];
  LiveChatMessageModel? _pinnedComment;
  Map<String, dynamic>? _coHostGuest;
  Map<String, dynamic>? _incomingGiftBanner;
  Timer? _giftAlertTimer;
  Timer? _demoGiftTimer;

  void _triggerIncomingGift({
    required String sender,
    required String avatar,
    required String giftName,
    required String icon,
    required int stars,
  }) {
    setState(() {
      _earnedStars += stars;
      _incomingGiftBanner = {
        'sender': sender,
        'avatar': avatar,
        'giftName': giftName,
        'icon': icon,
        'stars': stars,
      };
      _chatMessages.add(LiveChatMessageModel(
        id: 'gift-${DateTime.now().millisecondsSinceEpoch}',
        senderId: 'fan-id',
        senderName: '⭐ $sender',
        senderAvatar: avatar,
        message: '🎁 Sent a $giftName $icon ($stars Stars) to you!',
        sentAt: DateTime.now(),
      ));
    });
    _giftAlertTimer?.cancel();
    _giftAlertTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _incomingGiftBanner = null);
    });
  }

  final List<Map<String, dynamic>> _pendingGuestRequests = [
    {
      'id': 'g-1',
      'name': 'Tanzim Ahmed',
      'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=200&q=80',
      'location': 'Dhaka, Bangladesh',
      'topic': 'Talk Show Discussion',
    },
    {
      'id': 'g-2',
      'name': 'Sadia Islam',
      'avatar': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
      'location': 'London, UK',
      'topic': 'Special Guest Q&A',
    },
  ];

  void _showCoHostManagerModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.groups_rounded, color: Color(0xFF38BDF8), size: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Live Talk Show & Co-Host Manager',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (_coHostGuest != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                            icon: const Icon(Icons.person_remove_rounded, size: 16),
                            label: const Text('End Co-Host'),
                            onPressed: () {
                              setState(() => _coHostGuest = null);
                              setModalState(() {});
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Co-Host removed. Back to solo broadcast.')),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12),

                  if (_coHostGuest != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF10B981)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundImage: NetworkImage(_coHostGuest!['avatar'] as String),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_coHostGuest!['name']} (Active Co-Host)',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  const Text('Connected in Dual Talk Show Mode 🎙️', style: TextStyle(color: Color(0xFF34D399), fontSize: 11)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.mic_off_rounded, color: Colors.white70),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('${_coHostGuest!['name']} microphone toggled')),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Text('Guest Join Requests (Talk Show)', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),

                  if (_pendingGuestRequests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('No pending guest requests right now.', style: TextStyle(color: Colors.white38, fontSize: 13)),
                      ),
                    )
                  else
                    ..._pendingGuestRequests.map((guest) {
                      return ListTile(
                        leading: CircleAvatar(backgroundImage: NetworkImage(guest['avatar'] as String)),
                        title: Text(guest['name'] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text('${guest['topic']} • ${guest['location']}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        trailing: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.check, color: Colors.white, size: 16),
                          label: const Text('Add Co-Host', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                          onPressed: () {
                            setState(() {
                              _coHostGuest = guest;
                              _pendingGuestRequests.remove(guest);
                              _chatMessages.add(LiveChatMessageModel(
                                id: 'talkshow-${DateTime.now().millisecondsSinceEpoch}',
                                senderId: guest['id'] as String,
                                senderName: 'SkayHigh Talk Show',
                                senderAvatar: guest['avatar'] as String,
                                message: '🎙️ ${guest['name']} joined as Co-Host for the Live Talk Show!',
                                sentAt: DateTime.now(),
                              ));
                            });
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF10B981),
                                content: Text('🎙️ ${guest['name']} is now live with you on Talk Show mode!'),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _startLive();
  }

  @override
  void dispose() {
    _demoGiftTimer?.cancel();
    _giftAlertTimer?.cancel();
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _startLive() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser?.token;
    if (token != null) {
      final stream = await _api.startLiveStream(
        token,
        title: widget.title,
        channelId: widget.channelId,
        speakingLanguage: _speakingLanguage,
      );
      if (mounted) {
        setState(() {
          _liveStream = stream;
          _isLive = true;
          _chatMessages.addAll([
            LiveChatMessageModel(
              id: 'c-1',
              senderId: 'u-1',
              senderName: 'Rafiqul Islam',
              senderAvatar: 'https://i.pravatar.cc/150?img=7',
              message: 'Assalamu Alaikum! Great to see you live!',
              sentAt: DateTime.now(),
            ),
            LiveChatMessageModel(
              id: 'c-2',
              senderId: 'u-2',
              senderName: 'Subhashish',
              senderAvatar: 'https://i.pravatar.cc/150?img=12',
              message: 'Gemini Live real-time translation sounds super crisp! 🎧',
              sentAt: DateTime.now(),
            ),
          ]);
        });

        // Live Fan Gift Simulation (Sports Car from Sadia Islam)
        _demoGiftTimer?.cancel();
        _demoGiftTimer = Timer(const Duration(seconds: 4), () {
          if (mounted && _isLive) {
            _triggerIncomingGift(
              sender: 'Sadia Islam',
              avatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=200&q=80',
              giftName: 'Sports Car',
              icon: '🏎️',
              stars: 1000,
            );
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Camera Feed Background (Solo or Dual Co-Host Talk Show Split)
            if (_coHostGuest != null)
              Positioned.fill(
                child: Column(
                  children: [
                    // Host Top Screen
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=800&q=80',
                            fit: BoxFit.cover,
                          ),
                          Container(color: Colors.black.withValues(alpha: 0.3)),
                          Positioned(
                            top: 70,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                              child: const Text('👑 Host (You)', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(height: 2, color: const Color(0xFF38BDF8)),
                    // Co-Host Bottom Screen
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
                            fit: BoxFit.cover,
                          ),
                          Container(color: Colors.black.withValues(alpha: 0.3)),
                          Positioned(
                            top: 10,
                            left: 16,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: const Color(0xFF10B981).withValues(alpha: 0.8), borderRadius: BorderRadius.circular(8)),
                              child: Text('🎙️ Co-Host: ${_coHostGuest!['name']}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Positioned.fill(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      'https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?auto=format&fit=crop&w=800&q=80',
                      fit: BoxFit.cover,
                    ),
                    Container(color: Colors.black.withValues(alpha: 0.35)),
                  ],
                ),
              ),

            // Top Header: Live Badge, Viewer Count, Speaking Lang, End Button
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.sensors, color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text(_isLive ? 'LIVE' : 'CONNECTING...', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                            const SizedBox(width: 6),
                            Text('$_viewerCount', style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '🎙 $_speakingLanguage',
                          style: const TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Colors.white, size: 14),
                            const SizedBox(width: 3),
                            Text('⭐ $_earnedStars', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    ),
                    onPressed: _showEndLiveDialog,
                    child: const Text('END LIVE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            // Incoming Live Gift Banner (Overlay)
            if (_incomingGiftBanner != null)
              Positioned(
                top: 70,
                left: 16,
                right: 16,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFF59E0B), Color(0xFFEF4444), Color(0xFF8B5CF6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundImage: NetworkImage(_incomingGiftBanner!['avatar'] as String),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '🌟 ${_incomingGiftBanner!['sender']} sent ${_incomingGiftBanner!['giftName']}!',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    '+${_incomingGiftBanner!['stars']} Stars (৳${((_incomingGiftBanner!['stars'] as int) * 1.2).toInt()})',
                                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Text(_incomingGiftBanner!['icon'] as String, style: const TextStyle(fontSize: 28)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            // Pinned Comment Notification Bar
            if (_pinnedComment != null)
              Positioned(
                top: 70,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.cosmicCardBg.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cosmicAccentPurple),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.push_pin, color: AppTheme.cosmicAccentPurple, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_pinnedComment!.senderName}: ${_pinnedComment!.message}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60, size: 14),
                        onPressed: () => setState(() => _pinnedComment = null),
                      ),
                    ],
                  ),
                ),
              ),

            // Live Chat Feed (Bottom Overlay)
            Positioned(
              bottom: 80,
              left: 16,
              right: 80,
              height: 220,
              child: ListView.builder(
                reverse: true,
                itemCount: _chatMessages.length,
                itemBuilder: (context, index) {
                  final msg = _chatMessages[_chatMessages.length - 1 - index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        CircleAvatar(radius: 12, backgroundImage: NetworkImage(msg.senderAvatar)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: '${msg.senderName}: ', style: const TextStyle(color: AppTheme.cosmicAccentCyan, fontWeight: FontWeight.bold, fontSize: 12)),
                                TextSpan(text: msg.message, style: const TextStyle(color: Colors.white, fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Floating Floating Reaction Column (Right)
            Positioned(
              bottom: 80,
              right: 16,
              child: Column(
                children: [
                  _buildReactionIcon('❤️', () => setState(() => _likesCount += 5)),
                  const SizedBox(height: 10),
                  _buildReactionIcon('🔥', () => setState(() => _likesCount += 10)),
                  const SizedBox(height: 10),
                  _buildReactionIcon('👏', () => setState(() => _likesCount += 2)),
                  const SizedBox(height: 10),
                  Text('$_likesCount', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ),

            // Bottom Broadcaster Controls: Chat Input, Mute, Flip Camera, Settings
            Positioned(
              bottom: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatController,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Chat with your viewers...',
                        hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                        filled: true,
                        fillColor: Colors.black.withValues(alpha: 0.6),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send, color: AppTheme.cosmicAccentPurple),
                    onPressed: () {
                      if (_chatController.text.trim().isNotEmpty) {
                        setState(() {
                          _chatMessages.add(LiveChatMessageModel(
                            id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
                            senderId: 'host-id',
                            senderName: 'Host (You)',
                            senderAvatar: 'https://i.pravatar.cc/150?img=3',
                            message: _chatController.text.trim(),
                            sentAt: DateTime.now(),
                          ));
                          _chatController.clear();
                        });
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Flip Camera',
                    icon: Icon(_isFrontCamera ? Icons.camera_front : Icons.camera_rear, color: Colors.white70),
                    onPressed: () {
                      setState(() => _isFrontCamera = !_isFrontCamera);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(_isFrontCamera ? 'Switched to front camera' : 'Switched to rear camera'),
                          duration: const Duration(milliseconds: 800),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Talk Show & Co-Host',
                    icon: Stack(
                      children: [
                        const Icon(Icons.groups_rounded, color: Color(0xFF38BDF8), size: 24),
                        if (_pendingGuestRequests.isNotEmpty)
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                            ),
                          ),
                      ],
                    ),
                    onPressed: _showCoHostManagerModal,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReactionIcon(String emoji, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 20)),
      ),
    );
  }

  void _showEndLiveDialog() {
    bool publishReplay = true;
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.cosmicCardBg,
              title: const Text('End Live Broadcast?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Are you sure you want to end this live stream broadcast?', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: const Text('Save & Publish Replay as Full Video', style: TextStyle(color: Colors.white, fontSize: 13)),
                    value: publishReplay,
                    activeColor: AppTheme.cosmicAccentPurple,
                    onChanged: (val) => setDialogState(() => publishReplay = val ?? true),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CANCEL', style: TextStyle(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  onPressed: () async {
                    final appState = Provider.of<AppState>(context, listen: false);
                    final token = appState.currentUser?.token;
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);
                    navigator.pop();
                    if (token != null && _liveStream != null) {
                      await _api.endLiveStream(token, _liveStream!.id, publishAsFullVideo: publishReplay);
                    }
                    if (mounted) {
                      navigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Live broadcast ended and replay saved!')),
                      );
                    }
                  },
                  child: const Text('END & SAVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
