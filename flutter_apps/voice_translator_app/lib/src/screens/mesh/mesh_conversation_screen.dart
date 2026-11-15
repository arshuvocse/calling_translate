import 'package:flutter/material.dart';

import '../../models/mesh_models.dart';
import '../../services/mesh_network_manager.dart';

class MeshConversationScreen extends StatefulWidget {
  final String conversationId;
  final String title;
  final String peerDistance;
  final String conversationType;

  const MeshConversationScreen({
    super.key,
    required this.conversationId,
    required this.title,
    this.peerDistance = 'Offline Mesh P2P',
    this.conversationType = 'direct',
  });

  @override
  State<MeshConversationScreen> createState() => _MeshConversationScreenState();
}

class _MeshConversationScreenState extends State<MeshConversationScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    MeshNetworkManager.instance.ensureInitialized();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    MeshNetworkManager.instance.sendMessage(
      widget.conversationId,
      text,
      conversationTitle: widget.title,
      conversationType: widget.conversationType,
    );
    _textController.clear();
    setState(() {});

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
    final mgr = MeshNetworkManager.instance;
    showModalBottomSheet<void>(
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
                subtitle: Text('${mgr.myLatitude.toStringAsFixed(4)}° N, ${mgr.myLongitude.toStringAsFixed(4)}° E'),
                onTap: () {
                  Navigator.pop(ctx);
                  _textController.text =
                      '📍 Location: ${mgr.myLatitude.toStringAsFixed(4)}° N, ${mgr.myLongitude.toStringAsFixed(4)}° E';
                  _sendMessage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.contact_phone, color: Color(0xFF1E60F4)),
                title: const Text('Send Mesh Node Card'),
                subtitle: Text('Share Node ID (${mgr.myUserId})'),
                onTap: () {
                  Navigator.pop(ctx);
                  _textController.text = '📇 Mesh ID: ${mgr.myUserId} (${mgr.myUserName})';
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

    return AnimatedBuilder(
      animation: manager,
      builder: (context, _) {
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
                    widget.title.isNotEmpty ? widget.title.substring(0, 1).toUpperCase() : 'U',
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
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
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
                            'Offline Encrypted Mesh Channel',
                            style: TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          Text(
                            'Works without internet and saves messages offline',
                            style: TextStyle(color: Color(0xFFB45309), fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: Text(
                          'Say hello to ${widget.title} offline!',
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: messages.length,
                        itemBuilder: (ctx, idx) => _buildMessageBubble(messages[idx]),
                      ),
              ),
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
                                    hintText: 'Type an offline message...',
                                    hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                    border: InputBorder.none,
                                  ),
                                  onChanged: (_) => setState(() {}),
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
                          icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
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
      },
    );
  }

  Widget _buildMessageBubble(MeshMessage item) {
    final isIncoming = item.isIncoming;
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
        ),
        child: Column(
          crossAxisAlignment: isIncoming ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            Text(
              item.content,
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
                  item.timeString,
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
}
