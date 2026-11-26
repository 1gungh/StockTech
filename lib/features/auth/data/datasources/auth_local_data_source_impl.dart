import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_local_data_source.dart';

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  static const _accessTokenKey = 'stocktech_access_token';
  static const _refreshTokenKey = 'stocktech_refresh_token';

  final FlutterSecureStorage storage;

  const AuthLocalDataSourceImpl({
    required this.storage,
  });

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await storage.write(
      key: _accessTokenKey,
      value: accessToken,
    );

    await storage.write(
      key: _refreshTokenKey,
      value: refreshToken,
    );
  }

  @override
  Future<String?> getAccessToken() {
    return storage.read(key: _accessTokenKey);
  }

  @override
  Future<String?> getRefreshToken() {
    return storage.read(key: _refreshTokenKey);
  }

  @override
  Future<void> clearTokens() async {
    await storage.delete(key: _accessTokenKey);
    await storage.delete(key: _refreshTokenKey);
  }
}