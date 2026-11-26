import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/risk_profile.dart';

class RiskProfileReviewPage extends StatelessWidget {
  final RiskProfile profile;

  const RiskProfileReviewPage({super.key, required this.profile});

  String get _riskLabel {
    switch (profile.riskTolerance) {
      case RiskTolerance.conservative:
        return 'Konservatif';
      case RiskTolerance.moderate:
        return 'Moderat';
      case RiskTolerance.aggressive:
        return 'Agresif';
    }
  }

  String get _horizonLabel {
    switch (profile.investmentHorizon) {
      case InvestmentHorizon.oneDay:
        return 'H1';
      case InvestmentHorizon.fiveDays:
        return 'H5';
      case InvestmentHorizon.twentyDays:
        return 'H20';
      case InvestmentHorizon.sixtyDaysOrMore:
        return 'H60+';
    }
  }

  String get _experienceLabel {
    switch (profile.experience) {
      case InvestmentExperience.beginner:
        return 'Pemula';
      case InvestmentExperience.intermediate:
        return 'Menengah';
      case InvestmentExperience.experienced:
        return 'Berpengalaman';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ringkasan Profil'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Preferensi investasimu', style: AppTypography.heading1),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Berikut ringkasan pilihan profil investasi '
                'yang telah kamu tentukan.',
                style: AppTypography.subtitle,
              ),
              const SizedBox(height: AppSpacing.xxl),
              _PreferenceRow(label: 'Toleransi risiko', value: _riskLabel),
              _PreferenceRow(label: 'Horizon utama', value: _horizonLabel),
              _PreferenceRow(label: 'Pengalaman', value: _experienceLabel),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    context.go(AppRoutes.register);
                  },
                  child: const Text('Lanjutkan ke pendaftaran'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PreferenceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodySmall),
          Text(
            value,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
