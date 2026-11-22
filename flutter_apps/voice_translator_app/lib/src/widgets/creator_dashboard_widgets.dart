import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/creator_dashboard_models.dart';

/// Paints soft translucent decorative wave curves inside the hero Time Spent card.
class WaveBackdropPainter extends CustomPainter {
  const WaveBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final path1 = Path()
      ..moveTo(0, size.height * 0.42)
      ..quadraticBezierTo(size.width * 0.28, size.height * 0.25, size.width * 0.56, size.height * 0.40)
      ..quadraticBezierTo(size.width * 0.82, size.height * 0.52, size.width, size.height * 0.30)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path1, paint1);

    final paint2 = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final path2 = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.48, size.width * 0.68, size.height * 0.65)
      ..quadraticBezierTo(size.width * 0.86, size.height * 0.74, size.width, size.height * 0.56)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints a smooth mini area sparkline at the bottom of the 4 mini stat cards.
class MiniSparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;

  const MiniSparklinePainter({
    required this.points,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.24),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final linePath = Path();
    final fillPath = Path();
    final stepX = size.width / (points.length - 1);

    for (int i = 0; i < points.length; i++) {
      final x = i * stepX;
      final normalized = points[i].clamp(0.08, 1.0);
      final y = size.height - (normalized * (size.height * 0.82)) - 2;
      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevNorm = points[i - 1].clamp(0.08, 1.0);
        final prevY = size.height - (prevNorm * (size.height * 0.82)) - 2;
        final ctrlX = (prevX + x) / 2;
        linePath.cubicTo(ctrlX, prevY, ctrlX, y, x, y);
        fillPath.cubicTo(ctrlX, prevY, ctrlX, y, x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant MiniSparklinePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.points != points;
  }
}

/// Interactive daily usage bar chart matching the SkayHigh Time Spent hero card.
class TimeSpentBarChart extends StatelessWidget {
  final List<DailyUsageBarModel> bars;
  final int selectedIndex;
  final ValueChanged<int> onSelectBar;

  const TimeSpentBarChart({
    super.key,
    required this.bars,
    required this.selectedIndex,
    required this.onSelectBar,
  });

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return const SizedBox(
        height: 135,
        child: Center(
          child: Text('No usage data in this period', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ),
      );
    }

    // Cap visible bars nicely to max 22 bars so it stays crisp like the screenshot
    final displayBars = bars.length > 22 ? bars.sublist(bars.length - 22) : bars;
    final offset = bars.length - displayBars.length;
    final localSelected = (selectedIndex - offset).clamp(0, displayBars.length - 1);

    final maxMinutes = displayBars.map((b) => b.minutes).fold<int>(240, math.max);
    final maxHours = math.max(4, (maxMinutes / 60.0).ceil());
    final maxScaleMinutes = maxHours * 60.0;

    return Column(
      children: [
        SizedBox(
          height: 148,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Y-axis hour labels
              SizedBox(
                width: 24,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(5, (idx) {
                    final h = ((4 - idx) * maxHours / 4).round();
                    return Text(
                      '${h}h',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 6),
              // Gridlines + Bars + Selected Tooltip
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const topTooltipReserve = 34.0;
                    const bottomPad = 4.0;
                    final chartHeight = constraints.maxHeight - topTooltipReserve - bottomPad;
                    final count = displayBars.length;
                    final slotWidth = constraints.maxWidth / count;
                    final barWidth = (slotWidth * 0.56).clamp(5.0, 14.0);

                    final selBar = displayBars[localSelected];
                    final selRatio = (selBar.minutes / maxScaleMinutes).clamp(0.06, 1.0);
                    final selBarHeight = chartHeight * selRatio;
                    final selCenterX = (localSelected + 0.5) * slotWidth;
                    final tooltipLeft = (selCenterX - 34)
                        .clamp(0.0, math.max(0.0, constraints.maxWidth - 68))
                        .toDouble();

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Subtle horizontal gridlines
                        Positioned(
                          top: topTooltipReserve,
                          left: 0,
                          right: 0,
                          bottom: bottomPad,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(
                              5,
                              (_) => Container(
                                height: 1,
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                        ),

                        // Bars row
                        Positioned(
                          top: topTooltipReserve,
                          left: 0,
                          right: 0,
                          bottom: bottomPad,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(count, (i) {
                              final bar = displayBars[i];
                              final ratio = (bar.minutes / maxScaleMinutes).clamp(0.06, 1.0);
                              final barH = chartHeight * ratio;
                              final isSelected = i == localSelected;

                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => onSelectBar(i + offset),
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 220),
                                      width: barWidth,
                                      height: barH,
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: isSelected
                                              ? const [Color(0xFFFFFFFF), Color(0xFF7DD3FC), Color(0xFF0284C7)]
                                              : [
                                                  const Color(0xFFBAE6FD).withValues(alpha: 0.92),
                                                  const Color(0xFF38BDF8).withValues(alpha: 0.78),
                                                  const Color(0xFF1D4ED8).withValues(alpha: 0.65),
                                                ],
                                        ),
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: Colors.white.withValues(alpha: 0.45),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, -1),
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),

                        // Highlight dot at selected bar top
                        Positioned(
                          left: selCenterX - 5,
                          bottom: bottomPad + selBarHeight + 3,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),

                        // Floating dark tooltip pill
                        Positioned(
                          left: tooltipLeft,
                          bottom: bottomPad + selBarHeight + 17,
                          child: Container(
                            width: 68,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              selBar.formattedDuration,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // X-axis date labels (show up to 7 evenly spaced labels)
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _pickAxisLabels(displayBars).map((label) {
              return Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  List<String> _pickAxisLabels(List<DailyUsageBarModel> bars) {
    if (bars.length <= 7) return bars.map((b) => b.dateLabel).toList();
    final indices = <int>{};
    for (int i = 0; i < 7; i++) {
      final idx = (i * (bars.length - 1) / 6).round();
      indices.add(idx);
    }
    return indices.map((i) => bars[i].dateLabel).toList();
  }
}

/// Decorative vibrant 3D-inspired gift box badge for the Gifts Received card.
class GiftBoxBadge extends StatelessWidget {
  const GiftBoxBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 54,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 2,
            left: 4,
            child: Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            top: 6,
            right: 4,
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(color: Color(0xFF8B5CF6), shape: BoxShape.circle),
            ),
          ),
          Positioned(
            bottom: 4,
            left: 2,
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(color: Color(0xFFEC4899), shape: BoxShape.circle),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF5E7E), Color(0xFFE11D48)],
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE11D48).withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Gold vertical ribbon
                Container(width: 7, height: 44, color: const Color(0xFFFDE047)),
                // Gold horizontal ribbon
                Container(width: 44, height: 7, color: const Color(0xFFFDE047)),
                const Icon(Icons.card_giftcard_rounded, color: Color(0xFF9F1239), size: 22),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
