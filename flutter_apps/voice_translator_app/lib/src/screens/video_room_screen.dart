import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

class VideoRoomScreen extends StatefulWidget {
  final String roomName;

  const VideoRoomScreen({super.key, this.roomName = 'Product Discussion'});

  @override
  State<VideoRoomScreen> createState() => _VideoRoomScreenState();
}

class _VideoRoomScreenState extends State<VideoRoomScreen> {
  bool _isCameraOn = true;
  bool _isMuted = false;
  bool _isScreenSharing = false;

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final currentUserName = appState.currentUser?.displayName ?? 'Me';

    final List<Map<String, dynamic>> participants = [
      {'name': '$currentUserName (Me)', 'color': Colors.indigo},
      {'name': 'Nusrat', 'color': Colors.pinkAccent},
      {'name': 'Rasel', 'color': Colors.teal},
      {'name': 'Mim', 'color': Colors.orangeAccent},
      {'name': 'Ariyan', 'color': Colors.purpleAccent},
      {'name': 'Jannat', 'color': Colors.deepPurple},
      {'name': 'Sabbir', 'color': Colors.blueAccent},
      {'name': 'Nadia', 'color': Colors.amberAccent},
      {'name': '+4', 'color': Colors.grey},
    ];

    return Scaffold(
      backgroundColor: AppTheme.cosmicBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            const Text(
              'Video Room',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.roomName,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              const Text('12:45', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.liveRed,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.people_alt_outlined, color: Colors.white70, size: 16),
              const SizedBox(width: 4),
              const Text('12', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Video Grid
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: participants.length,
                  itemBuilder: (context, index) {
                    final item = participants[index];
                    return _buildVideoTile(item);
                  },
                ),
              ),
            ),

            // Bottom Control Toolbar
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cosmicCardBg,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppTheme.cosmicCardBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildControlBtn(
                    icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
                    label: 'Camera',
                    isActive: _isCameraOn,
                    onTap: () => setState(() => _isCameraOn = !_isCameraOn),
                  ),
                  _buildControlBtn(
                    icon: _isMuted ? Icons.mic_off : Icons.mic,
                    label: 'Mic',
                    isActive: !_isMuted,
                    onTap: () => setState(() => _isMuted = !_isMuted),
                  ),
                  // Red End Call Button
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.liveRed,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.liveRed.withValues(alpha: 0.5),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.call_end, color: Colors.white, size: 20),
                          SizedBox(width: 6),
                          Text('Leave', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  _buildControlBtn(
                    icon: Icons.screen_share_outlined,
                    label: _isScreenSharing ? 'Sharing' : 'Screen',
                    isActive: _isScreenSharing,
                    onTap: () {
                      setState(() => _isScreenSharing = !_isScreenSharing);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(_isScreenSharing ? '💻 Screen sharing started' : 'Screen sharing stopped')),
                      );
                    },
                  ),
                  _buildControlBtn(
                    icon: Icons.shield_outlined,
                    label: 'Host',
                    isActive: true,
                    onTap: _openHostControlsModal,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoTile(Map<String, dynamic> item) {
    final color = item['color'] as Color;
    final name = item['name'] as String;

    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cosmicCardBorder),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: color,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                name,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? Colors.white : Colors.white38, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: isActive ? Colors.white70 : Colors.white38, fontSize: 10),
          ),
        ],
      ),
    );
  }

  void _openHostControlsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1B4B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.shield, color: AppTheme.onlineGreen, size: 20),
                SizedBox(width: 8),
                Text('Video Meeting Host Controls', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
              child: const Row(
                children: [
                  Icon(Icons.vpn_key_rounded, color: Colors.amberAccent, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Meeting Code', style: TextStyle(color: Colors.white54, fontSize: 11)),
                        Text('MTG-VID88', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  ),
                  Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mic_off_rounded, color: Colors.redAccent),
              title: const Text('Mute All Participants', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All participants muted by host')),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.videocam_off_rounded, color: Colors.orangeAccent),
              title: const Text('Turn Off All Cameras', style: TextStyle(color: Colors.white, fontSize: 14)),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All participant cameras disabled')),
                );
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF818CF8)),
              title: const Text('Lock Meeting Room', style: TextStyle(color: Colors.white, fontSize: 14)),
              trailing: Switch(value: false, onChanged: (_) {}),
            ),
          ],
        ),
      ),
    );
  }
}

