import '../../domain/entities/auth_user.dart';

class AuthUserModel {
  final String id;
  final String email;
  final String? displayName;

  const AuthUserModel({
    required this.id,
    required this.email,
    this.displayName,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    return AuthUserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String?,
    );
  }

  factory AuthUserModel.fromEntity(AuthUser user) {
    return AuthUserModel(
      id: user.id,
      email: user.email,
      displayName: user.displayName,
    );
  }

  AuthUser toEntity() {
    return AuthUser(
      id: id,
      email: email,
      displayName: displayName,
    );
  }
}