import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'voice_room_screen.dart';
import 'video_room_screen.dart';

/// Screen 5 from the Online Messaging & Communication Suite:
/// "Rooms - Active rooms" with list of live Voice, Video, Study, and Project rooms.
class ActiveRoomsScreen extends StatelessWidget {
  const ActiveRoomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 18),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rooms',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Active rooms',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              // 1. Voice Room (Green)
              _buildRoomCard(
                context,
                icon: Icons.graphic_eq_rounded,
                iconColor: const Color(0xFF10B981),
                bgColor: const Color(0xFFECFDF5),
                title: 'Voice Room',
                subtitle: '8 in room',
                hasWaveform: true,
                waveformColor: const Color(0xFF10B981),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VoiceRoomScreen(roomName: 'Design Team'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // 2. Video Room (Purple)
              _buildRoomCard(
                context,
                icon: Icons.videocam_rounded,
                iconColor: const Color(0xFF8B5CF6),
                bgColor: const Color(0xFFF5F3FF),
                title: 'Video Room',
                subtitle: '12 in room',
                hasWaveform: true,
                waveformColor: const Color(0xFF8B5CF6),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VideoRoomScreen(roomName: 'Product Discussion'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // 3. Study Room (Blue)
              _buildRoomCard(
                context,
                icon: Icons.school_rounded,
                iconColor: const Color(0xFF3B82F6),
                bgColor: const Color(0xFFEFF6FF),
                title: 'Study Room',
                subtitle: '4 in room',
                hasWaveform: false,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VoiceRoomScreen(roomName: 'Study Room'),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              // 4. Project Room (Orange)
              _buildRoomCard(
                context,
                icon: Icons.rocket_launch_rounded,
                iconColor: const Color(0xFFF97316),
                bgColor: const Color(0xFFFFF7ED),
                title: 'Project Room',
                subtitle: '6 in room',
                hasWaveform: false,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VideoRoomScreen(roomName: 'Project Room'),
                    ),
                  );
                },
              ),
            ],
          ),

          // Bottom Floating "+ Create Room" Pill Button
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
                      'Create Room',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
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
    required bool hasWaveform,
    Color? waveformColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(color: Color(0x04000000), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            // Circular Room Icon
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),

            // Room Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),

            // Right side: Audio Waveform graphic or Chevron
            if (hasWaveform)
              _buildMiniWaveform(waveformColor ?? iconColor)
            else
              const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF94A3B8), size: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniWaveform(Color color) {
    final heights = [10.0, 18.0, 8.0, 24.0, 16.0, 28.0, 14.0, 20.0, 12.0, 26.0, 14.0, 8.0];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: heights.map((h) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          width: 3,
          height: h,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }).toList(),
    );
  }

  void _showCreateRoomDialog(BuildContext context) {
    final titleController = TextEditingController();
    bool isVideo = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                    child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 16),
                  const Text('Create a New Room', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      hintText: 'Room Name (e.g. Brainstorming)',
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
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
                          onSelected: (val) => setModalState(() => isVideo = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('🎥 Video Room')),
                          selected: isVideo,
                          onSelected: (val) => setModalState(() => isVideo = true),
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
                      onPressed: () {
                        final name = titleController.text.trim().isEmpty ? 'Live Room' : titleController.text.trim();
                        Navigator.pop(ctx);
                        if (isVideo) {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoRoomScreen(roomName: name)));
                        } else {
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => VoiceRoomScreen(roomName: name)));
                        }
                      },
                      child: const Text('Start Room', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
