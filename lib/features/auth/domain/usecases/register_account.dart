import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class RegisterAccount {
  final AuthRepository repository;

  const RegisterAccount(this.repository);

  Future<AuthSession> call({
    required String displayName,
    required String email,
    required String password,
  }) {
    return repository.register(
      displayName: displayName,
      email: email,
      password: password,
    );
  }
}
