import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/constants/google_oauth_config.dart';
import '../../../../core/network/api_client.dart';

import '../../data/datasources/auth_local_data_source.dart';
import '../../data/datasources/auth_local_data_source_impl.dart';

import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/datasources/auth_remote_data_source_impl.dart';

import '../../data/datasources/google_auth_data_source.dart';
import '../../data/datasources/google_auth_data_source_impl.dart';

import '../../data/repositories/auth_repository_impl.dart';

import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/register_account.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_in_with_google.dart';
import '../../domain/usecases/sign_out.dart';

import 'auth_controller.dart';
import 'auth_state.dart';

// HTTP Client

final dioProvider = Provider<Dio>((ref) {
  return ApiClient.create();
});

// Secure Storage

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

// Google Authentication

final googleAuthDataSourceProvider = Provider<GoogleAuthDataSource>((ref) {
  return GoogleAuthDataSourceImpl(
    serverClientId: GoogleOAuthConfig.webClientId,
  );
});

// Remote Data Source

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(dio: ref.watch(dioProvider));
});

// Local Data Source

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) {
  return AuthLocalDataSourceImpl(storage: ref.watch(secureStorageProvider));
});

// Repository

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    localDataSource: ref.watch(authLocalDataSourceProvider),
    googleAuthDataSource: ref.watch(googleAuthDataSourceProvider),
  );
});

// Use Cases

final signInProvider = Provider<SignIn>((ref) {
  return SignIn(ref.watch(authRepositoryProvider));
});

final registerAccountProvider = Provider<RegisterAccount>((ref) {
  return RegisterAccount(ref.watch(authRepositoryProvider));
});

final signInWithGoogleProvider = Provider<SignInWithGoogle>((ref) {
  return SignInWithGoogle(ref.watch(authRepositoryProvider));
});

final signOutProvider = Provider<SignOut>((ref) {
  return SignOut(ref.watch(authRepositoryProvider));
});

final getCurrentUserProvider = Provider<GetCurrentUser>((ref) {
  return GetCurrentUser(ref.watch(authRepositoryProvider));
});

// Authentication Controller

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    return AuthController(
      signInUseCase: ref.watch(signInProvider),
      registerAccountUseCase: ref.watch(registerAccountProvider),
      signInWithGoogleUseCase: ref.watch(signInWithGoogleProvider),
      signOutUseCase: ref.watch(signOutProvider),
      getCurrentUserUseCase: ref.watch(getCurrentUserProvider),
    );
  },
);
