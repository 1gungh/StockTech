import '../models/auth_session_model.dart';
import '../models/auth_tokens_model.dart';
import '../models/auth_user_model.dart';

abstract interface class AuthRemoteDataSource {
  Future<AuthSessionModel> signIn({
    required String email,
    required String password,
  });

  Future<AuthSessionModel> register({
    required String displayName,
    required String email,
    required String password,
  });

  Future<AuthSessionModel> signInWithGoogle({required String idToken});

  Future<AuthUserModel> getCurrentUser({required String accessToken});

  Future<AuthTokensModel> refreshToken({required String refreshToken});

  Future<void> signOut({required String refreshToken});
}
