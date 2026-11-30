import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/user_profile.dart';
import '../providers/profile_providers.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_section_card.dart';
import '../widgets/profile_sheets.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  void _showSyncFailureSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(ProfileController.syncFailureMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _handleEditName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final updated = await showEditDisplayNameDialog(
      context,
      currentName: currentName,
    );
    if (updated == null || !context.mounted) return;

    final synced = await ref
        .read(profileControllerProvider.notifier)
        .updateDisplayName(updated);
    if (!synced && context.mounted) {
      _showSyncFailureSnackBar(context);
    }
  }

  Future<void> _handleRiskTolerance(
    BuildContext context,
    WidgetRef ref,
    UserProfileData profile,
  ) async {
    final selected = await showRiskToleranceSheet(
      context,
      current: profile.riskTolerance,
    );
    if (selected == null || selected == profile.riskTolerance) return;

    final synced = await ref
        .read(profileControllerProvider.notifier)
        .updateRiskTolerance(selected);
    if (!synced && context.mounted) {
      _showSyncFailureSnackBar(context);
    }
  }

  Future<void> _handleHorizon(
    BuildContext context,
    WidgetRef ref,
    UserProfileData profile,
  ) async {
    final selected = await showHorizonSheet(
      context,
      current: profile.investmentHorizon,
    );
    if (selected == null || selected == profile.investmentHorizon) return;

    final synced = await ref
        .read(profileControllerProvider.notifier)
        .updateHorizon(selected);
    if (!synced && context.mounted) {
      _showSyncFailureSnackBar(context);
    }
  }

  Future<void> _handleStrategyMode(
    BuildContext context,
    WidgetRef ref,
    UserProfileData profile,
  ) async {
    final selected = await showStrategyModeSheet(
      context,
      current: profile.strategyMode,
    );
    if (selected == null || selected == profile.strategyMode) return;

    final synced = await ref
        .read(profileControllerProvider.notifier)
        .updateStrategyMode(selected);
    if (!synced && context.mounted) {
      _showSyncFailureSnackBar(context);
    }
  }

  Future<void> _handleNotificationToggle(
    BuildContext context,
    WidgetRef ref, {
    bool? watchlistSignal,
    bool? predictionDone,
    bool? issuerNews,
  }) async {
    final synced = await ref
        .read(profileControllerProvider.notifier)
        .updateNotification(
          watchlistSignal: watchlistSignal,
          predictionDone: predictionDone,
          issuerNews: issuerNews,
        );
    if (!synced && context.mounted) {
      _showSyncFailureSnackBar(context);
    }
  }

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('Keluar dari Akun?', style: AppTypography.heading3),
          content: const Text(
            'Anda akan keluar dari sesi saat ini dan perlu masuk kembali untuk menyinkronkan profil serta watchlist.',
            style: AppTypography.bodySmall,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'Keluar',
                style: TextStyle(
                  color: AppColors.negative,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    await ref.read(authControllerProvider.notifier).signOut();
    if (!context.mounted) return;
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileControllerProvider);
    final profile = state.profile;
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(
          'Profil',
          style: AppTypography.heading2.copyWith(fontSize: 19),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primaryLight,
          onRefresh: () =>
              ref.read(profileControllerProvider.notifier).loadProfile(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.sm,
              AppSpacing.pageHorizontal,
              AppSpacing.xxxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.showSignInBanner) ...[
                  _SignInSyncBanner(
                    onSignInTap: () => context.go(AppRoutes.login),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                ProfileHeaderCard(
                  profile: profile,
                  onEditName: () =>
                      _handleEditName(context, ref, profile.displayName),
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                ProfileSection(
                  title: 'Preferensi AI',
                  children: [
                    ProfileChevronRow(
                      icon: Icons.tune_rounded,
                      iconColor: AppColors.primaryLight,
                      title: 'Profil risiko',
                      valueText: profile.riskTolerance.labelId,
                      onTap: () => _handleRiskTolerance(context, ref, profile),
                    ),
                    ProfileChevronRow(
                      icon: Icons.calendar_today_rounded,
                      iconColor: AppColors.accentBlue,
                      title: 'Horizon default',
                      valueText: profile.investmentHorizon.code,
                      onTap: () => _handleHorizon(context, ref, profile),
                    ),
                    ProfileChevronRow(
                      icon: Icons.auto_awesome_rounded,
                      iconColor: AppColors.aiViolet,
                      title: 'Mode strategi',
                      valueText: profile.strategyMode.label,
                      onTap: () => _handleStrategyMode(context, ref, profile),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                ProfileSection(
                  title: 'Notifikasi',
                  children: [
                    ProfileSwitchRow(
                      switchKey: const Key('switch_watchlist_signal'),
                      icon: Icons.notifications_active_outlined,
                      iconColor: AppColors.positive,
                      title: 'Perubahan sinyal watchlist',
                      value: profile.notifications.watchlistSignal,
                      onChanged: (value) => _handleNotificationToggle(
                        context,
                        ref,
                        watchlistSignal: value,
                      ),
                    ),
                    ProfileSwitchRow(
                      switchKey: const Key('switch_prediction_done'),
                      icon: Icons.insights_rounded,
                      iconColor: AppColors.primaryLight,
                      title: 'Hasil prediksi selesai',
                      value: profile.notifications.predictionDone,
                      onChanged: (value) => _handleNotificationToggle(
                        context,
                        ref,
                        predictionDone: value,
                      ),
                    ),
                    ProfileSwitchRow(
                      switchKey: const Key('switch_issuer_news'),
                      icon: Icons.newspaper_rounded,
                      iconColor: AppColors.warning,
                      title: 'Berita emiten',
                      value: profile.notifications.issuerNews,
                      onChanged: (value) => _handleNotificationToggle(
                        context,
                        ref,
                        issuerNews: value,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                ProfileSection(
                  title: 'Keamanan',
                  children: [
                    const ProfileSwitchRow(
                      switchKey: Key('switch_biometric'),
                      icon: Icons.fingerprint_rounded,
                      title: 'Biometrik',
                      subtitle: 'Belum tersedia di versi ini',
                      value: false,
                      onChanged: null,
                    ),
                    ProfileChevronRow(
                      icon: Icons.lock_outline_rounded,
                      iconColor: AppColors.accentBlue,
                      title: 'Ubah kata sandi',
                      onTap: () => showChangePasswordUnavailableDialog(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),
                ProfileSection(
                  title: 'Tentang',
                  children: [
                    ProfileChevronRow(
                      icon: Icons.hub_outlined,
                      iconColor: AppColors.aiViolet,
                      title: 'Metodologi & versi model',
                      valueText: 'tp-1.0.0',
                      onTap: () => showMethodologySheet(context),
                    ),
                    ProfileChevronRow(
                      icon: Icons.storage_rounded,
                      iconColor: AppColors.accentBlue,
                      title: 'Sumber & kualitas data',
                      onTap: () => showDataSourceSheet(context),
                    ),
                    ProfileChevronRow(
                      icon: Icons.gavel_rounded,
                      iconColor: AppColors.warning,
                      title: 'Disclaimer & ketentuan',
                      onTap: () => showDisclaimerSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxl),
                OutlinedButton.icon(
                  onPressed: authState.isLoading
                      ? null
                      : () => _handleLogout(context, ref),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'Keluar',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.negative,
                    backgroundColor: AppColors.negativeBackground.withValues(
                      alpha: 0.35,
                    ),
                    side: const BorderSide(color: AppColors.negative),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'StockTech · Sistem pendukung keputusan, bukan nasihat investasi.',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SignInSyncBanner extends StatelessWidget {
  final VoidCallback onSignInTap;

  const _SignInSyncBanner({required this.onSignInTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.warningBackground.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Masuk untuk menyinkronkan profil',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onSignInTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.warning,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 30),
            ),
            child: const Text(
              'Masuk',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
