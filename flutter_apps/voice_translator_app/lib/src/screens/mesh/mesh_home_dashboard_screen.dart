import 'dart:math';
import 'package:flutter/material.dart';

import '../../services/mesh_network_manager.dart';
import 'mesh_map_screen.dart';

class MeshHomeDashboardScreen extends StatefulWidget {
  final Function(int tabIndex)? onNavigateTab;

  const MeshHomeDashboardScreen({super.key, this.onNavigateTab});

  @override
  State<MeshHomeDashboardScreen> createState() => _MeshHomeDashboardScreenState();
}

class _MeshHomeDashboardScreenState extends State<MeshHomeDashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _showBroadcastDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.campaign, color: Color(0xFF8B5CF6), size: 26),
            SizedBox(width: 8),
            Text('Area Broadcast Message', style: TextStyle(color: Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This message will be broadcasted to all ${MeshNetworkManager.instance.devices.length} nearby mesh devices without Internet.',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Type your message...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E60F4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                MeshNetworkManager.instance.sendMessage('conv_broadcast', controller.text.trim());
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Color(0xFF1E60F4),
                    content: Text('📢 Message broadcasted to all nearby devices successfully!'),
                  ),
                );
              }
            },
            child: const Text('Broadcast Message', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final manager = MeshNetworkManager.instance;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Modern Crisp Light Background
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen #2 Top Status Banner (OFFLINE MODE Hero Card)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F52BA), Color(0xFF1E60F4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1E60F4).withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF22C55E), // Green offline dot
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'OFFLINE MODE',
                                style: TextStyle(
                                  color: Color(0xFF4ADE80),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Mesh Network Active',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${manager.totalConnectionsCount} Devices Connected',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    // Animated white constellation mesh nodes graph visualizer
                    SizedBox(
                      width: 80,
                      height: 80,
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return CustomPaint(
                            painter: _MeshNodesLightPainter(progress: _pulseController.value),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6 Grid Features matching Screen #2 in User Mockup
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.25,
                children: [
                  // 1. Chat (Send Messages)
                  _buildGridCard(
                    title: 'Chat',
                    subtitle: 'Send Messages',
                    icon: Icons.chat_bubble_outline,
                    iconColor: const Color(0xFF1E60F4),
                    bgColor: const Color(0xFFEFF6FF),
                    onTap: () => widget.onNavigateTab?.call(1),
                  ),

                  // 2. SOS (Emergency Alert)
                  _buildGridCard(
                    title: 'SOS',
                    subtitle: 'Emergency Alert',
                    icon: Icons.emergency,
                    iconColor: Colors.white,
                    bgColor: const Color(0xFFEF4444),
                    isSos: true,
                    onTap: () => widget.onNavigateTab?.call(3),
                  ),

                  // 3. Nearby (Nearby Devices)
                  _buildGridCard(
                    title: 'Nearby',
                    subtitle: 'Nearby Devices',
                    icon: Icons.groups_outlined,
                    iconColor: const Color(0xFF10B981),
                    bgColor: const Color(0xFFECFDF5),
                    onTap: () => widget.onNavigateTab?.call(2),
                  ),

                  // 4. Broadcast (Relay Message)
                  _buildGridCard(
                    title: 'Broadcast',
                    subtitle: 'Relay Message',
                    icon: Icons.campaign_outlined,
                    iconColor: const Color(0xFF8B5CF6),
                    bgColor: const Color(0xFFFAF5FF),
                    onTap: () => _showBroadcastDialog(context),
                  ),

                  // 5. Map (GPS Location)
                  _buildGridCard(
                    title: 'Map',
                    subtitle: 'GPS Location',
                    icon: Icons.location_on_outlined,
                    iconColor: const Color(0xFF1E60F4),
                    bgColor: const Color(0xFFEFF6FF),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MeshMapScreen()),
                      );
                    },
                  ),

                  // 6. Settings (Preferences)
                  _buildGridCard(
                    title: 'Settings',
                    subtitle: 'Preferences',
                    icon: Icons.settings_outlined,
                    iconColor: const Color(0xFF64748B),
                    bgColor: const Color(0xFFF1F5F9),
                    onTap: () => widget.onNavigateTab?.call(4),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Feature Badges Banner matching footer in user mockup
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Key Features of MeshConnect',
                      style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildFeaturePill(Icons.bluetooth, 'Bluetooth Mesh', 'No Internet'),
                        const SizedBox(width: 8),
                        _buildFeaturePill(Icons.lock_outline, 'Encrypted', 'End to End'),
                        const SizedBox(width: 8),
                        _buildFeaturePill(Icons.battery_saver, 'Low Battery', 'Low Power'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturePill(IconData icon, String title, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF1E60F4)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: Color(0xFF0F172A), fontSize: 10, fontWeight: FontWeight.bold), maxLines: 1),
            Text(subtitle, style: const TextStyle(color: Color(0xFF64748B), fontSize: 9), maxLines: 1),
          ],
        ),
      ),
    );
  }

  Widget _buildGridCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required VoidCallback onTap,
    bool isSos = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isSos
                        ? const Text('SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))
                        : Icon(icon, color: iconColor, size: 20),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MeshNodesLightPainter extends CustomPainter {
  final double progress;
  _MeshNodesLightPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paintLine = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final paintNode = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final List<Offset> nodes = [
      center,
      Offset(center.dx + 26 * cos(progress * 2 * pi), center.dy + 26 * sin(progress * 2 * pi)),
      Offset(center.dx + 30 * cos(progress * 2 * pi + 2), center.dy + 30 * sin(progress * 2 * pi + 2)),
      Offset(center.dx + 28 * cos(progress * 2 * pi + 4), center.dy + 28 * sin(progress * 2 * pi + 4)),
      Offset(center.dx - 22, center.dy + 15),
      Offset(center.dx + 18, center.dy - 24),
    ];

    for (int i = 0; i < nodes.length; i++) {
      for (int j = i + 1; j < nodes.length; j++) {
        final dist = (nodes[i] - nodes[j]).distance;
        if (dist < 42) {
          canvas.drawLine(nodes[i], nodes[j], paintLine);
        }
      }
    }

    for (final node in nodes) {
      canvas.drawCircle(node, 3.5, paintNode);
    }
  }

  @override
  bool shouldRepaint(covariant _MeshNodesLightPainter oldDelegate) => true;
}
