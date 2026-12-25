import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import 'staylo_logo.dart';

/// Centerpiece Hero Illustration matching all 4 Onboarding Screens:
/// - Screen 1 (Index 0): Concentric glowing ripple rings around the white StayLo squircle card
/// - Screen 2 (Index 1): Frosted glass card with Building + House & Briefcase badges
/// - Screen 3 (Index 2): Frosted glass card with Invoice + Receipt & Credit Card badges
/// - Screen 4 (Index 3): Frosted glass card with Maintenance Ticket + Shield & Pencil badges
class OnboardingHeroIllustration extends StatelessWidget {
  final int slideIndex;
  final double size;

  const OnboardingHeroIllustration({
    super.key,
    required this.slideIndex,
    this.size = 230.0,
  });

  @override
  Widget build(BuildContext context) {
    if (slideIndex == 0) {
      return _buildLogoCardWithRings();
    }

    return SizedBox(
      width: size + 64,
      height: size + 64,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Background ambient circular ring
          Container(
            width: size + 48,
            height: size + 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.08),
                width: 1.2,
              ),
            ),
          ),

          // Center Glassmorphism Squircle Card
          ClipRRect(
            borderRadius: BorderRadius.circular(46.0),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: AppColors.cardGlassGradient,
                  borderRadius: BorderRadius.circular(46.0),
                  border: Border.all(
                    color: AppColors.glassBorder,
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.07),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Center(
                  child: _buildCenterGraphic(slideIndex),
                ),
              ),
            ),
          ),

          // Floating Badge Top-Right
          Positioned(
            top: 14,
            right: 12,
            child: _FloatingBadge(
              key: ValueKey('tr_$slideIndex'),
              icon: _getTopRightIcon(slideIndex),
            ),
          ),

          // Floating Badge Bottom-Left
          Positioned(
            bottom: 24,
            left: 12,
            child: _FloatingBadge(
              key: ValueKey('bl_$slideIndex'),
              icon: _getBottomLeftIcon(slideIndex),
            ),
          ),
        ],
      ),
    );
  }

  /// Screen 1 (Index 0): Iconic StayLo Logo Card enveloped in concentric glowing ripple rings
  Widget _buildLogoCardWithRings() {
    const cardSize = 138.0;
    return SizedBox(
      width: size + 64,
      height: size + 64,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outermost subtle ripple ring
            Container(
              width: cardSize + 76,
              height: cardSize + 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(46),
                border: Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.5,
                ),
              ),
            ),

            // Middle ripple ring
            Container(
              width: cardSize + 48,
              height: cardSize + 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(38),
                border: Border.all(
                  color: Colors.white.withOpacity(0.14),
                  width: 1.5,
                ),
              ),
            ),

            // Inner ripple ring
            Container(
              width: cardSize + 22,
              height: cardSize + 22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: Colors.white.withOpacity(0.22),
                  width: 1.5,
                ),
              ),
            ),

            // Primary White Squircle Card
            Container(
              width: cardSize,
              height: cardSize,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.10),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.2),
                    blurRadius: 16,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(14.0),
              child: const Center(
                child: StayLoLogo(size: 85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterGraphic(int index) {
    switch (index) {
      case 2:
        return const _InvoicePaymentGraphic(key: ValueKey(2));
      case 3:
        return const _MaintenanceTicketGraphic(key: ValueKey(3));
      case 1:
      default:
        return const _BuildingHeroGraphic(key: ValueKey(1));
    }
  }

  IconData _getTopRightIcon(int index) {
    switch (index) {
      case 2:
        return Icons.receipt_long_outlined;
      case 3:
        return Icons.verified_user_outlined;
      case 1:
      default:
        return Icons.home_outlined;
    }
  }

  IconData _getBottomLeftIcon(int index) {
    switch (index) {
      case 2:
        return Icons.credit_card_outlined;
      case 3:
        return Icons.edit_outlined;
      case 1:
      default:
        return Icons.business_center_outlined;
    }
  }
}

/// Floating white squircle badge card with drop shadow
class _FloatingBadge extends StatelessWidget {
  final IconData icon;

  const _FloatingBadge({
    super.key,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.5),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          icon,
          size: 25,
          color: const Color(0xFF0287BE),
        ),
      ),
    );
  }
}

// =========================================================================
// SCREEN 2 GRAPHIC: Building with Roof Checkmark Badge & Ground Ring
// =========================================================================
class _BuildingHeroGraphic extends StatelessWidget {
  const _BuildingHeroGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(140, 140),
      painter: _BuildingHeroPainter(),
    );
  }
}

class _BuildingHeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final whiteLinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinWhitePaint = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final buildingFillPaint = Paint()
      ..color = const Color(0x35E0F2FE)
      ..style = PaintingStyle.fill;

    final pillarFillPaint = Paint()
      ..color = const Color(0x55BAE6FD)
      ..style = PaintingStyle.fill;

    final doorPaint = Paint()
      ..color = const Color(0xFF01557A)
      ..style = PaintingStyle.fill;

    // 1. Bottom Elliptical Ring (Ground platform)
    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.90),
      width: w * 0.88,
      height: h * 0.16,
    );
    canvas.drawOval(ovalRect, whiteLinePaint);

    // 2. Building Body Wall (fill)
    final bodyRect = Rect.fromLTWH(w * 0.22, h * 0.44, w * 0.56, h * 0.44);
    final bodyRRect = RRect.fromRectAndRadius(bodyRect, const Radius.circular(2));
    canvas.drawRRect(bodyRRect, buildingFillPaint);

    // 3. Facade Vertical Pillars / Windows
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.48, w * 0.12, h * 0.38),
        const Radius.circular(2),
      ),
      pillarFillPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.63, h * 0.48, w * 0.12, h * 0.38),
        const Radius.circular(2),
      ),
      pillarFillPaint,
    );

    // Horizontal lintel beam
    canvas.drawLine(
      Offset(w * 0.38, h * 0.52),
      Offset(w * 0.62, h * 0.52),
      thinWhitePaint,
    );

    // 4. Central Entrance Doorway (darker blue fill)
    final doorRect = Rect.fromLTWH(w * 0.43, h * 0.64, w * 0.14, h * 0.24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(doorRect, const Radius.circular(3)),
      doorPaint,
    );

    // Outer wall vertical borders
    canvas.drawLine(Offset(w * 0.22, h * 0.44), Offset(w * 0.22, h * 0.88), whiteLinePaint);
    canvas.drawLine(Offset(w * 0.78, h * 0.44), Offset(w * 0.78, h * 0.88), whiteLinePaint);

    // 5. Gable House Roof Outline
    final roofPath = Path();
    roofPath.moveTo(w * 0.16, h * 0.44);
    roofPath.lineTo(w * 0.50, h * 0.17);
    roofPath.lineTo(w * 0.84, h * 0.44);
    canvas.drawPath(roofPath, whiteLinePaint);

    // 6. Verified Badge (Circle with Checkmark inside the roof apex)
    final badgeCenter = Offset(w * 0.50, h * 0.32);
    final badgeRadius = w * 0.10;

    final badgeFill = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(badgeCenter, badgeRadius, badgeFill);
    canvas.drawCircle(badgeCenter, badgeRadius, whiteLinePaint);

    // Checkmark inside badge
    final checkPath = Path();
    checkPath.moveTo(badgeCenter.dx - 6, badgeCenter.dy);
    checkPath.lineTo(badgeCenter.dx - 1, badgeCenter.dy + 5);
    checkPath.lineTo(badgeCenter.dx + 6, badgeCenter.dy - 4);
    canvas.drawPath(checkPath, whiteLinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =========================================================================
// SCREEN 3 GRAPHIC: Invoice Sheet with Circular (+) Plus Badge & Ground Ring
// =========================================================================
class _InvoicePaymentGraphic extends StatelessWidget {
  const _InvoicePaymentGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(140, 140),
      painter: _InvoicePaymentPainter(),
    );
  }
}

class _InvoicePaymentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final whiteLinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinWhitePaint = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final sheetFillPaint = Paint()
      ..color = const Color(0x35E0F2FE)
      ..style = PaintingStyle.fill;

    // 1. Bottom Elliptical Ring (Ground platform)
    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.90),
      width: w * 0.88,
      height: h * 0.16,
    );
    canvas.drawOval(ovalRect, whiteLinePaint);

    // 2. Invoice Document Sheet
    final docRect = Rect.fromLTWH(w * 0.25, h * 0.22, w * 0.50, h * 0.66);
    final docRRect = RRect.fromRectAndRadius(docRect, const Radius.circular(16));
    canvas.drawRRect(docRRect, sheetFillPaint);
    canvas.drawRRect(docRRect, whiteLinePaint);

    // 3. Document Placeholder Text Lines
    canvas.drawLine(Offset(w * 0.33, h * 0.44), Offset(w * 0.58, h * 0.44), thinWhitePaint);
    canvas.drawLine(Offset(w * 0.33, h * 0.53), Offset(w * 0.52, h * 0.53), thinWhitePaint);
    canvas.drawLine(Offset(w * 0.33, h * 0.62), Offset(w * 0.45, h * 0.62), thinWhitePaint);
    canvas.drawLine(Offset(w * 0.33, h * 0.71), Offset(w * 0.65, h * 0.71), thinWhitePaint);

    // 4. Circular Plus (+) Badge on top-right of the document
    final badgeCenter = Offset(w * 0.70, h * 0.25);
    final badgeRadius = w * 0.11;

    final badgeFill = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(badgeCenter, badgeRadius, badgeFill);
    canvas.drawCircle(badgeCenter, badgeRadius, whiteLinePaint);

    // Plus (+) sign inside badge
    final plusSize = badgeRadius * 0.55;
    canvas.drawLine(
      Offset(badgeCenter.dx - plusSize, badgeCenter.dy),
      Offset(badgeCenter.dx + plusSize, badgeCenter.dy),
      whiteLinePaint,
    );
    canvas.drawLine(
      Offset(badgeCenter.dx, badgeCenter.dy - plusSize),
      Offset(badgeCenter.dx, badgeCenter.dy + plusSize),
      whiteLinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =========================================================================
// SCREEN 4 GRAPHIC: Ticket Sheet with Central (✓) Checkmark Badge & Ground Ring
// =========================================================================
class _MaintenanceTicketGraphic extends StatelessWidget {
  const _MaintenanceTicketGraphic({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(140, 140),
      painter: _MaintenanceTicketPainter(),
    );
  }
}

class _MaintenanceTicketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final whiteLinePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinWhitePaint = Paint()
      ..color = Colors.white.withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final sheetFillPaint = Paint()
      ..color = const Color(0x35E0F2FE)
      ..style = PaintingStyle.fill;

    // 1. Bottom Elliptical Ring (Ground platform)
    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.90),
      width: w * 0.88,
      height: h * 0.16,
    );
    canvas.drawOval(ovalRect, whiteLinePaint);

    // 2. Ticket / Report Document Sheet
    final docRect = Rect.fromLTWH(w * 0.25, h * 0.24, w * 0.50, h * 0.64);
    final docRRect = RRect.fromRectAndRadius(docRect, const Radius.circular(16));
    canvas.drawRRect(docRRect, sheetFillPaint);
    canvas.drawRRect(docRRect, whiteLinePaint);

    // 3. Document Header Lines above the check badge
    canvas.drawLine(Offset(w * 0.33, h * 0.35), Offset(w * 0.67, h * 0.35), thinWhitePaint);
    canvas.drawLine(Offset(w * 0.33, h * 0.43), Offset(w * 0.55, h * 0.43), thinWhitePaint);

    // 4. Large Circular Checkmark Badge in the Center
    final badgeCenter = Offset(w * 0.50, h * 0.60);
    final badgeRadius = w * 0.12;

    final badgeFill = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(badgeCenter, badgeRadius, badgeFill);
    canvas.drawCircle(badgeCenter, badgeRadius, whiteLinePaint);

    // Prominent Checkmark inside badge
    final checkPath = Path();
    checkPath.moveTo(badgeCenter.dx - 8, badgeCenter.dy);
    checkPath.lineTo(badgeCenter.dx - 2, badgeCenter.dy + 6);
    checkPath.lineTo(badgeCenter.dx + 8, badgeCenter.dy - 5);
    canvas.drawPath(checkPath, whiteLinePaint);

    // Bottom line below badge
    canvas.drawLine(Offset(w * 0.33, h * 0.77), Offset(w * 0.67, h * 0.77), thinWhitePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
