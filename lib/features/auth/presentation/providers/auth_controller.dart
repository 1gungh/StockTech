import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/register_account.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_in_with_google.dart';
import '../../domain/usecases/sign_out.dart';

import 'auth_state.dart';

class AuthController extends StateNotifier<AuthState> {
  final SignIn signInUseCase;
  final RegisterAccount registerAccountUseCase;
  final SignInWithGoogle signInWithGoogleUseCase;
  final SignOut signOutUseCase;
  final GetCurrentUser getCurrentUserUseCase;

  AuthController({
    required this.signInUseCase,
    required this.registerAccountUseCase,
    required this.signInWithGoogleUseCase,
    required this.signOutUseCase,
    required this.getCurrentUserUseCase,
  }) : super(const AuthState());

  Future<bool> signIn({required String email, required String password}) async {
    state = const AuthState(status: AuthStatus.loading);

    try {
      final session = await signInUseCase(
        email: email.trim(),
        password: password,
      );

      state = AuthState(status: AuthStatus.authenticated, user: session.user);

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
    state = const AuthState(status: AuthStatus.loading);

    try {
      final session = await registerAccountUseCase(
        displayName: displayName.trim(),
        email: email.trim(),
        password: password,
      );

      state = AuthState(status: AuthStatus.authenticated, user: session.user);

      return true;
    } catch (error) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: _getErrorMessage(error),
      );

      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthState(status: AuthStatus.loading);

    try {
      final session = await signInWithGoogleUseCase();

      if (session == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);

        return false;
      }

      state = AuthState(status: AuthStatus.authenticated, user: session.user);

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
    state = const AuthState(status: AuthStatus.loading);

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

    state = const AuthState(status: AuthStatus.loading);

    try {
      await signOutUseCase();

      state = const AuthState(status: AuthStatus.unauthenticated);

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
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final requestPath = error.requestOptions.path;

      if (statusCode == 409 && requestPath.endsWith('/auth/google')) {
        return 'Email Google ini sudah terdaftar. '
            'Masuk menggunakan metode akun sebelumnya.';
      }

      if (statusCode == 401 && requestPath.endsWith('/auth/google')) {
        return 'Verifikasi akun Google gagal. '
            'Silakan coba kembali.';
      }

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Tidak dapat terhubung ke server StockTech. '
            'Periksa koneksi internet.';
      }

      if (statusCode == 401) {
        return 'Email atau kata sandi tidak sesuai.';
      }
    }

    if (error is StateError) {
      return error.message.toString();
    }

    return 'Terjadi kesalahan saat memproses autentikasi. '
        'Silakan coba kembali.';
  }
}
