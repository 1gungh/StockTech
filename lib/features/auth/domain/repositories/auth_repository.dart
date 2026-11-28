import '../entities/auth_session.dart';
import '../entities/auth_user.dart';

abstract interface class AuthRepository {
  Future<AuthSession> signIn({required String email, required String password});

  Future<AuthSession> register({
    required String displayName,
    required String email,
    required String password,
  });

  Future<AuthSession?> signInWithGoogle();

  Future<AuthUser?> getCurrentUser();

  Future<void> signOut();
}
