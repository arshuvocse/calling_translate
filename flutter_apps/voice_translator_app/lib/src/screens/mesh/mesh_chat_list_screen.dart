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
  String _selectedFilter = 'All';
  String _searchQuery = '';
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();
  final List<String> _filters = ['All', 'Direct', 'Group', 'Broadcast'];

  @override
  void initState() {
    super.initState();
    MeshNetworkManager.instance.ensureInitialized();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openConversation(MeshConversation c) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MeshConversationScreen(
          conversationId: c.id,
          title: c.title,
          peerDistance: c.distanceMeters != null
              ? '${c.distanceMeters}m away • Offline Mesh'
              : 'Offline P2P Mesh',
          conversationType: c.type,
        ),
      ),
    );
  }

  void _showNewOfflineChatDialog() {
    final nameCtrl = TextEditingController();
    String chatType = 'direct';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Start Offline Mesh Chat',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 6),
              const Text(
                'Messages are stored locally and delivered over offline P2P / Broadcast channels.',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  hintText: chatType == 'broadcast'
                      ? 'Broadcast Channel Name (e.g. Local Broadcast)'
                      : chatType == 'group'
                          ? 'Group Name (e.g. Neighborhood Group)'
                          : 'Peer Name or Node ID',
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Direct'),
                    selected: chatType == 'direct',
                    onSelected: (_) => setModalState(() => chatType = 'direct'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Group'),
                    selected: chatType == 'group',
                    onSelected: (_) => setModalState(() => chatType = 'group'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Broadcast'),
                    selected: chatType == 'broadcast',
                    onSelected: (_) => setModalState(() => chatType = 'broadcast'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E60F4),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final title = nameCtrl.text.trim().isEmpty
                        ? (chatType == 'broadcast' ? 'Local Broadcast' : 'Offline Peer')
                        : nameCtrl.text.trim();
                    final conv = MeshNetworkManager.instance.createOrOpenConversation(
                      title: title,
                      type: chatType,
                    );
                    Navigator.pop(ctx);
                    _openConversation(conv);
                  },
                  child: const Text('Open Offline Chat', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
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
        final filtered = manager.conversations.where((c) {
          if (_selectedFilter == 'Direct' && !c.isDirectPeer) return false;
          if (_selectedFilter == 'Group' && !c.isGroup) return false;
          if (_selectedFilter == 'Broadcast' && !c.isBroadcast) return false;
          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            return c.title.toLowerCase().contains(q) || c.lastMessage.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0.5,
            title: _searching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search offline chats...',
                      border: InputBorder.none,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                  )
                : const Text(
                    'Offline Chats',
                    style: TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            actions: [
              IconButton(
                icon: Icon(_searching ? Icons.close : Icons.search, color: const Color(0xFF1E293B)),
                onPressed: () {
                  setState(() {
                    _searching = !_searching;
                    if (!_searching) {
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  });
                },
              ),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: Color(0xFF1E293B)),
                tooltip: 'Rescan nearby peers',
                onPressed: () => manager.rescanNearbyDevices(),
              ),
            ],
          ),
          body: Column(
            children: [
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
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wifi_off_rounded, size: 52, color: Color(0xFF1E60F4)),
                              const SizedBox(height: 12),
                              const Text(
                                'No Offline Mesh Chats Yet',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Start an encrypted offline peer chat, group chat, or local broadcast channel without internet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E60F4),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: _showNewOfflineChatDialog,
                                icon: const Icon(Icons.add),
                                label: const Text('Start Offline Chat'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, indent: 70, color: Color(0xFFF1F5F9)),
                        itemBuilder: (ctx, idx) => _buildConversationTile(filtered[idx]),
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF1E60F4),
            elevation: 3,
            shape: const CircleBorder(),
            onPressed: _showNewOfflineChatDialog,
            child: const Icon(Icons.add, color: Colors.white, size: 24),
          ),
        );
      },
    );
  }

  Widget _buildConversationTile(MeshConversation item) {
    final title = item.title;
    final lastMsg = item.lastMessage;
    final time = item.lastMessageTime;
    final unread = item.unreadCount;

    return InkWell(
      onTap: () => _openConversation(item),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: item.isBroadcast
                      ? const Color(0xFF10B981)
                      : item.isGroup
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFFE2E8F0),
                  child: item.isBroadcast
                      ? const Icon(Icons.campaign, color: Colors.white, size: 22)
                      : item.isGroup
                          ? const Icon(Icons.group, color: Colors.white, size: 22)
                          : Text(
                              title.isNotEmpty ? title.substring(0, 1).toUpperCase() : '?',
                              style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                ),
                if (!item.isGroup && !item.isBroadcast)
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
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(time, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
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
}
