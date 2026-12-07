import 'package:flutter/material.dart';

import '../../models/mesh_models.dart';
import '../../services/mesh_network_manager.dart';

class MeshMapScreen extends StatefulWidget {
  const MeshMapScreen({super.key});

  @override
  State<MeshMapScreen> createState() => _MeshMapScreenState();
}

class _MeshMapScreenState extends State<MeshMapScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final manager = MeshNetworkManager.instance;
    final devices = manager.devices;

    return Scaffold(
      backgroundColor: const Color(0xFFE2E8F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E293B), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Map',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location, color: Color(0xFF1E60F4)),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Color(0xFF1E60F4),
                  content: Text('📍 Offline GPS location synced successfully'),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Simulated Light Map Canvas with roads & grids
          Positioned.fill(
            child: CustomPaint(
              painter: _LightMapCanvasPainter(),
            ),
          ),

          // Scattered Peer Avatar Pins
          ..._buildPeerPins(devices),

          // Current User Location Center Dot with Pulsing Rings
          Center(
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 50 + (25 * _pulseController.value),
                      height: 50 + (25 * _pulseController.value),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E60F4).withValues(alpha: 0.25 * (1.0 - _pulseController.value)),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E60F4),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1E60F4).withValues(alpha: 0.4),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Bottom Floating Location Card matching Screen #7 in user mockup
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your Location',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.share, color: Color(0xFF1E60F4), size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${MeshNetworkManager.instance.myLatitude.toStringAsFixed(4)}° N, ${MeshNetworkManager.instance.myLongitude.toStringAsFixed(4)}° E',
                    style: const TextStyle(
                      color: Color(0xFF1E60F4),
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    MeshNetworkManager.instance.myAddress,
                    style: const TextStyle(color: Color(0xFF475569), fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Altitude: ${MeshNetworkManager.instance.myAltitudeMeters} meters',
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPeerPins(List<MeshDevice> devices) {
    if (devices.isEmpty) return const [];
    return devices.asMap().entries.map((entry) {
      final idx = entry.key;
      final d = entry.value;
      final dx = (0.20 + (idx % 3) * 0.25).clamp(0.15, 0.80);
      final dy = (0.25 + ((idx ~/ 3) % 3) * 0.18).clamp(0.18, 0.72);
      final name = d.name;

      return Positioned(
        left: MediaQuery.of(context).size.width * dx,
        top: MediaQuery.of(context).size.height * dy,
        child: Column(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: Colors.white,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: const Color(0xFF1E60F4),
                child: Text(
                  name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                name.trim().isNotEmpty ? name.trim().split(' ').first : 'Peer',
                style: const TextStyle(color: Color(0xFF0F172A), fontSize: 9, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}

class _LightMapCanvasPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Base light land color
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Light green park areas
    final greenPaint = Paint()..color = const Color(0xFFDCFCE7).withValues(alpha: 0.7);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(20, 100, 120, 140), const Radius.circular(16)), greenPaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width - 150, 280, 130, 160), const Radius.circular(16)), greenPaint);

    // River / canal
    final riverPaint = Paint()
      ..color = const Color(0xFFE0F2FE)
      ..strokeWidth = 18
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.45, size.height * 0.65, size.width, size.height * 0.85);
    canvas.drawPath(path, riverPaint);

    // Main road lines
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke;

    final roadBorder = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;

    final road1 = Path()..moveTo(0, size.height * 0.35)..lineTo(size.width, size.height * 0.45);
    final road2 = Path()..moveTo(size.width * 0.5, 0)..lineTo(size.width * 0.5, size.height);
    final road3 = Path()..moveTo(size.width * 0.1, 0)..lineTo(size.width * 0.9, size.height);

    canvas.drawPath(road1, roadBorder);
    canvas.drawPath(road1, roadPaint);

    canvas.drawPath(road2, roadBorder);
    canvas.drawPath(road2, roadPaint);

    canvas.drawPath(road3, roadBorder);
    canvas.drawPath(road3, roadPaint);

    // Dotted mesh link lines connecting peers
    final meshLinePaint = Paint()
      ..color = const Color(0xFF1E60F4).withValues(alpha: 0.35)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(size.width * 0.5, size.height * 0.5), Offset(size.width * 0.28, size.height * 0.32), meshLinePaint);
    canvas.drawLine(Offset(size.width * 0.5, size.height * 0.5), Offset(size.width * 0.72, size.height * 0.38), meshLinePaint);
    canvas.drawLine(Offset(size.width * 0.5, size.height * 0.5), Offset(size.width * 0.22, size.height * 0.58), meshLinePaint);
    canvas.drawLine(Offset(size.width * 0.5, size.height * 0.5), Offset(size.width * 0.78, size.height * 0.62), meshLinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
