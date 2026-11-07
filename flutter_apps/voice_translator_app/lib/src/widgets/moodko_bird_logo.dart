import 'package:flutter/material.dart';

/// Renders the official SkayHigh App Icon with rounded corners and subtle elevation.
class SkayHighAppLogo extends StatelessWidget {
  final double size;
  final double borderRadius;

  const SkayHighAppLogo({
    super.key,
    this.size = 38,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE11D48).withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.asset(
          'assets/images/app_icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Backwards compatibility alias for SkayHighAppLogo so all screens immediately display the official SkayHigh icon
class MoodkoBirdLogo extends StatelessWidget {
  final double size;

  const MoodkoBirdLogo({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return SkayHighAppLogo(size: size, borderRadius: 10);
  }
}
