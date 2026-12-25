import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/background_gradient.dart';
import '../../../../core/widgets/custom_button.dart';

/// Role Selection Screen (Immediate next screen following onboarding)
/// Allows user to select whether they are looking to rent or listing properties.
class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  // 0: Renter, 1: Property Owner
  int _selectedRole = 0;

  void _onContinue() {
    Navigator.pushNamed(
      context,
      AppRoutes.signIn,
      arguments: {'role': _selectedRole == 0 ? 'RENTER' : 'LANDLORD'},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StayLoBackground(
        child: Padding(
          padding: AppDimensions.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 14.0),

              // Top Bar with Back Button & Brand Logo
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    color: Colors.white,
                    iconSize: 20,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                        side: BorderSide(
                          color: Colors.white.withOpacity(0.25),
                          width: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const Text(
                    AppStrings.appName,
                    style: TextStyle(
                      fontSize: 22.0,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),

              const Spacer(flex: 1),

              // Eyebrow Tag
              Text(
                'GETTING STARTED',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
              const SizedBox(height: 10.0),

              // Title
              const Text(
                AppStrings.howWillYouUse,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30.0,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 10.0),

              // Subtitle
              Text(
                AppStrings.selectRoleSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.85),
                  height: 1.35,
                ),
              ),

              const Spacer(flex: 1),

              // Option 1: Renter Card
              _RoleCard(
                title: AppStrings.renterRoleTitle,
                subtitle: AppStrings.renterRoleSubtitle,
                icon: Icons.home_outlined,
                isSelected: _selectedRole == 0,
                onTap: () => setState(() => _selectedRole = 0),
              ),

              const SizedBox(height: 18.0),

              // Option 2: Host / Property Owner Card
              _RoleCard(
                title: AppStrings.hostRoleTitle,
                subtitle: AppStrings.hostRoleSubtitle,
                icon: Icons.apartment_rounded,
                isSelected: _selectedRole == 1,
                onTap: () => setState(() => _selectedRole = 1),
              ),

              const Spacer(flex: 2),

              // Continue Button
              CustomButton(
                text: AppStrings.continueButton,
                onPressed: _onContinue,
              ),

              const SizedBox(height: 14.0),

              // Already have account prompt
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppStrings.alreadyHaveAccount,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withOpacity(0.85),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.signIn,
                      arguments: {'role': _selectedRole == 0 ? 'RENTER' : 'LANDLORD'},
                    ),
                    child: const Text(
                      AppStrings.signIn,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Glassmorphism selection card for role options
class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24.0),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
            child: Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.22)
                    : Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(24.0),
                border: Border.all(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withOpacity(0.25),
                  width: isSelected ? 2.0 : 1.0,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  // White Squircle Icon Badge
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        icon,
                        color: const Color(0xFF0287BE),
                        size: 28,
                      ),
                    ),
                  ),

                  const SizedBox(width: 16.0),

                  // Text Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withOpacity(0.85),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10.0),

                  // Radio Check Indicator
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? Colors.white : Colors.transparent,
                      border: Border.all(
                        color: Colors.white,
                        width: 2.0,
                      ),
                    ),
                    child: isSelected
                        ? const Center(
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: Color(0xFF0287BE),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

