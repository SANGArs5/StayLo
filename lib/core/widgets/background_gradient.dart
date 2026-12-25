import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Reusable full-screen background widget featuring the StayLo brand cyan-blue gradient
/// and delicate decorative ambient concentric curves matching the design screenshot.
class StayLoBackground extends StatelessWidget {
  final Widget child;

  const StayLoBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppColors.onboardingGradient,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background decorative ambient curves
          const CustomPaint(
            painter: _BackgroundRipplePainter(),
          ),
          // Content
          SafeArea(
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the delicate, semi-translucent circular arcs
/// visible in the upper-right and lower-left areas of the StayLo screen.
class _BackgroundRipplePainter extends CustomPainter {
  const _BackgroundRipplePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withOpacity(0.08);

    // Top-right ambient circular arcs
    final topRightCenter = Offset(size.width * 0.85, size.height * 0.04);
    canvas.drawCircle(topRightCenter, size.width * 0.50, paint);
    canvas.drawCircle(topRightCenter, size.width * 0.85, paint);
    canvas.drawCircle(topRightCenter, size.width * 1.20, paint);

    // Bottom-left ambient circular arcs
    final bottomLeftCenter = Offset(size.width * -0.05, size.height * 0.72);
    canvas.drawCircle(bottomLeftCenter, size.width * 0.45, paint);
    canvas.drawCircle(bottomLeftCenter, size.width * 0.75, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
