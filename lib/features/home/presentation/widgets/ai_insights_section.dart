import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';

class AiInsightsSection extends ConsumerWidget {
  const AiInsightsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentiment = ref.watch(marketSentimentProvider);
    final explanation = sentiment.valueOrNull?['explanation']?.toString();
    final narrativeAvailable =
        sentiment.valueOrNull?['ai_narrative_available'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.smart_toy_outlined,
              color: AppColors.primaryLight,
              size: 23,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Insight AI Hari Ini',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.heading2,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _InsightCard(
                icon: Icons.insights_rounded,
                title: 'Ringkasan Pasar',
                description: explanation == null || explanation.isEmpty
                    ? 'Ringkasan AI belum tersedia. Buka analisis untuk melihat data dan status layanan.'
                    : explanation,
                accent: AppColors.primaryLight,
                onTap: () => context.go(AppRoutes.aiAnalysis),
                badge: narrativeAvailable ? null : 'AI TIDAK TERSEDIA',
              ),
              _InsightCard(
                icon: Icons.calendar_month_rounded,
                title: 'Analisis Saham',
                description: 'Kirim kode saham ke AI untuk melihat indikator dan risiko dari histori yang tersedia.',
                accent: const Color(0xFF42A5F5),
                onTap: () => context.go(AppRoutes.aiAnalysis),
              ),
            ];
            if (constraints.maxWidth < 320) {
              return Column(
                children: [
                  cards[0],
                  const SizedBox(height: AppSpacing.sm),
                  cards[1],
                ],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: cards[1]),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color accent;
  final String? badge;
  final VoidCallback onTap;

  const _InsightCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent.withValues(alpha: .18), AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: accent.withValues(alpha: .35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    if (badge != null)
                      Text(
                        badge!,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.warning,
                          fontSize: 8,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
