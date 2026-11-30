import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:stocktech/app/navigation/main_navigation_shell.dart';
import 'package:stocktech/app/router/app_routes.dart';
import 'package:stocktech/core/theme/app_theme.dart';
import 'package:stocktech/features/home/presentation/widgets/dashboard_header.dart';
import 'package:stocktech/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:stocktech/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:stocktech/features/profile/presentation/pages/profile_page.dart';
import 'package:stocktech/features/profile/presentation/providers/profile_providers.dart';

class _OfflineProfileRemoteDataSource extends ProfileRemoteDataSource {
  _OfflineProfileRemoteDataSource()
    : super(dio: Dio(), getAccessToken: () async => null);
}

GoRouter _buildTestRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => Scaffold(
                  body: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: DashboardHeader(
                        initials: 'AD',
                        onProfileTap: () => context.push(AppRoutes.profile),
                        onNotificationTap: () {},
                      ),
                    ),
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ProfilePage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.market,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.aiAnalysis,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.strategyLab,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.watchlist,
                builder: (context, state) => const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const Scaffold(body: Text('Login Page')),
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'tapping Home avatar navigates to Profile page while keeping 5 bottom tabs',
    (tester) async {
      final router = _buildTestRouter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRemoteDataSourceProvider.overrideWithValue(
              _OfflineProfileRemoteDataSource(),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_profile_avatar')), findsOneWidget);
      expect(find.text('AD'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_profile_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('PREFERENSI AI'), findsOneWidget);
      expect(find.text('NOTIFIKASI'), findsOneWidget);
      expect(find.text('Masuk untuk menyinkronkan profil'), findsOneWidget);

      // 5 bottom navigation tabs remain visible on nested /home/profile route
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Pasar'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
      expect(find.text('Strategi'), findsOneWidget);
      expect(find.text('Watchlist'), findsOneWidget);
    },
  );

  testWidgets('toggling a notification switch persists to SharedPreferences', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRemoteDataSourceProvider.overrideWithValue(
            _OfflineProfileRemoteDataSource(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.darkTheme, home: const ProfilePage()),
      ),
    );
    await tester.pumpAndSettle();

    final newsSwitchFinder = find.byKey(const Key('switch_issuer_news'));
    await tester.ensureVisible(newsSwitchFinder);
    await tester.pumpAndSettle();

    Switch newsSwitch = tester.widget<Switch>(newsSwitchFinder);
    expect(newsSwitch.value, isFalse);

    await tester.tap(newsSwitchFinder);
    await tester.pumpAndSettle();

    newsSwitch = tester.widget<Switch>(newsSwitchFinder);
    expect(newsSwitch.value, isTrue);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(ProfileLocalDataSource.cacheKey);
    expect(raw, isNotNull);

    final decoded = jsonDecode(raw!) as Map<String, dynamic>;
    final notifications = decoded['notifications'] as Map<String, dynamic>;
    expect(notifications['issuer_news'], isTrue);

    // Biometric switch must be disabled and honest
    final biometricFinder = find.byKey(const Key('switch_biometric'));
    await tester.ensureVisible(biometricFinder);
    await tester.pumpAndSettle();
    final biometricSwitch = tester.widget<Switch>(biometricFinder);
    expect(biometricSwitch.value, isFalse);
    expect(biometricSwitch.onChanged, isNull);
    expect(find.text('Belum tersedia di versi ini'), findsOneWidget);
  });
}
