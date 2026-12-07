import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signalr_netcore/signalr_client.dart' as signalr;

import '../app_state.dart';
import '../config.dart';
import '../models.dart';
import '../services/global_countries_data.dart';
import '../services/offline_messaging_queue.dart';
import '../services/platform_audio_bridge.dart';
import '../services/realtime_voice_changer_service.dart';
import '../theme/app_theme.dart';
import 'call_screen.dart';
import 'user_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.remoteUser, this.onStartCall});

  final AppUser remoteUser;
  final Function(AppUser remoteUser, bool isVideo)? onStartCall;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final textController = TextEditingController();
  final scrollController = ScrollController();
  final messages = <ChatMessage>[];
  final messageIds = <String>{};

  signalr.HubConnection? hub;
  var loading = true;
  var sending = false;
  bool _isChatLocked = false;

  Future<void> _loadChatLockState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('skayhigh_locked_chats') ?? [];
      if (mounted) {
        setState(() => _isChatLocked = list.contains(widget.remoteUser.id));
      }
    } catch (_) {}
  }

  Future<void> _toggleChatLockDirectly() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('skayhigh_locked_chats') ?? [];
      final id = widget.remoteUser.id;
      final set = list.toSet();
      if (!mounted) return;
      if (set.contains(id)) {
        set.remove(id);
        setState(() => _isChatLocked = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🔓 Chat with ${widget.remoteUser.displayName} unlocked.')),
        );
      } else {
        set.add(id);
        setState(() => _isChatLocked = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF10B981),
            content: Text('🔒 Chat with ${widget.remoteUser.displayName} locked in Locked Chats folder.'),
          ),
        );
      }
      await prefs.setStringList('skayhigh_locked_chats', set.toList());
    } catch (_) {}
  }

  void _startFullScreenCall(bool isVideo) {
    PlatformAudioBridge.resumeWebAudio();
    if (widget.onStartCall != null) {
      widget.onStartCall!(widget.remoteUser, isVideo);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CallScreen.outgoing(
          remoteUser: widget.remoteUser,
          isVideo: isVideo,
        ),
      ),
    );
  }

  void _showChatOptionsMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF6366F1)),
                title: const Text('Lock Chat (WhatsApp Style)'),
                subtitle: const Text('Protect this conversation with PIN / Fingerprint lock'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    final prefs = await SharedPreferences.getInstance();
                    final list = prefs.getStringList('skayhigh_locked_chats') ?? [];
                    final id = widget.remoteUser.id;
                    final set = list.toSet();
                    if (!mounted) return;
                    if (set.contains(id)) {
                      set.remove(id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('🔓 Chat with ${widget.remoteUser.displayName} unlocked.')),
                      );
                    } else {
                      set.add(id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: const Color(0xFF10B981),
                          content: Text('🔒 Chat with ${widget.remoteUser.displayName} locked and hidden in Locked Chats folder.'),
                        ),
                      );
                    }
                    await prefs.setStringList('skayhigh_locked_chats', set.toList());
                  } catch (_) {}
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_outline, color: Color(0xFF6366F1)),
                title: const Text('View Profile'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: widget.remoteUser.id),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined, color: Colors.amber),
                title: const Text('Clear Chat History'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    messages.clear();
                    messageIds.clear();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Chat history cleared')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.block_outlined, color: Colors.redAccent),
                title: const Text('Block User'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final appState = context.read<AppState>();
                  final token = appState.currentUser?.token;
                  Navigator.pop(ctx);
                  if (token == null || token.isEmpty || token.startsWith('demo-')) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Please sign in to block users.')),
                    );
                    return;
                  }
                  final ok = await appState.api.toggleBlockUser(token, widget.remoteUser.id);
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      backgroundColor: ok ? Colors.redAccent : Colors.orange,
                      content: Text(
                        ok
                            ? '${widget.remoteUser.displayName} has been blocked'
                            : 'Could not update block status. Please try again.',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickEmojiPicker() {
    final emojis = ['👍', '❤️', '😊', '🔥', '🎉', '🙏', '😂', '👏', '🚀', '💯', '✨', '👋'];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quick Reactions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: emojis.map((emoji) {
                  return InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      textController.text += emoji;
                      textController.selection = TextSelection.fromPosition(
                        TextPosition(offset: textController.text.length),
                      );
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
  String? error;

  bool _isRemoteTyping = false;
  Timer? _typingTimer;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    textController.addListener(_onTextChanged);
    unawaited(_loadChatLockState());
    unawaited(_connectAndLoad());
  }

  @override
  void dispose() {
    textController.removeListener(_onTextChanged);
    textController.dispose();
    scrollController.dispose();
    _typingTimer?.cancel();
    _typingDebounce?.cancel();
    hub?.stop();
    super.dispose();
  }

  void _onTextChanged() {
    if (hub == null || widget.remoteUser.id.startsWith('phone-')) return;
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(milliseconds: 300), () {
      final isTyping = textController.text.trim().isNotEmpty;
      final activeHub = hub;
      if (activeHub == null) return;
      unawaited(
        activeHub
            .invoke('SendTypingIndicator', args: [widget.remoteUser.id, isTyping])
            .catchError((_) => null),
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AppState>().currentUser;
    if (currentUser == null) {
      return Scaffold(
        backgroundColor: AppTheme.signalBackground,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back, color: AppTheme.signalTextPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(widget.remoteUser.displayName),
        ),
        body: const Center(
          child: Text('Please log in to chat.', style: TextStyle(color: Colors.black54)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.signalBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, color: AppTheme.signalTextPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.purpleAccent,
              child: Text(
                widget.remoteUser.displayName.isNotEmpty ? widget.remoteUser.displayName[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.remoteUser.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.signalTextPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Online',
                    style: TextStyle(color: AppTheme.onlineGreen, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _isChatLocked ? 'Unlock Chat' : 'Lock Chat (WhatsApp Style)',
            icon: Icon(
              _isChatLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
              color: _isChatLocked ? const Color(0xFF6366F1) : AppTheme.signalTextPrimary,
              size: 20,
            ),
            onPressed: _toggleChatLockDirectly,
          ),
          IconButton(
            tooltip: 'Full-Screen Voice Call',
            icon: const Icon(Icons.phone_outlined, color: AppTheme.signalTextPrimary),
            onPressed: () => _startFullScreenCall(false),
          ),
          IconButton(
            tooltip: 'Full-Screen Video Call',
            icon: const Icon(Icons.videocam_outlined, color: AppTheme.signalTextPrimary),
            onPressed: () => _startFullScreenCall(true),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: AppTheme.signalTextPrimary),
            onPressed: _showChatOptionsMenu,
          ),
        ],
      ),
      body: Column(
        children: [
          // Encrypted Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6),
            color: const Color(0xFFEEF2FF),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 12, color: Color(0xFF6366F1)),
                SizedBox(width: 4),
                Text(
                  'Messages are end-to-end encrypted',
                  style: TextStyle(color: Color(0xFF6366F1), fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),

          if (error != null)
            Material(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                dense: true,
                title: Text(error!),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => error = null),
                ),
              ),
            ),

          // Message List
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final mine = message.senderUserId == currentUser.userId;
                          return _buildMessageBubble(message, mine);
                        },
                      ),
          ),

          // Typing Indicator Bar
          if (_isRemoteTyping)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              color: Colors.white,
              child: Row(
                children: [
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6366F1)),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.remoteUser.displayName} is typing...',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6366F1), fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),

          // Input Bar
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Color(0xFF6366F1), size: 28),
                    onPressed: _showAttachmentDrawer,
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: textController,
                        minLines: 1,
                        maxLines: 4,
                        style: const TextStyle(fontSize: 14, color: AppTheme.signalTextPrimary),
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: TextStyle(color: Colors.black38, fontSize: 13),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.sentiment_satisfied_alt, color: AppTheme.signalTextSecondary),
                    onPressed: _showQuickEmojiPicker,
                  ),
                  // Dedicated Voice Note Mic Button with 193-Country Voice Changer
                  GestureDetector(
                    onTap: () {
                      _sendMediaMessage('Audio', text: 'Voice Note (0:18)', voiceDurationSeconds: 18);
                    },
                    onLongPress: _openVoiceChangerSheet,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      child: Icon(Icons.mic_rounded, color: Color(0xFF6366F1), size: 24),
                    ),
                  ),
                  const SizedBox(width: 2),
                  // Dedicated Permanent Send Button
                  Semantics(
                    button: true,
                    label: 'Send',
                    child: GestureDetector(
                      onTap: sending ? null : _send,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F52BA), Color(0xFF1E60F4)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1E60F4).withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.purple.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline, color: Color(0xFF6366F1), size: 32),
          ),
          const SizedBox(height: 12),
          Text(
            'Say Hello to ${widget.remoteUser.displayName.isNotEmpty ? widget.remoteUser.displayName : 'Friend'}! 👋',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text('Start typing or initiate a real-time translated call.', style: TextStyle(color: Colors.black45, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool mine) {
    final isAudio = message.messageType.toLowerCase() == 'audio';
    final isVideo = message.messageType.toLowerCase() == 'video';
    final isPhoto = message.messageType.toLowerCase() == 'photo' ||
        (message.mediaUrl != null && !isVideo && !isAudio);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!mine) ...[
            const CircleAvatar(
              radius: 14,
              backgroundImage: NetworkImage('https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=150&q=80'),
            ),
            const SizedBox(width: 8),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.78,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: mine ? AppTheme.purpleGradient : null,
                color: mine ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: mine ? const Radius.circular(16) : Radius.zero,
                  bottomRight: mine ? Radius.zero : const Radius.circular(16),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isPhoto) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        message.mediaUrl ?? 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 120,
                          color: Colors.black12,
                          child: const Center(child: Icon(Icons.image, color: Colors.grey)),
                        ),
                      ),
                    ),
                    if (message.message.isNotEmpty) const SizedBox(height: 6),
                  ] else if (isAudio) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: mine ? Colors.white24 : AppTheme.cosmicAccentPurple.withValues(alpha: 0.2),
                          child: Icon(Icons.play_arrow_rounded, color: mine ? Colors.white : AppTheme.cosmicAccentPurple, size: 20),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 16,
                                decoration: BoxDecoration(color: mine ? Colors.white30 : Colors.black12, borderRadius: BorderRadius.circular(4)),
                                child: Row(
                                  children: List.generate(
                                    16,
                                    (i) => Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        height: (i % 3 + 1) * 4.0,
                                        color: mine ? Colors.white : AppTheme.cosmicAccentPurple,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                message.voiceDurationSeconds != null ? '0:${message.voiceDurationSeconds.toString().padLeft(2, '0')}' : '0:18',
                                style: TextStyle(color: mine ? Colors.white70 : Colors.black54, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else if (isVideo) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.network(
                            message.mediaUrl ?? 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                          const CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],

                  if (message.message.isNotEmpty) ...[
                    Text(
                      message.message,
                      style: TextStyle(
                        color: mine ? Colors.white : AppTheme.signalTextPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ],

              if (message.translatedMessage != null && message.translatedMessage!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: mine ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.g_translate_rounded, size: 12, color: mine ? Colors.white70 : AppTheme.cosmicAccentPurple),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          message.translatedMessage!,
                          style: TextStyle(color: mine ? Colors.white70 : Colors.black87, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(message.createdAt),
                    style: TextStyle(
                      color: mine ? Colors.white70 : AppTheme.signalTextSecondary,
                      fontSize: 10,
                    ),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    _buildDeliveryStatusIcon(message.deliveryStatus),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  ),
);
}

  Widget _buildDeliveryStatusIcon(String status) {
    final s = status.toLowerCase();
    if (s == 'read' || s == 'seen') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Builder(builder: (_) {
            final av = (widget.remoteUser.avatarUrl ?? '').trim();
            final validAv = av.isNotEmpty && !av.contains('pravatar.cc');
            final initChar = widget.remoteUser.displayName.trim().isNotEmpty ? widget.remoteUser.displayName.trim()[0].toUpperCase() : 'U';
            return Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0EA5E9),
                border: Border.all(color: Colors.white, width: 1.2),
                image: validAv
                    ? DecorationImage(
                        image: NetworkImage(av),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: validAv
                  ? null
                  : Center(
                      child: Text(
                        initChar,
                        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
            );
          }),
          const SizedBox(width: 3),
          const Text(
            'Seen',
            style: TextStyle(color: Colors.cyanAccent, fontSize: 9, fontWeight: FontWeight.bold),
          ),
        ],
      );
    } else if (s == 'delivered') {
      return const Icon(Icons.done_all_rounded, color: Colors.white70, size: 14);
    } else if (s == 'pending') {
      return const Icon(Icons.schedule_rounded, color: Colors.white60, size: 12);
    } else {
      return const Icon(Icons.check_rounded, color: Colors.white70, size: 14);
    }
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }


  void _showAttachmentDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
                childAspectRatio: 0.80,
                children: [
                  _buildDrawerItem(
                    Icons.image_outlined,
                    'Photo',
                    const Color(0xFF10B981),
                    onTap: () {
                      Navigator.pop(context);
                      _sendMediaMessage(
                        'Photo',
                        mediaUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=800&q=80',
                      );
                    },
                  ),
                  _buildDrawerItem(
                    Icons.videocam_outlined,
                    'Video',
                    const Color(0xFFEF4444),
                    onTap: () {
                      Navigator.pop(context);
                      _sendMediaMessage(
                        'Video',
                        text: '📹 Check out this travel video clip!',
                        mediaUrl: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80',
                      );
                    },
                  ),
                  _buildDrawerItem(
                    Icons.graphic_eq,
                    'Audio',
                    const Color(0xFF8B5CF6),
                    onTap: () {
                      Navigator.pop(context);
                      _sendMediaMessage('Audio', text: '🎵 Audio Voice Note (Recorded live)');
                    },
                  ),
                  _buildDrawerItem(Icons.insert_drive_file_outlined, 'File', const Color(0xFF3B82F6)),
                  _buildDrawerItem(Icons.person_outline, 'Contact', const Color(0xFF3B82F6)),
                  _buildDrawerItem(Icons.location_on_outlined, 'Location', const Color(0xFF10B981)),
                  _buildDrawerItem(Icons.navigation_outlined, 'Live Location', const Color(0xFFF59E0B)),
                  _buildDrawerItem(Icons.poll_outlined, 'Poll', const Color(0xFF3B82F6)),
                  _buildDrawerItem(Icons.calendar_today_outlined, 'Event', const Color(0xFFEF4444)),
                  _buildDrawerItem(
                    Icons.mic_outlined,
                    'Voice Message',
                    const Color(0xFF8B5CF6),
                    onTap: () {
                      Navigator.pop(context);
                      _sendMediaMessage('Audio', text: 'Voice Note (0:18)', voiceDurationSeconds: 18);
                    },
                  ),
                  _buildDrawerItem(
                    Icons.record_voice_over_outlined,
                    'Voice Changer',
                    const Color(0xFF8B5CF6),
                    isNew: true,
                    onTap: () {
                      Navigator.pop(context);
                      _openVoiceChangerSheet();
                    },
                  ),
                  _buildDrawerItem(Icons.auto_awesome_outlined, 'AI Assistant', const Color(0xFF8B5CF6), isNew: true),
                ],
              ),
              const SizedBox(height: 16),
              // Pagination dots matching Screen 9 (● ○ ○)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF6366F1),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFCBD5E1),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFCBD5E1),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawerItem(IconData icon, String label, Color color, {bool isNew = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppTheme.signalTextPrimary),
              ),
            ],
          ),
          if (isNew)
            Positioned(
              top: 0,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFF6366F1), borderRadius: BorderRadius.circular(6)),
                child: const Text('New', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }


  void _openVoiceChangerSheet() {
    String selectedEffect = 'Robotic AI';
    CountryInfo selectedCountry = GlobalCountriesData.allCountries.firstWhere(
      (c) => c.code == 'BD',
      orElse: () => GlobalCountriesData.allCountries.first,
    );
    String countrySearch = '';

    final effects = [
      {'name': 'Robotic AI', 'icon': Icons.smart_toy_outlined, 'desc': 'Future Synth Pitch'},
      {'name': 'Chipmunk', 'icon': Icons.graphic_eq, 'desc': 'High Pitch Fast Tone'},
      {'name': 'Deep Studio', 'icon': Icons.mic_external_on_outlined, 'desc': 'Radio DJ Bass Boost'},
      {'name': 'Melodic Sweet', 'icon': Icons.music_note_outlined, 'desc': 'Soft Harmonized Vocal'},
      {'name': 'Broadcast Radio', 'icon': Icons.podcasts_outlined, 'desc': 'Crisp Vintage Filter'},
      {'name': 'Galaxy Echo', 'icon': Icons.spatial_audio_off_outlined, 'desc': 'Cosmic Reverb Echo'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E232F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final filteredCountries = GlobalCountriesData.allCountries.where((c) {
              final q = countrySearch.toLowerCase();
              return c.name.toLowerCase().contains(q) ||
                  c.code.toLowerCase().contains(q) ||
                  c.dialCode.toLowerCase().contains(q) ||
                  c.region.toLowerCase().contains(q) ||
                  c.defaultLanguageCode.toLowerCase().contains(q);
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.record_voice_over, color: Color(0xFF8B5CF6), size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Voice Changer & Country Accent',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Voice Pitch Effects & 193 Global Countries 🌍',
                              style: TextStyle(color: Colors.white54, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white60),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 1. Voice Pitch Effects
                  const Text(
                    '1. Select Voice Pitch Effect:',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 64,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: effects.length,
                      itemBuilder: (_, i) {
                        final eff = effects[i];
                        final isSel = selectedEffect == eff['name'];
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedEffect = eff['name'] as String),
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel ? const Color(0xFF8B5CF6) : const Color(0xFF2B3245),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: isSel ? Colors.white : Colors.white12),
                            ),
                            child: Row(
                              children: [
                                Icon(eff['icon'] as IconData, color: Colors.white, size: 18),
                                const SizedBox(width: 6),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      eff['name'] as String,
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      eff['desc'] as String,
                                      style: TextStyle(color: isSel ? Colors.white70 : Colors.white38, fontSize: 9),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 16),
                  // 2. Country & Regional Accent Selection (ALL 193 Countries)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          '2. Country Accent (All 193 Countries):',
                          style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF10B981), width: 0.8),
                        ),
                        child: Text(
                          '${GlobalCountriesData.allCountries.length} Countries',
                          style: const TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Search Countries Box
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B3245),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        icon: Icon(Icons.search, color: Colors.white54, size: 18),
                        hintText: 'Search 193 countries (e.g. Bangladesh, UK, USA, Saudi, Japan)...',
                        hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
                        border: InputBorder.none,
                      ),
                      onChanged: (val) {
                        setModalState(() {
                          countrySearch = val.trim();
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Countries List
                  Expanded(
                    child: ListView.separated(
                      itemCount: filteredCountries.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                      itemBuilder: (_, idx) {
                        final country = filteredCountries[idx];
                        final isSel = selectedCountry.code == country.code;
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          leading: Text(country.flag, style: const TextStyle(fontSize: 22)),
                          title: Text(
                            country.name,
                            style: TextStyle(
                              color: isSel ? const Color(0xFF8B5CF6) : Colors.white,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            '${country.region} • Dial ${country.dialCode} • Lang: ${country.defaultLanguageCode}',
                            style: const TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                          trailing: isSel
                              ? const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20)
                              : null,
                          onTap: () {
                            setModalState(() => selectedCountry = country);
                          },
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 10),
                  // Bottom Actions: Listen Preview & Send Voice Note
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF8B5CF6)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.volume_up, color: Color(0xFF8B5CF6), size: 18),
                          label: const Text('Test Sample', style: TextStyle(fontSize: 12)),
                          onPressed: () async {
                            final presetMap = {
                              'Robotic AI': 'robotic_ai',
                              'Chipmunk': 'bright_high',
                              'Deep Studio': 'deep_studio',
                              'Melodic Sweet': 'warm_clear',
                              'Broadcast Radio': 'broadcast_pro',
                              'Galaxy Echo': 'galaxy_echo',
                            };
                            final preset = RealtimeVoiceChangerService.byId(
                              presetMap[selectedEffect],
                            );
                            final previewWav =
                                RealtimeVoiceChangerService.generateSampleVoiceWave(
                              durationMs: 750,
                              preset: preset,
                            );
                            if (!kIsWeb) {
                              final player = AudioPlayer();
                              try {
                                await player.setPlaybackRate(
                                    preset.playbackRate.clamp(0.5, 2.0));
                                await player.play(BytesSource(previewWav));
                              } catch (_) {}
                            }
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF8B5CF6),
                                content: Text('🔊 Playing sample voice in ${selectedCountry.flag} ${selectedCountry.name} with "$selectedEffect"...'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B5CF6),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 4,
                          ),
                          icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                          label: Text(
                            'Send ${selectedCountry.flag} Voice',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          onPressed: () {
                            Navigator.pop(modalCtx);
                            _sendMediaMessage(
                              'Audio',
                              text: '🎙️ Voice Note [${selectedCountry.flag} ${selectedCountry.name} (${selectedCountry.dialCode}) • $selectedEffect] (0:18)',
                              voiceDurationSeconds: 18,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: const Color(0xFF10B981),
                                content: Text('✅ ${selectedCountry.flag} ${selectedCountry.name} ($selectedEffect) voice note sent!'),
                              ),
                            );
                          },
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
    );
  }

  String? get _remotePhone {
    final p = (widget.remoteUser.phoneNumber ?? '').trim();
    if (p.isNotEmpty) return p;
    if (widget.remoteUser.id.startsWith('phone-')) {
      return widget.remoteUser.displayName.trim();
    }
    return null;
  }

  Future<void> _connectAndLoad() async {
    try {
      final user = context.read<AppState>().currentUser;
      if (user == null) {
        if (mounted) setState(() => loading = false);
        return;
      }
      final cached = await OfflineMessagingQueue.instance.getCachedMessagesForPeer(widget.remoteUser.id);
      if (cached.isNotEmpty && mounted) {
        setState(() {
          messages
            ..clear()
            ..addAll(cached);
          messageIds
            ..clear()
            ..addAll(cached.map((x) => x.id));
          loading = false;
        });
      }
      final token = user.token;
      final connection = signalr.HubConnectionBuilder()
          .withUrl(
            AppConfig.hub('/hubs/calls'),
            options: signalr.HttpConnectionOptions(
              accessTokenFactory: () async => token,
              transport: signalr.HttpTransportType.WebSockets,
              skipNegotiation: true,
            ),
          )
          .withAutomaticReconnect()
          .build();

      connection.on('ChatMessageReceived', (args) {
        final message = _messageFromArgs(args);
        if (message == null || !_belongsToConversation(message)) return;
        _addMessage(message);

        // Acknowledge read receipt if we are the recipient
        final currentUserId = context.read<AppState>().currentUser?.userId;
        if (message.recipientUserId == currentUserId && hub != null) {
          unawaited(hub!.invoke('MarkMessageRead', args: [message.id]).catchError((_) => null));
        }
      });

      connection.on('UserTyping', (args) {
        final data = args?.firstOrNull;
        if (data is Map) {
          final senderId = data['senderUserId']?.toString();
          final isTyping = data['isTyping'] == true;
          if (senderId == widget.remoteUser.id && mounted) {
            setState(() => _isRemoteTyping = isTyping);
            if (isTyping) {
              _typingTimer?.cancel();
              _typingTimer = Timer(const Duration(seconds: 3), () {
                if (mounted) setState(() => _isRemoteTyping = false);
              });
            }
          }
        }
      });

      connection.on('MessageDelivered', (args) {
        final data = args?.firstOrNull;
        if (data is Map) {
          final msgId = data['messageId']?.toString();
          if (msgId != null && mounted) {
            setState(() {
              final idx = messages.indexWhere((m) => m.id == msgId);
              if (idx != -1 && messages[idx].deliveryStatus != 'Read') {
                messages[idx].deliveryStatus = 'Delivered';
              }
            });
          }
        }
      });

      connection.on('MessageRead', (args) {
        final data = args?.firstOrNull;
        if (data is Map) {
          final msgId = data['messageId']?.toString();
          if (msgId != null && mounted) {
            setState(() {
              final idx = messages.indexWhere((m) => m.id == msgId);
              if (idx != -1) {
                messages[idx].deliveryStatus = 'Read';
              }
            });
          }
        }
      });

      if (!mounted) return;
      final apiClient = context.read<AppState>().api;
      hub = connection;
      await connection.start();

      await OfflineMessagingQueue.instance.syncPending(
        apiClient,
        user.token,
      );

      final List<ChatMessage> loaded;
      if (widget.remoteUser.id.startsWith('phone-') && _remotePhone != null) {
        loaded = await apiClient.fetchChatByPhone(user.token, _remotePhone!);
      } else {
        final result = await connection.invoke(
          'GetChatHistory',
          args: [widget.remoteUser.id],
        );
        loaded = _messagesFromResult(result);
      }
      final pending = OfflineMessagingQueue.instance.getPendingMessagesForPeer(widget.remoteUser.id);
      final combined = <ChatMessage>[...loaded];
      final seenIds = loaded.map((x) => x.id).toSet();
      for (final p in pending) {
        if (seenIds.add(p.id)) combined.add(p);
      }
      combined.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      await OfflineMessagingQueue.instance.cacheConversation(widget.remoteUser.id, combined);

      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..addAll(combined);
        messageIds
          ..clear()
          ..addAll(combined.map((x) => x.id));
        error = null;
        loading = false;
      });
      _scrollToBottom();
    } catch (e) {
      final cached = await OfflineMessagingQueue.instance.getCachedMessagesForPeer(widget.remoteUser.id);
      if (!mounted) return;
      setState(() {
        if (messages.isEmpty && cached.isNotEmpty) {
          messages.addAll(cached);
          messageIds.addAll(cached.map((x) => x.id));
        }
        loading = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _send() async {
    final text = textController.text.trim();
    if (text.isEmpty) {
      // Messenger Like / Thumbs Up default send action
      await _sendMediaMessage('Text', text: '👍');
      return;
    }
    await _sendMediaMessage('Text', text: text);
  }

  Future<void> _sendMediaMessage(String messageType, {String? text, String? mediaUrl, int? voiceDurationSeconds}) async {
    final clientMessageId = OfflineMessagingQueue.generateClientMessageId();
    final user = context.read<AppState>().currentUser;
    if (user == null) return;
    final currentUserId = user.userId;

    final optimisticMsg = ChatMessage(
      id: clientMessageId,
      senderUserId: currentUserId,
      recipientUserId: widget.remoteUser.id,
      message: text ?? (messageType == 'Audio' ? '🎵 Audio Voice Note' : '📹 Video Attachment'),
      messageType: messageType,
      mediaUrl: mediaUrl,
      createdAt: DateTime.now(),
      clientMessageId: clientMessageId,
      deliveryStatus: 'Pending',
      voiceDurationSeconds: voiceDurationSeconds,
    );

    _addMessage(optimisticMsg);
    if (textController.text.isNotEmpty) textController.clear();

    final isPhone = widget.remoteUser.id.startsWith('phone-') && _remotePhone != null;

    if (hub == null && !isPhone) {
      OfflineMessagingQueue.instance.enqueueMessage(
        clientMessageId: clientMessageId,
        senderUserId: currentUserId,
        recipientUserId: widget.remoteUser.id,
        message: optimisticMsg.message,
        messageType: messageType,
        mediaUrl: mediaUrl,
        voiceDurationSeconds: voiceDurationSeconds,
      );
      unawaited(OfflineMessagingQueue.instance.cacheConversation(widget.remoteUser.id, messages));
      return;
    }

    setState(() => sending = true);
    try {
      final ChatMessage? serverMsg;
      if (isPhone) {
        serverMsg = await context.read<AppState>().api.sendDirectChatMessage(
              user.token,
              recipientPhone: _remotePhone,
              message: optimisticMsg.message,
              messageType: messageType,
              mediaUrl: mediaUrl,
              clientMessageId: clientMessageId,
            );
        if (serverMsg == null) {
          throw Exception('Queued offline for phone delivery');
        }
      } else {
        final result = await hub!.invoke(
          'SendChatMessage',
          args: [
            {
              'recipientUserId': widget.remoteUser.id,
              'message': optimisticMsg.message,
              'messageType': messageType,
              'mediaUrl': mediaUrl,
              'clientMessageId': clientMessageId,
              'voiceDurationSeconds': voiceDurationSeconds,
            },
          ],
        );
        serverMsg = _messageFromValue(result);
      }
      if (serverMsg != null && mounted) {
        await OfflineMessagingQueue.instance.markSent(clientMessageId);
        setState(() {
          final idx = messages.indexWhere((m) => m.clientMessageId == clientMessageId);
          if (idx != -1) {
            messages[idx] = serverMsg!;
          }
        });
        unawaited(OfflineMessagingQueue.instance.cacheConversation(widget.remoteUser.id, messages));
      }
    } catch (e) {
      OfflineMessagingQueue.instance.enqueueMessage(
        clientMessageId: clientMessageId,
        senderUserId: currentUserId,
        recipientUserId: isPhone ? null : widget.remoteUser.id,
        recipientPhone: isPhone ? _remotePhone : null,
        message: optimisticMsg.message,
        messageType: messageType,
        mediaUrl: mediaUrl,
        voiceDurationSeconds: voiceDurationSeconds,
      );
      unawaited(OfflineMessagingQueue.instance.cacheConversation(widget.remoteUser.id, messages));
      if (mounted) setState(() => error = 'Queued offline — will auto-send when online');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }



  void _addMessage(ChatMessage message) {
    if (!messageIds.add(message.id)) return;
    if (!mounted) return;
    setState(() {
      messages.add(message);
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    });
    _scrollToBottom();
  }

  bool _belongsToConversation(ChatMessage message) {
    final currentUserId = context.read<AppState>().currentUser?.userId ?? '';
    if (currentUserId.isEmpty) return false;
    final remoteUserId = widget.remoteUser.id;
    if (remoteUserId.startsWith('phone-') && _remotePhone != null) {
      final normalizedTarget = _remotePhone!.replaceAll(RegExp(r'\D'), '');
      final msgPhone = (message.recipientPhone ?? '').replaceAll(RegExp(r'\D'), '');
      return message.senderUserId == currentUserId &&
          normalizedTarget.isNotEmpty &&
          msgPhone == normalizedTarget;
    }
    return (message.senderUserId == currentUserId && message.recipientUserId == remoteUserId) ||
        (message.senderUserId == remoteUserId && message.recipientUserId == currentUserId);
  }

  ChatMessage? _messageFromArgs(List<Object?>? args) => _messageFromValue(args?.firstOrNull);

  ChatMessage? _messageFromValue(Object? value) {
    if (value is Map) {
      return ChatMessage.fromMap(Map<Object?, Object?>.from(value));
    }
    return null;
  }

  List<ChatMessage> _messagesFromResult(Object? value) {
    if (value is! Iterable) return [];
    return value
        .whereType<Map>()
        .map((x) => ChatMessage.fromMap(Map<Object?, Object?>.from(x)))
        .where(_belongsToConversation)
        .toList();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }
}
