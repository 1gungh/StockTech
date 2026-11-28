import 'package:dio/dio.dart';

import '../models/auth_session_model.dart';
import '../models/auth_tokens_model.dart';
import '../models/auth_user_model.dart';
import 'auth_remote_data_source.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;

  const AuthRemoteDataSourceImpl({required this.dio});

  @override
  Future<AuthSessionModel> signIn({
    required String email,
    required String password,
  }) async {
    final response = await dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );

    return AuthSessionModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<AuthSessionModel> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final response = await dio.post(
      '/auth/register',
      data: {'display_name': displayName, 'email': email, 'password': password},
    );

    return AuthSessionModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<AuthSessionModel> signInWithGoogle({required String idToken}) async {
    final response = await dio.post(
      '/auth/google',
      data: {'id_token': idToken},
    );

    return AuthSessionModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<AuthUserModel> getCurrentUser({required String accessToken}) async {
    final response = await dio.get(
      '/auth/me',
      options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
    );

    return AuthUserModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<AuthTokensModel> refreshToken({required String refreshToken}) async {
    final response = await dio.post(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
    );

    return AuthTokensModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<void> signOut({required String refreshToken}) async {
    await dio.post('/auth/logout', data: {'refresh_token': refreshToken});
  }
}
