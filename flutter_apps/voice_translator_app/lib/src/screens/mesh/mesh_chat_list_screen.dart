import 'package:flutter/material.dart';

import '../../models/mesh_models.dart';
import '../../services/mesh_network_manager.dart';
import 'mesh_conversation_screen.dart';

class MeshChatListScreen extends StatefulWidget {
  const MeshChatListScreen({super.key});

  @override
  State<MeshChatListScreen> createState() => _MeshChatListScreenState();
}

class _MeshChatListScreenState extends State<MeshChatListScreen> {
  String _selectedFilter = 'সব';
  final List<String> _filters = ['সব', 'ব্যক্তিগত', 'গ্রুপ', 'ব্রডকাস্ট'];

  @override
  Widget build(BuildContext context) {
    final manager = MeshNetworkManager.instance;
    final conversations = manager.conversations;

    // Filter conversations based on selected tab
    final filtered = conversations.where((c) {
      if (_selectedFilter == 'সব') return true;
      if (_selectedFilter == 'ব্যক্তিগত') return c.isDirectPeer;
      if (_selectedFilter == 'গ্রুপ') return c.isGroup;
      if (_selectedFilter == 'ব্রডকাস্ট') return c.isBroadcast;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: const Text(
          'চ্যাট',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Color(0xFF1E293B)),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1E293B)),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Tabs (Horizontal Pill Selector)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: _filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF1E60F4) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Conversations List
          Expanded(
            child: ListView.separated(
              itemCount: filtered.isNotEmpty ? filtered.length : _fallbackConversations.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 70, color: Color(0xFFF1F5F9)),
              itemBuilder: (ctx, idx) {
                final c = filtered.isNotEmpty ? filtered[idx] : _fallbackConversations[idx];
                return _buildConversationTile(c);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1E60F4),
        elevation: 3,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 24),
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFF1E60F4),
              content: Text('নতুন মেশ পিয়ার সংযোগ অথবা গ্রুপ যুক্ত করুন'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConversationTile(dynamic item) {
    final title = item is MeshConversation ? item.title : item['title'] as String;
    final lastMsg = item is MeshConversation ? item.lastMessage : item['lastMessage'] as String;
    final time = item is MeshConversation ? item.lastMessageTime : item['time'] as String;
    final unread = item is MeshConversation ? item.unreadCount : (item['unread'] ?? 0) as int;
    final isGroup = item is MeshConversation ? item.isGroup : (item['isGroup'] ?? false) as bool;
    final isBroadcast = item is MeshConversation ? item.isBroadcast : (item['isBroadcast'] ?? false) as bool;
    final convId = item is MeshConversation ? item.id : item['id'] as String;
    final dist = item is MeshConversation ? '${item.distanceMeters}m দূরে • Offline' : '12m দূরে • Offline';

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MeshConversationScreen(
              conversationId: convId,
              title: title,
              peerDistance: dist,
            ),
          ),
        );
      },
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: isBroadcast
                      ? const Color(0xFF10B981)
                      : isGroup
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFFE2E8F0),
                  child: isBroadcast
                      ? const Icon(Icons.campaign, color: Colors.white, size: 22)
                      : isGroup
                          ? const Icon(Icons.group, color: Colors.white, size: 22)
                          : Text(
                              title.substring(0, 1),
                              style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                ),
                if (!isGroup && !isBroadcast)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),

            // Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    lastMsg,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Time & Unread Badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  time,
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),
                const SizedBox(height: 4),
                if (unread > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E60F4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  const SizedBox(height: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static final List<Map<String, dynamic>> _fallbackConversations = [
    {
      'id': 'conv_arafat',
      'title': 'Arafat Rahman',
      'lastMessage': 'আপনি কেমন আছেন?',
      'time': '09:30 AM',
      'unread': 2,
      'isGroup': false,
      'isBroadcast': false,
    },
    {
      'id': 'grp_rescue_team',
      'title': 'Group: Rescue Team',
      'lastMessage': 'সবাই নিরাপদ তো?',
      'time': '09:25 AM',
      'unread': 5,
      'isGroup': true,
      'isBroadcast': false,
    },
    {
      'id': 'conv_sadia',
      'title': 'Sadia Islam',
      'lastMessage': 'আমি ভালো আছি, ধন্যবাদ',
      'time': '09:20 AM',
      'unread': 0,
      'isGroup': false,
      'isBroadcast': false,
    },
    {
      'id': 'grp_mirpur_camp',
      'title': 'Mirpur Camp',
      'lastMessage': 'নতুন আপডেট দেওয়া হলো',
      'time': '09:15 AM',
      'unread': 1,
      'isGroup': true,
      'isBroadcast': false,
    },
    {
      'id': 'conv_rakib',
      'title': 'Rakib Hasan',
      'lastMessage': 'ঠিক আছে',
      'time': '09:10 AM',
      'unread': 0,
      'isGroup': false,
      'isBroadcast': false,
    },
    {
      'id': 'conv_broadcast',
      'title': 'Broadcast Message',
      'lastMessage': 'সকলকে নিরাপদ স্থানে থাকার অনুরোধ',
      'time': '09:05 AM',
      'unread': 0,
      'isGroup': false,
      'isBroadcast': true,
    },
  ];
}
