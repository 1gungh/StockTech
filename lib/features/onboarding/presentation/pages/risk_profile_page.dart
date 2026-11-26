import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/risk_profile.dart';

class RiskProfilePage extends StatefulWidget {
  const RiskProfilePage({super.key});

  @override
  State<RiskProfilePage> createState() => _RiskProfilePageState();
}

class _RiskProfilePageState extends State<RiskProfilePage> {
  RiskTolerance _riskTolerance = RiskTolerance.moderate;

  InvestmentHorizon _horizon = InvestmentHorizon.twentyDays;

  InvestmentExperience _experience = InvestmentExperience.intermediate;

  static const _riskOptions = [
    _RiskOption(
      tolerance: RiskTolerance.conservative,
      title: 'Konservatif',
      description: 'Utamakan stabilitas; siap rugi kecil.',
      icon: Icons.shield_outlined,
    ),
    _RiskOption(
      tolerance: RiskTolerance.moderate,
      title: 'Moderat',
      description: 'Seimbang antara potensi return dan risiko.',
      icon: Icons.track_changes,
    ),
    _RiskOption(
      tolerance: RiskTolerance.aggressive,
      title: 'Agresif',
      description: 'Siap volatilitas tinggi demi return lebih besar.',
      icon: Icons.bolt_outlined,
    ),
  ];

  static const _horizonOptions = [
    _HorizonOption(value: InvestmentHorizon.oneDay, label: 'H1'),
    _HorizonOption(value: InvestmentHorizon.fiveDays, label: 'H5'),
    _HorizonOption(value: InvestmentHorizon.twentyDays, label: 'H20'),
    _HorizonOption(value: InvestmentHorizon.sixtyDaysOrMore, label: 'H60+'),
  ];

  static const _experienceOptions = [
    _ExperienceOption(value: InvestmentExperience.beginner, label: 'Pemula'),
    _ExperienceOption(
      value: InvestmentExperience.intermediate,
      label: 'Menengah',
    ),
    _ExperienceOption(
      value: InvestmentExperience.experienced,
      label: 'Berpengalaman',
    ),
  ];

  void _goBack() {
    context.go(AppRoutes.welcome);
  }

  void _continue() {
    final profile = RiskProfile(
      riskTolerance: _riskTolerance,
      investmentHorizon: _horizon,
      experience: _experience,
    );

    context.push(AppRoutes.onboardingReview, extra: profile.toJson());
  }

  void _skip() {
    context.go(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.xl),
            _buildBrandHeader(),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xxl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProgressIndicator(),
                    const SizedBox(height: AppSpacing.xxxl),
                    _buildIntroduction(),
                    const SizedBox(height: AppSpacing.xl),
                    _buildRiskSection(),
                    const SizedBox(height: AppSpacing.xl),
                    _buildHorizonSection(),
                    const SizedBox(height: AppSpacing.xl),
                    _buildExperienceSection(),
                    const SizedBox(height: AppSpacing.lg),
                    _buildInformationCard(),
                  ],
                ),
              ),
            ),
            _buildBottomActions(),
          ],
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
          width: 44,
          height: 44,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: AppSpacing.sm),
        const Text(
          'StockTech',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    return Row(
      children: [
        IconButton(
          onPressed: _goBack,
          icon: const Icon(Icons.chevron_left, color: AppColors.textPrimary),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Row(
            children: List.generate(3, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: index < 2 ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        const Text('2 dari 3', style: AppTypography.caption),
      ],
    );
  }

  Widget _buildIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Seperti apa gaya\ninvestasimu?',
          style: AppTypography.heading1.copyWith(fontSize: 26, height: 1.25),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Jawabanmu dipakai sebagai preferensi awal AI '
          'Discovery. Bisa diubah kapan saja.',
          style: AppTypography.subtitle.copyWith(fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildRiskSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Toleransi risiko'),
        const SizedBox(height: AppSpacing.md),
        ..._riskOptions.map((option) {
          final selected = _riskTolerance == option.tolerance;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _RiskOptionCard(
              option: option,
              selected: selected,
              onTap: () {
                setState(() {
                  _riskTolerance = option.tolerance;
                });
              },
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHorizonSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Horizon utama'),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: _horizonOptions.map((option) {
            final selected = _horizon == option.value;

            return ChoiceChip(
              label: Text(option.label),
              selected: selected,
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.border,
              ),
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              onSelected: (_) {
                setState(() {
                  _horizon = option.value;
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildExperienceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Pengalaman berinvestasi'),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: _experienceOptions.map((option) {
              final selected = _experience == option.value;

              return Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _experience = option.value;
                    });
                  },
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 3,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      option.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildInformationCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.primaryLight,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Profil risiko merupakan preferensi awal. '
              'Profil ini tidak menjamin hasil investasi '
              'dan dapat diubah kapan saja.',
              style: AppTypography.caption.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(label: 'Lanjut', onPressed: _continue),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: _skip,
            child: const Text(
              'Lewati untuk sekarang',
              style: TextStyle(
                color: AppColors.primaryLight,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _RiskOption {
  final RiskTolerance tolerance;
  final String title;
  final String description;
  final IconData icon;

  const _RiskOption({
    required this.tolerance,
    required this.title,
    required this.description,
    required this.icon,
  });
}

class _HorizonOption {
  final InvestmentHorizon value;
  final String label;

  const _HorizonOption({required this.value, required this.label});
}

class _ExperienceOption {
  final InvestmentExperience value;
  final String label;

  const _ExperienceOption({required this.value, required this.label});
}

class _RiskOptionCard extends StatelessWidget {
  final _RiskOption option;
  final bool selected;
  final VoidCallback onTap;

  const _RiskOptionCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              option.icon,
              color: selected
                  ? AppColors.primaryLight
                  : AppColors.textSecondary,
              size: 25,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    option.description,
                    style: AppTypography.caption.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppColors.primaryLight : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
