import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../models/mesh_models.dart';
import '../../services/mesh_network_manager.dart';
import 'mesh_conversation_screen.dart';

class MeshNearbyRadarScreen extends StatefulWidget {
  const MeshNearbyRadarScreen({super.key});

  @override
  State<MeshNearbyRadarScreen> createState() => _MeshNearbyRadarScreenState();
}

class _MeshNearbyRadarScreenState extends State<MeshNearbyRadarScreen> with SingleTickerProviderStateMixin {
  late AnimationController _radarController;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _radarController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    await MeshNetworkManager.instance.rescanNearbyDevices();
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() => _isRefreshing = false);
      final count = MeshNetworkManager.instance.devices.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E60F4),
          content: Text('✅ Nearby $count mesh devices refreshed successfully!'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final manager = MeshNetworkManager.instance;
    final devices = manager.devices;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B), size: 18),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'Nearby Devices',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1E60F4)),
                  )
                : const Icon(Icons.refresh, color: Color(0xFF1E293B)),
            onPressed: _handleRefresh,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          // Radar Graphic Container
          Center(
            child: SizedBox(
              width: 190,
              height: 190,
              child: AnimatedBuilder(
                animation: _radarController,
                builder: (context, child) {
                  return CustomPaint(
                    painter: _LightRadarPainter(angle: _radarController.value * 2 * math.pi),
                    child: Center(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF10B981).withValues(alpha: 0.35),
                              blurRadius: 16,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.person, color: Colors.white, size: 24),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${devices.length} Devices Found',
            style: const TextStyle(
              color: Color(0xFF10B981),
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Devices List
          Expanded(
            child: devices.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        'No nearby offline peers detected yet. Tap Rescan Nearby Devices or open another offline node.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    itemCount: devices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) => _buildDeviceItem(devices[idx]),
                  ),
          ),

          // Bottom Refresh Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E60F4),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: _handleRefresh,
                child: const Text(
                  'Refresh Nearby Devices',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceItem(dynamic device) {
    final name = device is MeshDevice ? device.name : device['name'] as String;
    final dist = device is MeshDevice ? '${device.distanceMeters} m' : device['distance'] as String;
    final signal = device is MeshDevice ? device.signalBars : (device['signalBars'] ?? 4) as int;

    return InkWell(
      onTap: () {
        // Find matching conversation or open direct chat
        final convId = 'conv_${name.toLowerCase().split(' ').first}';
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MeshConversationScreen(
              conversationId: convId,
              title: name,
              peerDistance: dist,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFE2E8F0),
              child: Text(
                name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?',
                style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              dist,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
            const SizedBox(width: 10),
            _buildSignalBars(signal),
          ],
        ),
      ),
    );
  }

  Widget _buildSignalBars(int level) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (index) {
        final active = index < level;
        return Container(
          width: 3.5,
          height: 6.0 + (index * 3.5),
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
            borderRadius: BorderRadius.circular(1.5),
          ),
        );
      }),
    );
  }
}

class _LightRadarPainter extends CustomPainter {
  final double angle;
  _LightRadarPainter({required this.angle});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    // Outer soft background
    final bgPaint = Paint()..color = const Color(0xFFF0FDF4);
    canvas.drawCircle(center, maxRadius, bgPaint);

    // Green concentric circles
    final ringPaint = Paint()
      ..color = const Color(0xFF86EFAC).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawCircle(center, maxRadius * 0.35, ringPaint);
    canvas.drawCircle(center, maxRadius * 0.65, ringPaint);
    canvas.drawCircle(center, maxRadius * 0.95, ringPaint);

    // Radar rotating sweep
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0.0,
        endAngle: math.pi / 2,
        colors: [
          const Color(0xFF10B981).withValues(alpha: 0.25),
          const Color(0xFF10B981).withValues(alpha: 0.0),
        ],
        transform: GradientRotation(angle),
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));

    canvas.drawCircle(center, maxRadius * 0.95, sweepPaint);

    // Simulated peer dots on radar orbits
    final dotPaint = Paint()..color = const Color(0xFF10B981);
    final peerPositions = [
      Offset(center.dx + maxRadius * 0.5 * math.cos(0.8), center.dy + maxRadius * 0.5 * math.sin(0.8)),
      Offset(center.dx + maxRadius * 0.75 * math.cos(2.2), center.dy + maxRadius * 0.75 * math.sin(2.2)),
      Offset(center.dx + maxRadius * 0.4 * math.cos(3.8), center.dy + maxRadius * 0.4 * math.sin(3.8)),
      Offset(center.dx + maxRadius * 0.85 * math.cos(5.1), center.dy + maxRadius * 0.85 * math.sin(5.1)),
    ];

    for (final pos in peerPositions) {
      canvas.drawCircle(pos, 4.5, dotPaint);
      canvas.drawCircle(pos, 8.0, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.3)..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _LightRadarPainter oldDelegate) => true;
}
