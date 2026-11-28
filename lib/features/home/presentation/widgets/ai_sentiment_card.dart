import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class AiSentimentCard extends StatelessWidget {
  final VoidCallback onTap;

  const AiSentimentCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.borderHighlight.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primaryLight,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI Market Sentiment', style: AppTypography.heading3),
                    Text(
                      'Ringkasan kondisi pasar',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),

              const Text(
                'DEMO',
                style: TextStyle(
                  color: AppColors.warning,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sentimen pasar', style: AppTypography.bodySmall),
                    const SizedBox(height: 6),
                    Text(
                      'Positif',
                      style: AppTypography.heading1.copyWith(
                        color: AppColors.positive,
                        fontSize: 25,
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                '76%',
                style: AppTypography.heading1.copyWith(
                  color: AppColors.positive,
                  fontSize: 25,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: const LinearProgressIndicator(
              value: 0.76,
              minHeight: 7,
              backgroundColor: AppColors.surfaceElevated,
              color: AppColors.positive,
            ),
          ),

          const SizedBox(height: 13),

          Text(
            'Indikator simulasi menunjukkan sentimen '
            'pasar cenderung positif. Perhatikan risiko '
            'dan konfirmasi dengan data aktual.',
            style: AppTypography.bodySmall.copyWith(height: 1.6),
          ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryLight,
                side: const BorderSide(color: AppColors.borderHighlight),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Jelajahi AI Analysis',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
