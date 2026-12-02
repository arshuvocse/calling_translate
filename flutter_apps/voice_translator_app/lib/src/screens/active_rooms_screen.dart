import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme/app_theme.dart';
import 'video_room_screen.dart';
import 'voice_room_screen.dart';

/// Live multi-country Voice & Video conference rooms backed by `/api/rooms`.
class ActiveRoomsScreen extends StatefulWidget {
  const ActiveRoomsScreen({super.key});

  @override
  State<ActiveRoomsScreen> createState() => _ActiveRoomsScreenState();
}

class _ActiveRoomsScreenState extends State<ActiveRoomsScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRooms());
  }

  Future<void> _refreshRooms() async {
    final appState = Provider.of<AppState>(context, listen: false);
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      await appState.loadRooms();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openRoom(RoomModel room) {
    final isVideo = room.roomType.toLowerCase().contains('video');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => isVideo
            ? VideoRoomScreen(roomName: room.name, roomId: room.id)
            : VoiceRoomScreen(roomName: room.name, roomId: room.id),
      ),
    );
  }

  Future<void> _showJoinByCodeDialog() async {
    final isDark = AppTheme.isDark(context);
    final codeCtrl = TextEditingController();
    bool isVideo = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.cosmicCardBg : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.cosmicCardBorder : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Join Conference by Code / Name',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Participants from different countries using the same room code hear each other live in their own language.',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: codeCtrl,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  hintText: 'e.g. GLOBAL-MEET-01',
                  hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8)),
                  filled: true,
                  fillColor: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFF1F5F9),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('🎙️ Voice Room')),
                      selected: !isVideo,
                      onSelected: (_) => setModalState(() => isVideo = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('🎥 Video Room')),
                      selected: isVideo,
                      onSelected: (_) => setModalState(() => isVideo = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7F32FF),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    final code = codeCtrl.text.trim();
                    if (code.isEmpty) return;
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => isVideo
                            ? VideoRoomScreen(roomName: code, roomId: code)
                            : VoiceRoomScreen(roomName: code, roomId: code),
                      ),
                    );
                  },
                  child: const Text('Join Multi-Country Room', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => codeCtrl.dispose());
  }

  void _showCreateRoomDialog(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final titleController = TextEditingController();
    bool isVideo = false;
    bool creating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppTheme.cosmicCardBg : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? AppTheme.cosmicCardBorder : Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Create Multi-Language Room',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Room Name (e.g. Dhaka-Tokyo Sync)',
                      hintStyle: TextStyle(color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: isDark ? AppTheme.cosmicSurfaceElevated : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('🎙️ Voice Room')),
                          selected: !isVideo,
                          onSelected: (_) => setModalState(() => isVideo = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('🎥 Video Room')),
                          selected: isVideo,
                          onSelected: (_) => setModalState(() => isVideo = true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7F32FF),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: creating
                          ? null
                          : () async {
                              final name = titleController.text.trim();
                              if (name.isEmpty) return;
                              setModalState(() => creating = true);
                              final appState = Provider.of<AppState>(context, listen: false);
                              final nav = Navigator.of(context);
                              final created = await appState.createRoom(name, isVideo ? 'Video' : 'Voice');
                              if (!ctx.mounted || !mounted) return;
                              Navigator.pop(ctx);
                              nav.push(
                                MaterialPageRoute(
                                  builder: (_) => isVideo
                                      ? VideoRoomScreen(roomName: name, roomId: created?.id ?? name)
                                      : VoiceRoomScreen(roomName: name, roomId: created?.id ?? name),
                                ),
                              );
                            },
                      child: creating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Start Conference', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() => titleController.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final appState = Provider.of<AppState>(context);
    final rooms = appState.rooms;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.cosmicBackground : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : const Color(0xFF0F172A), size: 18),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rooms',
              style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Global multi-language conference',
              style: TextStyle(
                color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _showJoinByCodeDialog,
            icon: const Icon(Icons.vpn_key_rounded, size: 18, color: Color(0xFF7F32FF)),
            label: const Text('Join Code', style: TextStyle(color: Color(0xFF7F32FF), fontWeight: FontWeight.bold)),
          ),
          IconButton(
            onPressed: _loading ? null : _refreshRooms,
            icon: Icon(Icons.refresh_rounded, color: isDark ? Colors.white : const Color(0xFF0F172A)),
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_loading && rooms.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (rooms.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.public_rounded, size: 56, color: isDark ? AppTheme.cosmicAccentPurple : const Color(0xFF7F32FF)),
                    const SizedBox(height: 14),
                    Text(
                      'No Active Conference Rooms Yet',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create a new multi-country Voice or Video conference room or join using a shared room code. Every country hears speakers live in their own language.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            )
          else
            RefreshIndicator(
              onRefresh: _refreshRooms,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: rooms.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, idx) {
                  final room = rooms[idx];
                  final isVideo = room.roomType.toLowerCase().contains('video');
                  return _buildRoomCard(
                    context,
                    icon: isVideo ? Icons.videocam_rounded : Icons.graphic_eq_rounded,
                    iconColor: isVideo ? const Color(0xFF8B5CF6) : const Color(0xFF10B981),
                    bgColor: isVideo ? const Color(0xFFF5F3FF) : const Color(0xFFECFDF5),
                    title: room.name,
                    subtitle: '${room.participantsCount} in room • ${room.roomType}',
                    onTap: () => _openRoom(room),
                  );
                },
              ),
            ),

          Positioned(
            bottom: 24,
            left: 32,
            right: 32,
            child: InkWell(
              onTap: () => _showCreateRoomDialog(context),
              borderRadius: BorderRadius.circular(28),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppTheme.purpleGradient,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7F32FF).withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Create Conference Room',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isDark = AppTheme.isDark(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cosmicCardBg : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.cosmicCardBorder : const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : const Color(0x04000000),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isDark ? bgColor.withValues(alpha: 0.18) : bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: isDark ? AppTheme.textSecondaryDark : const Color(0xFF64748B))),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 15, color: isDark ? AppTheme.textMutedDark : const Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}
