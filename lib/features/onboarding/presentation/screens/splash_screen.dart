import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/repositories/auth_repository.dart';

/// StayLo Splash / Loading Screen
///
/// Clean, minimal, modern aesthetic matching StayLo branding:
/// - Luminous soft ambient background with subtle celestial arcs & floating light dots
/// - Breathing concentric ripple rings with smooth orbiting bead
/// - Ceramic white center medallion disc with gentle cyan bloom shadow
/// - Clean, minimal "StayLo" brand typography in the center (no house/sparkle graphic)
/// - Sleek animated shimmer loading progress bar at the bottom
/// - Tagline: "A little less waiting. A little more living."
/// - Automated session check & smooth transition to dashboard or onboarding
class SplashScreen extends StatefulWidget {
  final Duration duration;
  final String nextRoute;

  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 1800),
    this.nextRoute = AppRoutes.onboarding,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _ringAnimation;

  late final AnimationController _orbitController;
  late final AnimationController _shimmerController;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  late final Future<String> _targetRouteFuture;
  Timer? _navigationTimer;
  bool _minDurationElapsed = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    // 1. Subtle breathing pulse for the medallion disc and rings
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOutSine,
      ),
    );

    _ringAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    // 2. Orbiting satellite light bead on the concentric ring
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    )..repeat();

    // 3. Shimmer loading bar animation
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    // 4. Smooth fade-in entrance
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );

    // Check flutter_secure_storage / validate saved session in the background
    _targetRouteFuture = _resolveTargetRoute();

    // Keep the splash screen visible for a smooth minimum duration (~1.8s)
    _navigationTimer = Timer(widget.duration, () {
      _minDurationElapsed = true;
      _navigateToNext();
    });
  }

  Future<String> _resolveTargetRoute() async {
    try {
      final user = await AuthRepository().validateSavedSession();
      if (user != null) {
        return user.isLandlord ? AppRoutes.landlordHome : AppRoutes.renterHome;
      }
    } catch (_) {
      // Clean fallback on storage/validation exception
    }
    return widget.nextRoute;
  }

  Future<void> _navigateToNext({bool force = false}) async {
    if (!mounted || _hasNavigated) return;
    if (!force && !_minDurationElapsed) return;
    _hasNavigated = true;

    String targetRoute = widget.nextRoute;
    try {
      targetRoute = await _targetRouteFuture;
    } catch (_) {
      targetRoute = widget.nextRoute;
    }

    if (mounted) {
      Navigator.of(context).pushReplacementNamed(targetRoute);
    }
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _pulseController.dispose();
    _orbitController.dispose();
    _shimmerController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _navigateToNext(force: true),
        child: Stack(
          children: [
            // 1. Ambient Background Gradient
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF8FAFC),
                    Color(0xFFF0F7FC),
                    Color(0xFFE8F3FA),
                  ],
                ),
              ),
            ),

            // 2. Subtle Celestial Arcs & Ambient Satellite Dots
            CustomPaint(
              size: Size.infinite,
              painter: _CelestialBackgroundPainter(),
            ),

            // 3. Center Breathing Concentric Rings with Minimal StayLo Typography Medallion
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _pulseAnimation,
                    _ringAnimation,
                    _orbitController,
                  ]),
                  builder: (context, child) {
                    return ScaleTransition(
                      scale: _pulseAnimation,
                      child: SizedBox(
                        width: 280,
                        height: 280,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outermost Ripple Ring
                            Container(
                              width: 220 * _ringAnimation.value,
                              height: 220 * _ringAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF009FD6).withValues(alpha: 0.08),
                                  width: 1.0,
                                ),
                              ),
                            ),

                            // Middle Concentric Orbit Ring
                            Container(
                              width: 168 * _ringAnimation.value,
                              height: 168 * _ringAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF009FD6).withValues(alpha: 0.16),
                                  width: 1.0,
                                ),
                              ),
                            ),

                            // Orbiting Light Satellite Bead
                            Transform.rotate(
                              angle: _orbitController.value * 2 * math.pi,
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Container(
                                  margin: EdgeInsets.only(
                                    top: 140 - (84 * _ringAnimation.value) - 3.5,
                                  ),
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF009FD6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF009FD6).withValues(alpha: 0.5),
                                        blurRadius: 5,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Inner Accent Ring
                            Container(
                              width: 126,
                              height: 126,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF009FD6).withValues(alpha: 0.22),
                                  width: 1.2,
                                ),
                              ),
                            ),

                            // Ceramic White Center Medallion Disc
                            Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0).withValues(alpha: 0.9),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  // Ambient primary cyan bloom
                                  BoxShadow(
                                    color: const Color(0xFF009FD6).withValues(alpha: 0.15),
                                    blurRadius: 28,
                                    spreadRadius: 4,
                                    offset: const Offset(0, 3),
                                  ),
                                  // Soft depth shadow
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Center(
                                // Clean, minimal StayLo brand typography
                                child: RichText(
                                  textAlign: TextAlign.center,
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Stay',
                                        style: TextStyle(
                                          fontSize: 22.0,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Lo',
                                        style: TextStyle(
                                          fontSize: 22.0,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // 4. Bottom Section: Shimmer Progress Indicator + Tagline
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Shimmer Progress Bar
                      _AnimatedShimmerProgressBar(
                        controller: _shimmerController,
                      ),
                      const SizedBox(height: 18.0),

                      // Faithful Tagline from user's screenshot
                      const Text(
                        'A little less waiting. A little more living.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle Animated Shimmer Progress Bar at screen bottom
class _AnimatedShimmerProgressBar extends StatelessWidget {
  final AnimationController controller;

  const _AnimatedShimmerProgressBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Container(
          width: 80,
          height: 3.5,
          decoration: BoxDecoration(
            color: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(2.0),
          ),
          clipBehavior: Clip.antiAlias,
          child: Align(
            alignment: Alignment(-1.5 + (controller.value * 3.0), 0.0),
            child: Container(
              width: 32,
              height: 3.5,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2.0),
                gradient: const LinearGradient(
                  colors: [
                    Color(0x00009FD6),
                    Color(0xFF009FD6),
                    Color(0x00009FD6),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Subtle celestial arcs and soft orbital dots matching user screenshot
class _CelestialBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final arcPaint = Paint()
      ..color = const Color(0xFF009FD6).withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final dotPaint = Paint()
      ..color = const Color(0xFF009FD6).withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    // Draw large top-right arc
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.9, size.height * 0.15),
        radius: size.width * 0.65,
      ),
      0,
      math.pi * 2,
      false,
      arcPaint,
    );

    // Draw large bottom-left arc
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.1, size.height * 0.85),
        radius: size.width * 0.75,
      ),
      0,
      math.pi * 2,
      false,
      arcPaint,
    );

    // Draw satellite dots matching screenshot positioning
    canvas.drawCircle(Offset(size.width * 0.29, size.height * 0.29), 2.5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.84, size.height * 0.35), 2.2, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.79, size.height * 0.575), 3.0, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.75, size.height * 0.89), 2.8, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.17, size.height * 0.84), 2.2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
