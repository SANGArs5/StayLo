import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/background_gradient.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../models/onboarding_item.dart';
import '../widgets/onboarding_hero_illustration.dart';
import '../widgets/page_indicator.dart';

/// Complete 4-Screen StayLo Onboarding flow:
/// - Screen 1: "Room rentals, made simple." + StayLo Logo card with glowing rings
/// - Screen 2: "Every rental, all in one place." + Building & Verified badge
/// - Screen 3: "Payments that stay transparent." + Invoice & KHQR badge
/// - Screen 4: "Maintenance made easier." + Dual Role Choice ("I'm a landlord" / "I'm a renter")
/// Followed by the 2 Auth screens (Create account & Sign in)!
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _checkActiveSession();
  }

  Future<void> _checkActiveSession() async {
    try {
      final authRepo = AuthRepository();
      final hasSession = await authRepo.hasActiveSession();
      if (hasSession && mounted) {
        final user = await authRepo.getCachedUser();
        if (user != null && mounted) {
          final target =
              user.isLandlord ? AppRoutes.landlordHome : AppRoutes.renterHome;
          Navigator.of(context).pushReplacementNamed(target);
        }
      }
    } catch (_) {
      // Clean fallback: remain on onboarding screen
    }
  }

  // The 4 exact screens from your design
  final List<OnboardingItem> _slides = const [
    OnboardingItem(
      eyebrow: AppStrings.onb1Eyebrow,
      title: AppStrings.onb1Title,
      subtitle: AppStrings.onb1Subtitle,
    ),
    OnboardingItem(
      eyebrow: AppStrings.onb2Eyebrow,
      title: AppStrings.onb2Title,
      subtitle: AppStrings.onb2Subtitle,
    ),
    OnboardingItem(
      eyebrow: AppStrings.onb3Eyebrow,
      title: AppStrings.onb3Title,
      subtitle: AppStrings.onb3Subtitle,
    ),
    OnboardingItem(
      eyebrow: AppStrings.onb4Eyebrow,
      title: AppStrings.onb4Title,
      subtitle: AppStrings.onb4Subtitle,
    ),
  ];

  void _onContinue() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onSkip() {
    _pageController.animateToPage(
      _slides.length - 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  void _onSignIn() {
    Navigator.pushNamed(context, AppRoutes.signIn);
  }

  void _onSelectRole(String role) {
    Navigator.pushNamed(
      context,
      AppRoutes.createAccount,
      arguments: {'role': role},
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: StayLoBackground(
        child: Column(
          children: [
            // --- Top App Bar: Brand Wordmark & "Sign in" Pill Button ---
            // Visible on screens 2, 3, 4; gently hidden on screen 1 matching your screenshot
            Padding(
              padding: const EdgeInsets.only(
                left: 24.0,
                right: 24.0,
                top: 14.0,
                bottom: 8.0,
              ),
              child: SizedBox(
                height: 40.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: _currentPage == 0 ? 0.0 : 1.0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // "StayLo" Wordmark
                      const Text(
                        AppStrings.appName,
                        style: TextStyle(
                          fontSize: 24.0,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),

                      // "Sign in" capsule pill button
                      InkWell(
                        onTap: _currentPage == 0 ? null : _onSignIn,
                        borderRadius: BorderRadius.circular(24.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18.0,
                            vertical: 7.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(24.0),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.35),
                              width: 1.0,
                            ),
                          ),
                          child: const Text(
                            AppStrings.signIn,
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // --- Full Screen Interactive PageView (Hero Illustration + Content) ---
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Column(
                    children: [
                      const Spacer(flex: 1),

                      // Centerpiece Hero Illustration for this exact screen
                      OnboardingHeroIllustration(
                        slideIndex: index,
                      ),

                      const Spacer(flex: 2),

                      // Text Content (Eyebrow + Title + Subtitle)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Eyebrow tag
                            Text(
                              slide.eyebrow,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.0,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                            const SizedBox(height: 12.0),

                            // Main Headline
                            Text(
                              slide.title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 32.0,
                                fontWeight: FontWeight.w700,
                                height: 1.16,
                                letterSpacing: -0.5,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 12.0),

                            // Subtitle
                            Text(
                              slide.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w400,
                                height: 1.35,
                                color: Colors.white.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 1),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 16.0),

            // --- 4-Step Animated Page Indicator ---
            PageIndicator(
              count: _slides.length,
              currentIndex: _currentPage,
            ),

            const SizedBox(height: 24.0),

            // --- Bottom Controls ---
            // Screens 1, 2, 3: [ Continue ] + "Skip introduction"
            // Screen 4: [ I'm a landlord ] [ I'm a renter ] + "Use an existing account"
            Padding(
              padding: AppDimensions.screenPadding,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: isLastPage
                    ? _buildScreen4Actions()
                    : _buildStandardActions(),
              ),
            ),

            const SizedBox(height: 8.0),
          ],
        ),
      ),
    );
  }

  /// Controls for Screens 1, 2, 3
  Widget _buildStandardActions() {
    return Column(
      key: const ValueKey('standard_actions'),
      children: [
        CustomButton(
          text: AppStrings.continueButton,
          onPressed: _onContinue,
        ),
        const SizedBox(height: 14.0),
        TextButton(
          onPressed: _onSkip,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white.withOpacity(0.85),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 6.0,
            ),
          ),
          child: const Text(
            AppStrings.skipIntroduction,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  /// Controls for Screen 4: Dual Role Selection Buttons + "Use an existing account"
  Widget _buildScreen4Actions() {
    return Column(
      key: const ValueKey('screen4_actions'),
      children: [
        Row(
          children: [
            // "I'm a landlord" - solid white pill button
            Expanded(
              child: SizedBox(
                height: AppDimensions.buttonHeight,
                child: ElevatedButton(
                  onPressed: () => _onSelectRole('landlord'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.primary,
                    elevation: 2,
                    shadowColor: Colors.black.withOpacity(0.12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                    ),
                  ),
                  child: const Text(
                    AppStrings.imALandlord,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF027BAF),
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12.0),

            // "I'm a renter" - translucent pill button with white border
            Expanded(
              child: SizedBox(
                height: AppDimensions.buttonHeight,
                child: OutlinedButton(
                  onPressed: () => _onSelectRole('renter'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.12),
                    foregroundColor: Colors.white,
                    side: BorderSide(
                      color: Colors.white.withOpacity(0.40),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
                    ),
                  ),
                  child: const Text(
                    AppStrings.imARenter,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14.0),

        // "Use an existing account" text button
        TextButton(
          onPressed: _onSignIn,
          style: TextButton.styleFrom(
            foregroundColor: Colors.white.withOpacity(0.85),
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 6.0,
            ),
          ),
          child: const Text(
            AppStrings.useExistingAccount,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
