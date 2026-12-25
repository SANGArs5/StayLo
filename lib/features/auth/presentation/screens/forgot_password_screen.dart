import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../widgets/auth_text_field.dart';

/// Complete 3-Step Forgot Password Flow matching the design images:
/// - Step 1: "Forgot password?" + Email address + "Send reset code" (Image 1)
/// - Step 2: "Check your inbox." + Verification code + Resend + "Verify code" (Image 2)
/// - Step 3: "Set a new password." + New Password + Confirm + "Reset password" (Image 3)
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _currentStep = 1; // 1, 2, or 3
  bool _isLoading = false;

  final AuthRepository _authRepository = AuthRepository();

  // Step 1 Controllers
  final TextEditingController _emailController = TextEditingController();

  // Step 2 Controllers
  final TextEditingController _codeController = TextEditingController();

  // Step 3 Controllers
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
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

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _onSendResetCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showError('Please enter your email address.');
      return;
    }
    final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    if (!emailRegex.hasMatch(email)) {
      _showError('Please enter a valid email address.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authRepository.forgotPassword(email);
      if (!mounted) return;
      setState(() {
        _currentStep = 2;
      });
      _showSuccess('Reset code sent to your email.');
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to send reset code. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onVerifyCode() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();

    if (code.isEmpty || code.length != 6) {
      _showError('Please enter the 6-digit verification code.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authRepository.verifyResetCode(email: email, code: code);
      if (!mounted) return;
      setState(() {
        _currentStep = 3;
      });
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Verification failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onResendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showError('Email is required to resend code.');
      return;
    }

    try {
      await _authRepository.forgotPassword(email);
      _showSuccess('Verification code resent!');
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to resend code.');
    }
  }

  Future<void> _onResetPassword() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (newPassword.isEmpty || newPassword.length < 8) {
      _showError('Password must be at least 8 characters.');
      return;
    }
    if (newPassword != confirmPassword) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authRepository.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      if (!mounted) return;
      _showSuccess('Password reset successfully! Please sign in.');
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.signIn,
        (route) => false,
      );
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to reset password. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onBack() {
    if (_currentStep > 1) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE2F3FD),
              Color(0xFFF3F9FD),
              Colors.white,
            ],
            stops: [0.0, 0.35, 0.70],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Top Bar: "< Back to sign in" ---
                InkWell(
                  onTap: _onBack,
                  borderRadius: BorderRadius.circular(8.0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 22,
                          color: Color(0xFF64748B),
                        ),
                        SizedBox(width: 4.0),
                        Text(
                          AppStrings.backToSignIn,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24.0),

                // --- 3-Segment Linear Progress Bar ---
                Row(
                  children: [
                    Expanded(child: _buildProgressBarSegment(stepIndex: 1)),
                    const SizedBox(width: 8.0),
                    Expanded(child: _buildProgressBarSegment(stepIndex: 2)),
                    const SizedBox(width: 8.0),
                    Expanded(child: _buildProgressBarSegment(stepIndex: 3)),
                  ],
                ),

                const SizedBox(height: 32.0),

                // --- White Squircle Icon Badge ---
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      _getStepIcon(_currentStep),
                      size: 26,
                      color: AppColors.primary,
                    ),
                  ),
                ),

                const SizedBox(height: 24.0),

                // --- Eyebrow: "STEP X OF 3" ---
                Text(
                  _getStepEyebrow(_currentStep),
                  style: const TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 10.0),

                // --- Headline ---
                Text(
                  _getStepHeadline(_currentStep),
                  style: const TextStyle(
                    fontSize: 32.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 32.0),

                // --- Animated Step Content ---
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _buildStepContent(_currentStep),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 3-Segment Progress bar matching the images
  Widget _buildProgressBarSegment({required int stepIndex}) {
    final isFilled = _currentStep >= stepIndex;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 4.0,
      decoration: BoxDecoration(
        color: isFilled ? AppColors.primary : const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(2.0),
      ),
    );
  }

  IconData _getStepIcon(int step) {
    switch (step) {
      case 2:
        return Icons.lock_outline_rounded;
      case 3:
        return Icons.verified_user_outlined;
      case 1:
      default:
        return Icons.mail_outline_rounded;
    }
  }

  String _getStepEyebrow(int step) {
    switch (step) {
      case 2:
        return AppStrings.step2Of3;
      case 3:
        return AppStrings.step3Of3;
      case 1:
      default:
        return AppStrings.step1Of3;
    }
  }

  String _getStepHeadline(int step) {
    switch (step) {
      case 2:
        return AppStrings.checkYourInbox;
      case 3:
        return AppStrings.setANewPassword;
      case 1:
      default:
        return AppStrings.forgotPasswordTitle;
    }
  }

  /// Renders step-specific content (Input + Resend + Action button)
  Widget _buildStepContent(int step) {
    switch (step) {
      case 2:
        return _buildStep2();
      case 3:
        return _buildStep3();
      case 1:
      default:
        return _buildStep1();
    }
  }

  /// Step 1: Email Address + "Send reset code" (Image 1)
  Widget _buildStep1() {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTextField(
          controller: _emailController,
          hintText: AppStrings.emailAddress,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 32.0),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _onSendResetCode,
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
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    AppStrings.sendResetCode,
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// Step 2: Verification Code + "Send again" + "Verify code" (Image 2)
  Widget _buildStep2() {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthTextField(
          controller: _codeController,
          hintText: AppStrings.verificationCode,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 18.0),
        // "Didn't receive it? Send again"
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              AppStrings.didNotReceive,
              style: TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64748B),
              ),
            ),
            GestureDetector(
              onTap: _onResendCode,
              child: const Text(
                AppStrings.sendAgain,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0091CF),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28.0),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _onVerifyCode,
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
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    AppStrings.verifyCode,
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  /// Step 3: New Password + Confirm + "Reset password" (Image 3)
  Widget _buildStep3() {
    return Column(
      key: const ValueKey(3),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. New Password (with lock icon + eye toggle)
        AuthTextField(
          controller: _newPasswordController,
          hintText: AppStrings.newPassword,
          obscureText: _obscureNewPassword,
          prefixIcon: const Icon(
            Icons.lock_outline_rounded,
            size: 20,
            color: Color(0xFF64748B),
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureNewPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: const Color(0xFF64748B),
            ),
            onPressed: () {
              setState(() {
                _obscureNewPassword = !_obscureNewPassword;
              });
            },
          ),
        ),
        const SizedBox(height: 14.0),
        // 2. Confirm new password
        AuthTextField(
          controller: _confirmPasswordController,
          hintText: AppStrings.confirmNewPassword,
          obscureText: _obscureConfirmPassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirmPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: const Color(0xFF64748B),
            ),
            onPressed: () {
              setState(() {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              });
            },
          ),
        ),
        const SizedBox(height: 32.0),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _onResetPassword,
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
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    AppStrings.resetPassword,
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

