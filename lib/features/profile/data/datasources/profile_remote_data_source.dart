import 'package:dio/dio.dart';

import '../../../onboarding/domain/entities/risk_profile.dart';
import '../../domain/entities/user_profile.dart';

class ProfileRemoteDataSource {
  final Dio dio;
  final Future<String?> Function() getAccessToken;

  const ProfileRemoteDataSource({
    required this.dio,
    required this.getAccessToken,
  });

  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<UserProfileData> getProfile() async {
    final response = await dio.get<Map<String, dynamic>>(
      '/profile',
      options: await _authorizedOptions(),
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Respons profil kosong.');
    }
    return UserProfileData.fromJson(data);
  }

  Future<UserProfileData?> updateDisplayName(String displayName) async {
    final response = await dio.put<Map<String, dynamic>>(
      '/profile',
      data: {'display_name': displayName.trim()},
      options: await _authorizedOptions(),
    );
    final data = response.data;
    return data == null ? null : UserProfileData.fromJson(data);
  }

  Future<void> updateRiskTolerance(RiskTolerance riskTolerance) async {
    await dio.put<Map<String, dynamic>>(
      '/profile/risk',
      data: {'risk_tolerance': riskTolerance.apiValue},
      options: await _authorizedOptions(),
    );
  }

  Future<void> updatePreferences({
    ProfileHorizon? investmentHorizon,
    StrategyMode? strategyMode,
  }) async {
    final payload = <String, dynamic>{
      if (investmentHorizon != null)
        'investment_horizon': investmentHorizon.code,
      if (strategyMode != null) 'strategy_mode': strategyMode.apiValue,
    };
    if (payload.isEmpty) return;

    await dio.put<Map<String, dynamic>>(
      '/profile/preferences',
      data: payload,
      options: await _authorizedOptions(),
    );
  }

  Future<void> updateNotifications(NotificationSettings notifications) async {
    await dio.put<Map<String, dynamic>>(
      '/profile/notifications',
      data: notifications.toJson(),
      options: await _authorizedOptions(),
    );
  }

  Future<Options> _authorizedOptions() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Masuk untuk menyinkronkan profil.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }
}
