import 'user_model.dart';

/// Response payload returned by /auth/register and /auth/login
class AuthResponseModel {
  final UserModel user;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;

  AuthResponseModel({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'] as Map<String, dynamic>? ?? {};
    final tokensJson = json['tokens'] as Map<String, dynamic>? ?? {};

    return AuthResponseModel(
      user: UserModel.fromJson(userJson),
      accessToken: tokensJson['accessToken'] as String? ?? '',
      refreshToken: tokensJson['refreshToken'] as String? ?? '',
      expiresIn: tokensJson['expiresIn'] as int? ?? 900,
    );
  }
}
