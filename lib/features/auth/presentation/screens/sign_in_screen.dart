import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';

/// Screen 4: Sign In Screen matching the uploaded design (Image 2)
/// with creative, modern, clean touches:
/// - Soft ambient ice-blue gradient header with official StayLo vector logo
/// - Bottom white sheet card with drag handle notch
/// - Title: "Sign in"
/// - Fields: Username, Password (with lock + visibility toggle), and Room number (not pre-filled)
/// - "Remember me" checkbox + "Forgot password?" link
/// - Primary cyan-blue pill button: "Sign in"
/// - Link: "Don't have an account? Create account"
class SignInScreen extends StatefulWidget {
  final String? initialRole;

  const SignInScreen({
    super.key,
    this.initialRole,
  });

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();

  final AuthRepository _authRepository = AuthRepository();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;
  String? _role;

  static String? _normalizeRole(dynamic val) {
    if (val == null) return null;
    final s = val.toString().trim().toUpperCase();
    if (s == 'LANDLORD' || s == 'RENTER') return s;
    return null;
  }

  @override
  void initState() {
    super.initState();
    _role = _normalizeRole(widget.initialRole);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeArgs =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (routeArgs != null && routeArgs.containsKey('role')) {
      final argRole = _normalizeRole(routeArgs['role']);
      if (argRole != null) {
        _role = argRole;
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _roomController.dispose();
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

  Future<void> _onSignIn() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final roomNumber = _roomController.text.trim();

    if (username.isEmpty) {
      _showError('Please enter your username or email.');
      return;
    }
    if (password.isEmpty) {
      _showError('Please enter your password.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authResponse = await _authRepository.login(
        username: username,
        password: password,
        roomNumber: (_role != 'LANDLORD' && roomNumber.isNotEmpty)
            ? roomNumber
            : null,
        rememberMe: _rememberMe,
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
      _showError('Sign in failed. Please check your credentials and try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onCreateAccount() {
    Navigator.pushNamed(
      context,
      AppRoutes.createAccount,
      arguments: {'role': _role ?? 'RENTER'},
    );
  }

  @override
  Widget build(BuildContext context) {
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
                        backgroundColor: Colors.white.withOpacity(0.8),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),

              // --- Centered Official StayLo Logo ---
              const SizedBox(height: 10),
              const Center(
                child: StayLoLogo(size: 90),
              ),
              const SizedBox(height: 24),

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

                        const SizedBox(height: 20.0),

                        // Title: "Sign in"
                        const Text(
                          AppStrings.signInTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30.0,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E293B),
                            letterSpacing: -0.5,
                          ),
                        ),

                        const SizedBox(height: 24.0),

                        // 1. Username Field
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

                        // 2. Password Field (Lock icon + Eye toggle)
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

                        if (_role != 'LANDLORD') ...[
                          const SizedBox(height: 14.0),

                          // 3. Room number Field (House outline icon)
                          AuthTextField(
                            controller: _roomController,
                            hintText: 'Room number',
                            prefixIcon: const Icon(
                              Icons.home_outlined,
                              size: 22,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],

                        const SizedBox(height: 18.0),

                        // "Remember me" Checkbox & "Forgot password?" Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Custom Checkbox + Label
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _rememberMe = !_rememberMe;
                                });
                              },
                              borderRadius: BorderRadius.circular(6.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: _rememberMe
                                          ? AppColors.primary
                                          : Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(6.0),
                                      border: Border.all(
                                        color: _rememberMe
                                            ? AppColors.primary
                                            : const Color(0xFFCBD5E1),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: _rememberMe
                                        ? const Center(
                                            child: Icon(
                                              Icons.check,
                                              size: 15,
                                              color: Colors.white,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8.0),
                                  const Text(
                                    AppStrings.rememberMe,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // "Forgot password?" Link
                            TextButton(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.forgotPassword,
                                );
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                AppStrings.forgotPassword,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0091CF),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24.0),

                        // Primary "Sign in" Pill Button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _onSignIn,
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
                                    AppStrings.signInTitle,
                                    style: TextStyle(
                                      fontSize: 16.0,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 28.0),

                        // Bottom Link: "Don't have an account? Create account"
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              AppStrings.dontHaveAccount,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            GestureDetector(
                              onTap: _onCreateAccount,
                              child: const Text(
                                'Create account',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0091CF),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16.0),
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
