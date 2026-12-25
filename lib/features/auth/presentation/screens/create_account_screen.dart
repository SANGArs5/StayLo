import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';

/// Screen: Create Account
/// - All fields now have clean icons BEFORE the text (prefix icons):
///     1. Email address (mail icon before)
///     2. Phone number (phone icon before)
///     3. Full name (person icon before)
///     4. Username (user / @ icon before)
///     5. Password (lock icon before + eye visibility toggle after)
/// - Completely removed "continue with", Google, Apple, and Continue as Guest
/// - Primary cyan-blue pill button: "Create account"
/// - Footer link: "Already have an account? Sign in"
class CreateAccountScreen extends StatefulWidget {
  final String? initialRole;

  const CreateAccountScreen({
    super.key,
    this.initialRole,
  });

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final AuthRepository _authRepository = AuthRepository();

  bool _obscurePassword = true;
  bool _isLoading = false;
  late String _role;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole ?? 'renter';
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _fullNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
        ),
        backgroundColor: const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _onCreateAccount() async {
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final fullName = _fullNameController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    // Client-side validations
    if (email.isEmpty) {
      _showError('Please enter your email address.');
      return;
    }
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    if (!emailRegex.hasMatch(email)) {
      _showError('Please enter a valid email address.');
      return;
    }
    if (phone.isEmpty) {
      _showError('Please enter your phone number.');
      return;
    }
    if (fullName.isEmpty) {
      _showError('Please enter your full name.');
      return;
    }
    if (username.isEmpty || username.length < 3) {
      _showError('Username must be at least 3 characters.');
      return;
    }
    if (password.isEmpty || password.length < 8) {
      _showError('Password must be at least 8 characters.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authResponse = await _authRepository.register(
        email: email,
        phoneNumber: phone,
        fullName: fullName,
        username: username,
        password: password,
        role: _role,
      );

      if (!mounted) return;

      final targetRoute = authResponse.user.isLandlord
          ? AppRoutes.landlordHome
          : AppRoutes.renterHome;

      Navigator.pushNamedAndRemoveUntil(
        context,
        targetRoute,
        (route) => false,
      );
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to create account. Please check your network and try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onSignIn() {
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.signIn,
      arguments: {'role': _role},
    );
  }

  @override
  Widget build(BuildContext context) {
    // Extract route arguments if passed
    final routeArgs =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (routeArgs != null && routeArgs.containsKey('role')) {
      _role = routeArgs['role']?.toString() ?? 'renter';
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.authHeaderGradient,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // --- Top Bar: Back Button ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: AppColors.textPrimary,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.85),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),

              // --- Centered Official StayLo Logo ---
              const SizedBox(height: 6),
              const Center(
                child: StayLoLogo(size: 85),
              ),
              const SizedBox(height: 20),

              // --- Bottom White Sheet Card ---
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32.0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 24,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 14.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Drag Handle Notch
                        Center(
                          child: Container(
                            width: 44,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(3.0),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18.0),

                        // Title: "Create account"
                        const Text(
                          AppStrings.createAccountTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30.0,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 24.0),

                        // 1. Email address (with mail icon before)
                        AuthTextField(
                          controller: _emailController,
                          hintText: AppStrings.emailAddress,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(
                            Icons.mail_outline_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        // 2. Phone number (with phone icon before)
                        AuthTextField(
                          controller: _phoneController,
                          hintText: AppStrings.phoneNumber,
                          keyboardType: TextInputType.phone,
                          prefixIcon: const Icon(
                            Icons.phone_outlined,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        // 3. Full name (with person icon before)
                        AuthTextField(
                          controller: _fullNameController,
                          hintText: AppStrings.fullName,
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        // 4. Username (with @ / user icon before)
                        AuthTextField(
                          controller: _usernameController,
                          hintText: AppStrings.username,
                          prefixIcon: const Icon(
                            Icons.alternate_email_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        // 5. Password (with lock icon before + eye visibility toggle after)
                        AuthTextField(
                          controller: _passwordController,
                          hintText: AppStrings.password,
                          obscureText: _obscurePassword,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                            color: Color(0xFF64748B),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                              color: const Color(0xFF64748B),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),

                        const SizedBox(height: 26.0),

                        // Primary "Create account" Pill Button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _onCreateAccount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: AppColors.primary.withOpacity(0.6),
                              elevation: 2,
                              shadowColor: AppColors.primary.withOpacity(0.4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30.0),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    AppStrings.createAccountTitle,
                                    style: TextStyle(
                                      fontSize: 16.0,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 24.0),

                        // Bottom Link: "Already have an account? Sign in"
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              AppStrings.alreadyHaveAccount,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            GestureDetector(
                              onTap: _onSignIn,
                              child: const Text(
                                'Sign in',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0091CF),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18.0),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
