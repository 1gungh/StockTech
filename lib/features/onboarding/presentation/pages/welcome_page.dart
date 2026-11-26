import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/benefit_item.dart';
import '../../../../shared/widgets/primary_button.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xxxl),

              _buildBrandHeader(),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    72,
                    AppSpacing.sm,
                    AppSpacing.xl,
                  ),
                  child: _buildIntroduction(),
                ),
              ),

              _buildActions(context),

              const SizedBox(height: AppSpacing.xxxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrandHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/stocktech_logo.png',
          width: 48,
          height: 48,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: AppSpacing.sm),
        const Text(
          'StockTech',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analisis saham BEI\n'
          'yang bisa kamu\n'
          'periksa buktinya.',
          style: AppTypography.heading1.copyWith(fontSize: 30, height: 1.4),
        ),

        const SizedBox(height: 38),

        Text(
          'AI menemukan pola, menguji strategi per saham, '
          'dan menjelaskan risikonya. Keputusan akhir '
          'tetap di tanganmu.',
          style: AppTypography.subtitle.copyWith(fontSize: 14, height: 1.45),
        ),

        const SizedBox(height: 28),

        const BenefitItem(
          title: 'Temukan saham potensial sesuai profil risikomu',
        ),

        const SizedBox(height: AppSpacing.md),

        const BenefitItem(
          title: 'Strategi diuji out-of-sample, bukan sekadar tebakan',
        ),

        const SizedBox(height: AppSpacing.md),

        const BenefitItem(title: 'Risiko dan keterbatasan selalu ditampilkan'),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    return Column(
      children: [
        PrimaryButton(
          label: 'Mulai sekarang',
          onPressed: () {
            context.go(AppRoutes.onboarding);
          },
        ),

        const SizedBox(height: AppSpacing.md),

        SizedBox(
          width: double.infinity,
          height: 53,
          child: OutlinedButton(
            onPressed: () {
              context.go(AppRoutes.login);
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surfaceSecondary,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            child: const Text(
              'Saya sudah punya akun',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
