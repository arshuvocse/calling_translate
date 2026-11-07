import 'package:flutter/material.dart';

import '../../models/mesh_models.dart';
import '../../services/mesh_network_manager.dart';

class MeshConversationScreen extends StatefulWidget {
  final String conversationId;
  final String title;
  final String peerDistance;

  const MeshConversationScreen({
    super.key,
    required this.conversationId,
    required this.title,
    this.peerDistance = '12m away • Offline',
  });

  @override
  State<MeshConversationScreen> createState() => _MeshConversationScreenState();
}

class _MeshConversationScreenState extends State<MeshConversationScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    MeshNetworkManager.instance.sendMessage(widget.conversationId, text);
    _textController.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text('MeshConnect Attachments (Offline)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.location_on, color: Color(0xFFEF4444)),
                title: const Text('Send Location Coordinates'),
                subtitle: const Text('23.8103° N, 90.4125° E (Dhaka Core)'),
                onTap: () {
                  Navigator.pop(ctx);
                  _textController.text = '📍 Location: 23.8103° N, 90.4125° E';
                  _sendMessage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.contact_phone, color: Color(0xFF1E60F4)),
                title: const Text('Send Mesh Node Card'),
                subtitle: const Text('Share Node ID'),
                onTap: () {
                  Navigator.pop(ctx);
                  _textController.text = '📇 Mesh ID: ${MeshNetworkManager.instance.myUserId}';
                  _sendMessage();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final manager = MeshNetworkManager.instance;
    final messages = manager.getMessagesFor(widget.conversationId);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE2E8F0),
              child: Text(
                widget.title.isNotEmpty ? widget.title.substring(0, 1) : 'U',
                style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.peerDistance,
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Security Alert Banner matching Screen #6 in user mockup
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7), // Light amber/yellow
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock, color: Color(0xFFD97706), size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'End to End Encrypted',
                        style: TextStyle(
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        'This chat is end-to-end encrypted',
                        style: TextStyle(color: Color(0xFFB45309), fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Date Separator Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Today',
              style: TextStyle(color: Color(0xFF475569), fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),

          // Messages View
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: messages.isNotEmpty ? messages.length : _fallbackMessages.length,
              itemBuilder: (ctx, idx) {
                final m = messages.isNotEmpty ? messages[idx] : _fallbackMessages[idx];
                return _buildMessageBubble(m);
              },
            ),
          ),

          // Bottom Input Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 13),
                              decoration: const InputDecoration(
                                hintText: 'Type a message...',
                                hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _sendMessage(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.attach_file, color: Color(0xFF64748B), size: 20),
                            onPressed: _showAttachmentOptions,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFF1E60F4),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.mic, color: Colors.white, size: 20),
                      onPressed: _sendMessage,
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

  Widget _buildMessageBubble(dynamic item) {
    final isIncoming = item is MeshMessage ? item.isIncoming : (item['isIncoming'] as bool);
    final text = item is MeshMessage ? item.content : (item['text'] as String);
    final time = item is MeshMessage ? item.timeString : (item['time'] as String);

    return Align(
      alignment: isIncoming ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isIncoming ? Colors.white : const Color(0xFF1E60F4),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isIncoming ? 2 : 16),
            bottomRight: Radius.circular(isIncoming ? 16 : 2),
          ),
          border: isIncoming ? Border.all(color: const Color(0xFFE2E8F0)) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isIncoming ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: TextStyle(
                color: isIncoming ? const Color(0xFF0F172A) : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    color: isIncoming ? const Color(0xFF94A3B8) : Colors.white70,
                    fontSize: 10,
                  ),
                ),
                if (!isIncoming) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.done_all, color: Colors.white70, size: 13),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static final List<Map<String, dynamic>> _fallbackMessages = [
    {'text': 'Hey, where are you located right now?', 'isIncoming': true, 'time': '09:20 AM'},
    {'text': 'I am in a safe zone, what about you?', 'isIncoming': false, 'time': '09:21 AM'},
    {'text': 'I am currently at the designated camp', 'isIncoming': true, 'time': '09:22 AM'},
    {'text': 'Let everyone know we are safe and sound', 'isIncoming': false, 'time': '09:23 AM'},
  ];
}
