import 'dart:math' as math;
import 'package:flutter/material.dart';

class BoostMapPreviewWidget extends StatefulWidget {
  final String location;
  final double radiusKm;
  final double height;

  const BoostMapPreviewWidget({
    super.key,
    required this.location,
    required this.radiusKm,
    this.height = 200,
  });

  @override
  State<BoostMapPreviewWidget> createState() => _BoostMapPreviewWidgetState();
}

class _BoostMapPreviewWidgetState extends State<BoostMapPreviewWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Stylized Vector Map Background
            AnimatedBuilder(
              animation: _animController,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(double.infinity, widget.height),
                  painter: _MapCanvasPainter(
                    radiusKm: widget.radiusKm,
                    pulseProgress: _animController.value,
                  ),
                );
              },
            ),

            // 2. Center Pin Marker
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.5),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E40AF),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),

            // 3. Radius Tag Pill
            Positioned(
              right: 14,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF93C5FD)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.radar_rounded, size: 14, color: Color(0xFF2563EB)),
                    const SizedBox(width: 5),
                    Text(
                      '${widget.radiusKm.toInt()} km radius',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Location Name Pill at Bottom
            Positioned(
              bottom: 12,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.my_location_rounded, size: 14, color: Color(0xFF059669)),
                    const SizedBox(width: 6),
                    Text(
                      widget.location,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapCanvasPainter extends CustomPainter {
  final double radiusKm;
  final double pulseProgress;

  _MapCanvasPainter({
    required this.radiusKm,
    required this.pulseProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // 1. Background fill
    final bgPaint = Paint()..color = const Color(0xFFF1F5F9);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // 2. Draw mock green park areas
    final greenPaint = Paint()
      ..color = const Color(0xFFDCFCE7)
      ..style = PaintingStyle.fill;
    final parkPath = Path()
      ..moveTo(20, 20)
      ..quadraticBezierTo(70, 30, 90, 80)
      ..quadraticBezierTo(110, 130, 60, 140)
      ..close();
    canvas.drawPath(parkPath, greenPaint);

    final parkPath2 = Path()
      ..moveTo(size.width - 100, size.height - 30)
      ..quadraticBezierTo(size.width - 50, size.height - 90, size.width - 10, size.height - 40)
      ..close();
    canvas.drawPath(parkPath2, greenPaint);

    // 3. Draw curved water body (river)
    final waterPaint = Paint()
      ..color = const Color(0xFFBAE6FD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;

    final riverPath = Path()
      ..moveTo(0, size.height * 0.2)
      ..cubicTo(
        size.width * 0.35, size.height * 0.1,
        size.width * 0.65, size.height * 0.85,
        size.width, size.height * 0.75,
      );
    canvas.drawPath(riverPath, waterPaint);

    // 4. Draw road grid lines
    final roadPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), roadPaint);
    canvas.drawLine(Offset(size.width * 0.5, 0), Offset(size.width * 0.5, size.height), roadPaint);
    canvas.drawLine(Offset(0, size.height * 0.25), Offset(size.width, size.height * 0.75), roadPaint..strokeWidth = 1.5);
    canvas.drawLine(Offset(size.width * 0.2, 0), Offset(size.width * 0.8, size.height), roadPaint);

    // 5. Radius target circle scaling
    // Map 1-100 km to radius 35 - 95 px
    final targetRadius = 35.0 + ((radiusKm.clamp(1.0, 100.0) / 100.0) * 60.0);

    // Pulsing radar wave
    final pulseRadius = targetRadius * (0.8 + 0.4 * pulseProgress);
    final pulsePaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: math.max(0.0, 0.35 * (1.0 - pulseProgress)))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, pulseRadius, pulsePaint);

    // Inner area fill
    final areaFillPaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, targetRadius, areaFillPaint);

    // Outer border of target area
    final areaBorderPaint = Paint()
      ..color = const Color(0xFF2563EB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, targetRadius, areaBorderPaint);

    // Concentric inner reference ring
    final innerRingPaint = Paint()
      ..color = const Color(0xFF60A5FA).withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, targetRadius * 0.5, innerRingPaint);
  }

  @override
  bool shouldRepaint(covariant _MapCanvasPainter oldDelegate) {
    return oldDelegate.radiusKm != radiusKm || oldDelegate.pulseProgress != pulseProgress;
  }
}
