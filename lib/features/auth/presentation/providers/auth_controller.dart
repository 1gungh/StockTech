import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/register_account.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import 'auth_state.dart';

class AuthController extends StateNotifier<AuthState> {
  final SignIn signInUseCase;
  final RegisterAccount registerAccountUseCase;
  final SignOut signOutUseCase;
  final GetCurrentUser getCurrentUserUseCase;

  AuthController({
    required this.signInUseCase,
    required this.registerAccountUseCase,
    required this.signOutUseCase,
    required this.getCurrentUserUseCase,
  }) : super(const AuthState());

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthState(
      status: AuthStatus.loading,
    );

    try {
      final session = await signInUseCase(
        email: email.trim(),
        password: password,
      );

      state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
      );

      return true;
    } catch (error) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    state = const AuthState(
      status: AuthStatus.loading,
    );

    try {
      final session = await registerAccountUseCase(
        displayName: displayName.trim(),
        email: email.trim(),
        password: password,
      );

      state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
      );

      return true;
    } catch (error) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  Future<void> restoreSession() async {
    state = const AuthState(
      status: AuthStatus.loading,
    );

    try {
      final AuthUser? user = await getCurrentUserUseCase();

      state = AuthState(
        status: user == null
            ? AuthStatus.unauthenticated
            : AuthStatus.authenticated,
        user: user,
      );
    } catch (error) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: _getErrorMessage(error),
      );
    }
  }

  Future<bool> signOut() async {
    final currentUser = state.user;

    state = const AuthState(
      status: AuthStatus.loading,
    );

    try {
      await signOutUseCase();

      state = const AuthState(
        status: AuthStatus.unauthenticated,
      );

      return true;
    } catch (error) {
      state = AuthState(
        status: currentUser == null
            ? AuthStatus.unauthenticated
            : AuthStatus.authenticated,
        user: currentUser,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  String _getErrorMessage(Object error) {
    return 'Terjadi kesalahan saat memproses autentikasi. '
        'Periksa koneksi dan coba kembali.';
  }
}