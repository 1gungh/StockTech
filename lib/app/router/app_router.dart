import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Core
import '../../core/theme/app_colors.dart';

// Shared
import '../../shared/widgets/feature_placeholder_page.dart';

// Splash
import '../../features/splash/presentation/pages/splash_page.dart';

// Onboarding
import '../../features/onboarding/domain/entities/risk_profile.dart';
import '../../features/onboarding/presentation/pages/welcome_page.dart';
import '../../features/onboarding/presentation/pages/risk_profile_page.dart';
import '../../features/onboarding/presentation/pages/risk_profile_review_page.dart';

// Authentication
import '../../features/auth/presentation/pages/login_page.dart';

// Navigation
import '../navigation/main_navigation_shell.dart';

// Routes
import 'app_routes.dart';
import '../../features/auth/presentation/pages/register_page.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  debugLogDiagnostics: true,

  routes: [
    // ==========================================
    // APPLICATION ENTRY
    // ==========================================

    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) {
        return const SplashPage();
      },
    ),

    // ==========================================
    // ONBOARDING
    // ==========================================
    GoRoute(
      path: AppRoutes.welcome,
      builder: (context, state) {
        return const WelcomePage();
      },
    ),

    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) {
        return const RiskProfilePage();
      },
    ),

    GoRoute(
      path: AppRoutes.onboardingReview,
      builder: (context, state) {
        final extra = state.extra;

        if (extra is! Map) {
          return const FeaturePlaceholderPage(
            title: 'Profil tidak tersedia',
            description: 'Silakan lengkapi profil investasi kembali.',
          );
        }

        final profile = RiskProfile.fromJson(Map<String, dynamic>.from(extra));

        return RiskProfileReviewPage(profile: profile);
      },
    ),

    // ==========================================
    // AUTHENTICATION
    // ==========================================
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) {
        return const LoginPage();
      },
    ),

    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => const RegisterPage(),
    ),

    // ==========================================
    // MAIN APPLICATION NAVIGATION
    // ==========================================
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainNavigationShell(navigationShell: navigationShell);
      },

      branches: [
        // HOME
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) {
                return const FeaturePlaceholderPage(
                  title: 'Home',
                  description: 'StockTech Dashboard.',
                );
              },
            ),
          ],
        ),

        // MARKET
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.market,
              builder: (context, state) {
                return const FeaturePlaceholderPage(
                  title: 'Pasar',
                  description: 'Eksplorasi saham Bursa Efek Indonesia.',
                );
              },
            ),
          ],
        ),

        // AI ANALYSIS
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.aiAnalysis,
              builder: (context, state) {
                return const FeaturePlaceholderPage(
                  title: 'AI Analysis',
                  description: 'Analisis saham menggunakan StockTech AI.',
                );
              },
            ),
          ],
        ),

        // STRATEGY LAB
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.strategyLab,
              builder: (context, state) {
                return const FeaturePlaceholderPage(
                  title: 'Strategy Lab',
                  description: 'Pengembangan dan pengujian strategi investasi.',
                );
              },
            ),
          ],
        ),

        // WATCHLIST
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.watchlist,
              builder: (context, state) {
                return const FeaturePlaceholderPage(
                  title: 'Watchlist',
                  description: 'Pantau saham pilihanmu.',
                );
              },
            ),
          ],
        ),
      ],
    ),

    // ==========================================
    // PROFILE
    // ==========================================
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) {
        return const FeaturePlaceholderPage(
          title: 'Profile',
          description: 'Profil dan pengaturan pengguna.',
        );
      },
    ),

    // ==========================================
    // DYNAMIC STOCK DETAIL
    // ==========================================
    GoRoute(
      path: AppRoutes.stockDetail,
      builder: (context, state) {
        final ticker = state.pathParameters['ticker'] ?? '';

        return FeaturePlaceholderPage(
          title: 'Stock Detail',
          description: 'Informasi saham $ticker.',
        );
      },
    ),
  ],

  // ==========================================
  // ERROR HANDLING
  // ==========================================
  errorBuilder: (context, state) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.negative,
                size: 40,
              ),
              const SizedBox(height: 16),
              const Text(
                'Halaman tidak ditemukan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                state.error?.toString() ?? 'Terjadi kesalahan navigasi.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
