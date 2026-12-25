import 'package:flutter/material.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_colors.dart';

/// Official StayLo logo (House roof, checkmark, base arch & "StayLo" wordmark).
/// Loads the official asset image with a graceful, high-fidelity vector fallback.
class StayLoLogo extends StatelessWidget {
  final double size;

  const StayLoLogo({
    super.key,
    this.size = 100.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.15,
      height: size,
      child: Image.asset(
        AppAssets.stayLoInnerLogo,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          // High-fidelity vector painter fallback scaled to fit
          return const FittedBox(
            fit: BoxFit.contain,
            child: _StayLoVectorLogo(),
          );
        },
      ),
    );
  }
}

/// Vector-drawn StayLo logo fallback ensuring crisp rendering on any screen density.
class _StayLoVectorLogo extends StatelessWidget {
  const _StayLoVectorLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CustomPaint(
          size: const Size(60, 48),
          painter: _StayLoHousePainter(),
        ),
        const SizedBox(height: 6),
        RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'Stay',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: -0.5,
                ),
              ),
              TextSpan(
                text: 'Lo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryLight,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StayLoHousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final roofPaint = Paint()
      ..color = const Color(0xFF009FD6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final chimneyPaint = Paint()
      ..color = const Color(0xFF5A6978)
      ..style = PaintingStyle.fill;

    final checkmarkPaint = Paint()
      ..color = const Color(0xFF027DB0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final archPaint = Paint()
      ..color = const Color(0xFF00A3DB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    // 1. Chimney / right building accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.72, h * 0.36, w * 0.14, h * 0.36),
        const Radius.circular(2),
      ),
      chimneyPaint,
    );

    // 2. House roof outline
    final roofPath = Path();
    roofPath.moveTo(w * 0.15, h * 0.58);
    roofPath.lineTo(w * 0.15, h * 0.44);
    roofPath.lineTo(w * 0.48, h * 0.14);
    roofPath.lineTo(w * 0.85, h * 0.46);
    canvas.drawPath(roofPath, roofPaint);

    // 3. Prominent Checkmark badge inside the roof
    final checkPath = Path();
    checkPath.moveTo(w * 0.38, h * 0.42);
    checkPath.lineTo(w * 0.48, h * 0.54);
    checkPath.lineTo(w * 0.76, h * 0.22);
    canvas.drawPath(checkPath, checkmarkPaint);

    // 4. Base curved swoosh arch
    final archPath = Path();
    archPath.moveTo(w * 0.08, h * 0.88);
    archPath.quadraticBezierTo(w * 0.5, h * 0.74, w * 0.92, h * 0.88);
    canvas.drawPath(archPath, archPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
