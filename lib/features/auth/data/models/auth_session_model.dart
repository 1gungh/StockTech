import '../../domain/entities/auth_session.dart';
import 'auth_tokens_model.dart';
import 'auth_user_model.dart';

class AuthSessionModel {
  final AuthUserModel user;
  final AuthTokensModel tokens;

  const AuthSessionModel({
    required this.user,
    required this.tokens,
  });

  factory AuthSessionModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return AuthSessionModel(
      user: AuthUserModel.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      ),
      tokens: AuthTokensModel.fromJson(
        Map<String, dynamic>.from(json['tokens'] as Map),
      ),
    );
  }

  AuthSession toEntity() {
    return AuthSession(
      user: user.toEntity(),
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresIn: tokens.expiresIn,
    );
  }
}