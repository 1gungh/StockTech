import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../datasources/google_auth_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final GoogleAuthDataSource googleAuthDataSource;

  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.googleAuthDataSource,
  });

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final model = await remoteDataSource.signIn(
      email: email,
      password: password,
    );

    final session = model.toEntity();

    await _saveSession(session);

    return session;
  }

  @override
  Future<AuthSession> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final model = await remoteDataSource.register(
      displayName: displayName,
      email: email,
      password: password,
    );

    final session = model.toEntity();

    await _saveSession(session);

    return session;
  }

  @override
  Future<AuthSession?> signInWithGoogle() async {
    final idToken = await googleAuthDataSource.signIn();

    // User cancelled Google account selection.
    if (idToken == null) {
      return null;
    }

    try {
      final model = await remoteDataSource.signInWithGoogle(idToken: idToken);

      final session = model.toEntity();

      await _saveSession(session);

      return session;
    } catch (_) {
      try {
        await googleAuthDataSource.signOut();
      } catch (signOutError) {
        debugPrint('Google sign-out failed: $signOutError');
      }

      rethrow;
    }
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    final accessToken = await localDataSource.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      return null;
    }

    try {
      final user = await remoteDataSource.getCurrentUser(
        accessToken: accessToken,
      );

      return user.toEntity();
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        rethrow;
      }

      return _refreshAndGetUser();
    }
  }

  Future<AuthUser?> _refreshAndGetUser() async {
    final refreshToken = await localDataSource.getRefreshToken();

    if (refreshToken == null || refreshToken.isEmpty) {
      await localDataSource.clearTokens();
      return null;
    }

    try {
      final tokens = await remoteDataSource.refreshToken(
        refreshToken: refreshToken,
      );

      await localDataSource.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );

      final user = await remoteDataSource.getCurrentUser(
        accessToken: tokens.accessToken,
      );

      return user.toEntity();
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await localDataSource.clearTokens();
        return null;
      }

      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    final refreshToken = await localDataSource.getRefreshToken();

    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await remoteDataSource.signOut(refreshToken: refreshToken);
      }
    } on DioException catch (error) {
      debugPrint('Remote logout failed: ${error.message}');
    } finally {
      try {
        await localDataSource.clearTokens();
      } finally {
        try {
          await googleAuthDataSource.signOut();
        } catch (error) {
          debugPrint('Google sign-out failed: $error');
        }
      }
    }
  }

  Future<void> _saveSession(AuthSession session) {
    return localDataSource.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
  }
}
