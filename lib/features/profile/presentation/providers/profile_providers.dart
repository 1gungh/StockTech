import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../onboarding/domain/entities/risk_profile.dart';
import '../../data/datasources/profile_local_data_source.dart';
import '../../data/datasources/profile_remote_data_source.dart';
import '../../domain/entities/user_profile.dart';

class ProfileState {
  final UserProfileData profile;
  final bool isLoading;
  final bool isSynced;
  final bool showSignInBanner;

  const ProfileState({
    this.profile = const UserProfileData(),
    this.isLoading = false,
    this.isSynced = false,
    this.showSignInBanner = false,
  });

  ProfileState copyWith({
    UserProfileData? profile,
    bool? isLoading,
    bool? isSynced,
    bool? showSignInBanner,
  }) {
    return ProfileState(
      profile: profile ?? this.profile,
      isLoading: isLoading ?? this.isLoading,
      isSynced: isSynced ?? this.isSynced,
      showSignInBanner: showSignInBanner ?? this.showSignInBanner,
    );
  }
}

final profileLocalDataSourceProvider = Provider<ProfileLocalDataSource>((ref) {
  return const ProfileLocalDataSource();
});

final profileRemoteDataSourceProvider = Provider<ProfileRemoteDataSource>((
  ref,
) {
  final dio = ApiClient.create();
  ref.onDispose(dio.close);
  return ProfileRemoteDataSource(
    dio: dio,
    getAccessToken: ref.watch(authLocalDataSourceProvider).getAccessToken,
  );
});

final profileControllerProvider =
    StateNotifierProvider<ProfileController, ProfileState>((ref) {
      final authUser = ref.watch(authControllerProvider).user;
      final controller = ProfileController(
        localDataSource: ref.watch(profileLocalDataSourceProvider),
        remoteDataSource: ref.watch(profileRemoteDataSourceProvider),
        fallbackDisplayName: authUser?.displayName,
        fallbackEmail: authUser?.email,
      );
      controller.loadProfile();
      return controller;
    });

class ProfileController extends StateNotifier<ProfileState> {
  static const String syncFailureMessage =
      'Disimpan di perangkat; sinkronisasi server gagal';

  final ProfileLocalDataSource localDataSource;
  final ProfileRemoteDataSource remoteDataSource;
  final String? fallbackDisplayName;
  final String? fallbackEmail;

  ProfileController({
    required this.localDataSource,
    required this.remoteDataSource,
    this.fallbackDisplayName,
    this.fallbackEmail,
  }) : super(
         ProfileState(
           profile: UserProfileData(
             displayName:
                 (fallbackDisplayName != null &&
                     fallbackDisplayName.trim().isNotEmpty)
                 ? fallbackDisplayName.trim()
                 : 'Investor StockTech',
             email: fallbackEmail?.trim() ?? '',
           ),
           isLoading: true,
         ),
       );

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true);

    final cached = await localDataSource.loadProfile();
    if (!mounted) return;

    if (cached != null) {
      final merged = cached.copyWith(
        displayName:
            cached.displayName == 'Investor StockTech' &&
                fallbackDisplayName != null &&
                fallbackDisplayName!.trim().isNotEmpty
            ? fallbackDisplayName!.trim()
            : cached.displayName,
        email:
            cached.email.isEmpty &&
                fallbackEmail != null &&
                fallbackEmail!.trim().isNotEmpty
            ? fallbackEmail!.trim()
            : cached.email,
      );
      state = state.copyWith(profile: merged);
    }

    final hasToken = await remoteDataSource.hasAccessToken();
    if (!mounted) return;

    if (!hasToken) {
      state = state.copyWith(
        isLoading: false,
        isSynced: false,
        showSignInBanner: true,
      );
      return;
    }

    try {
      final remoteProfile = await remoteDataSource.getProfile();
      if (!mounted) return;

      await localDataSource.saveProfile(remoteProfile);
      if (!mounted) return;

      state = state.copyWith(
        profile: remoteProfile,
        isLoading: false,
        isSynced: true,
        showSignInBanner: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        isSynced: false,
        showSignInBanner: true,
      );
    }
  }

  /// Returns `true` if synced to server (or no server call needed),
  /// `false` if saved locally only because server sync failed.
  Future<bool> updateDisplayName(String displayName) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return true;

    final updated = state.profile.copyWith(displayName: trimmed);
    state = state.copyWith(profile: updated);
    await localDataSource.saveProfile(updated);

    return _syncToServer(() async {
      final serverProfile = await remoteDataSource.updateDisplayName(trimmed);
      if (serverProfile != null && mounted) {
        final merged = updated.copyWith(
          id: serverProfile.id.isNotEmpty ? serverProfile.id : updated.id,
          displayName: serverProfile.displayName,
          email: serverProfile.email.isNotEmpty
              ? serverProfile.email
              : updated.email,
        );
        state = state.copyWith(profile: merged);
        await localDataSource.saveProfile(merged);
      }
    });
  }

  Future<bool> updateRiskTolerance(RiskTolerance riskTolerance) async {
    final updated = state.profile.copyWith(riskTolerance: riskTolerance);
    state = state.copyWith(profile: updated);
    await localDataSource.saveProfile(updated);

    return _syncToServer(
      () => remoteDataSource.updateRiskTolerance(riskTolerance),
    );
  }

  Future<bool> updateHorizon(ProfileHorizon horizon) async {
    final updated = state.profile.copyWith(investmentHorizon: horizon);
    state = state.copyWith(profile: updated);
    await localDataSource.saveProfile(updated);

    return _syncToServer(
      () => remoteDataSource.updatePreferences(investmentHorizon: horizon),
    );
  }

  Future<bool> updateStrategyMode(StrategyMode mode) async {
    final updated = state.profile.copyWith(strategyMode: mode);
    state = state.copyWith(profile: updated);
    await localDataSource.saveProfile(updated);

    return _syncToServer(
      () => remoteDataSource.updatePreferences(strategyMode: mode),
    );
  }

  Future<bool> updateNotification({
    bool? watchlistSignal,
    bool? predictionDone,
    bool? issuerNews,
  }) async {
    final nextNotifications = state.profile.notifications.copyWith(
      watchlistSignal: watchlistSignal,
      predictionDone: predictionDone,
      issuerNews: issuerNews,
    );
    final updated = state.profile.copyWith(notifications: nextNotifications);
    state = state.copyWith(profile: updated);
    await localDataSource.saveProfile(updated);

    return _syncToServer(
      () => remoteDataSource.updateNotifications(nextNotifications),
    );
  }

  Future<bool> _syncToServer(Future<void> Function() action) async {
    final hasToken = await remoteDataSource.hasAccessToken();
    if (!hasToken) {
      return false;
    }

    try {
      await action();
      if (mounted) {
        state = state.copyWith(isSynced: true, showSignInBanner: false);
      }
      return true;
    } catch (_) {
      if (mounted) {
        state = state.copyWith(isSynced: false);
      }
      return false;
    }
  }
}
