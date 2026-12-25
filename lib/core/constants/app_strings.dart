/// Centralized text constants for the StayLo application.
class AppStrings {
  AppStrings._();

  // App Identity
  static const String appName = 'StayLo';

  // Common Header Actions
  static const String signIn = 'Sign in';
  static const String continueButton = 'Continue';
  static const String skipIntroduction = 'Skip introduction';

  // --- Onboarding Screen 1 / Slide 0 (Logo card + concentric rings) ---
  static const String onb1Eyebrow = 'WELCOME TO STAYLO';
  static const String onb1Title = 'Room rentals, made\nsimple.';
  static const String onb1Subtitle =
      'Manage your property or your stay, with ease.';

  // --- Onboarding Screen 2 / Slide 1 (Building card + verified check) ---
  static const String onb2Eyebrow = 'WELCOME TO STAYLO';
  static const String onb2Title = 'Every rental, all in one\nplace.';
  static const String onb2Subtitle =
      'Rooms, leases, renters, and updates—organized without the\npaperwork.';

  // --- Onboarding Screen 3 / Slide 2 (Invoice card + transparent payments) ---
  static const String onb3Eyebrow = 'CLEAR & SIMPLE';
  static const String onb3Title = 'Payments that stay\ntransparent.';
  static const String onb3Subtitle =
      'Create invoices, pay by KHQR, upload receipts, and follow\nevery payment.';

  // --- Onboarding Screen 4 / Slide 3 (Maintenance card + landlord/renter choice) ---
  static const String onb4Eyebrow = 'HELP, WITHOUT THE WAIT';
  static const String onb4Title = 'Maintenance made\neasier.';
  static const String onb4Subtitle =
      'Report an issue, add a photo, and track progress from open\nto resolved.';
  static const String imALandlord = "I'm a landlord";
  static const String imARenter = "I'm a renter";
  static const String useExistingAccount = 'Use an existing account';

  // --- Role Selection Screen ---
  static const String howWillYouUse = 'How will you use StayLo?';
  static const String selectRoleSubtitle =
      'Choose how you want to get started. You can change this anytime.';
  static const String renterRoleTitle = 'I am looking to rent';
  static const String renterRoleSubtitle =
      'Discover verified rooms, sign leases digitally, and pay rent with ease.';
  static const String hostRoleTitle = 'I am a property owner';
  static const String hostRoleSubtitle =
      'List rooms, screen tenants, generate digital leases, and track revenue.';

  // --- Auth Screen: Sign In ---
  static const String signInTitle = 'Sign in';
  static const String username = 'Username';
  static const String usernameHint = 'Username or email';
  static const String password = 'Password';
  static const String passwordHint = 'Password';
  static const String roomNumber = 'Room 204';
  static const String roomNumberHint = 'Room / Unit (e.g. Room 204)';
  static const String rememberMe = 'Remember me';
  static const String forgotPassword = 'Forgot password?';
  static const String dontHaveAccount = "Don't have an account? ";

  // --- Auth Screen: Create Account ---
  static const String createAccountTitle = 'Create account';
  static const String emailAddress = 'Email address';
  static const String emailAddressHint = 'Email address';
  static const String phoneNumber = 'Phone number';
  static const String phoneNumberHint = 'Phone number';
  static const String fullName = 'Full name';
  static const String fullNameHint = 'Full name';
  static const String alreadyHaveAccount = 'Already have an account? ';

  // --- Forgot Password Flow (Images 1, 2, 3) ---
  static const String backToSignIn = 'Back to sign in';
  static const String step1Of3 = 'STEP 1 OF 3';
  static const String forgotPasswordTitle = 'Forgot password?';
  static const String sendResetCode = 'Send reset code';

  static const String step2Of3 = 'STEP 2 OF 3';
  static const String checkYourInbox = 'Check your inbox.';
  static const String verificationCode = 'Verification code';
  static const String didNotReceive = "Didn't receive it? ";
  static const String sendAgain = 'Send again';
  static const String verifyCode = 'Verify code';

  static const String step3Of3 = 'STEP 3 OF 3';
  static const String setANewPassword = 'Set a new password.';
  static const String newPassword = 'New Password';
  static const String confirmNewPassword = 'Confirm new password';
  static const String resetPassword = 'Reset password';
}
