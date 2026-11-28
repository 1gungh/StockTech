import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'market_chart.dart';

class MarketSummaryCard extends StatelessWidget {
  const MarketSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceElevated,
            AppColors.surface,
            Color(0xFF17213D),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.borderHighlight.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          const SizedBox(height: 22),

          Text('Indeks Harga Saham Gabungan', style: AppTypography.bodySmall),

          const SizedBox(height: 6),

          Text(
            '7.245,18',
            style: AppTypography.heading1.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),

          const SizedBox(height: 9),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.positiveBackground,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      color: AppColors.positive,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Text(
                      '+1,24%',
                      style: TextStyle(
                        color: AppColors.positive,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Text(
                '+88,90 poin',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.positive,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          const MarketChart(),

          const SizedBox(height: 14),

          Divider(color: AppColors.border.withValues(alpha: 0.7)),

          const SizedBox(height: 10),

          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MarketMetric(label: 'TERTINGGI', value: '7.268,50'),
              _MarketMetric(label: 'TERENDAH', value: '7.190,20'),
              _MarketMetric(label: 'VOLUME', value: '18,4 M'),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            'Data simulasi untuk preview desain. Bukan data pasar real-time.',
            style: AppTypography.caption.copyWith(fontSize: 9),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.show_chart_rounded,
            color: AppColors.primaryLight,
            size: 21,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(child: Text('IHSG', style: AppTypography.heading3)),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.warningBackground,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: const Text(
            'DATA DEMO',
            style: TextStyle(
              color: AppColors.warning,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _MarketMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MarketMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label.copyWith(fontSize: 9)),
        const SizedBox(height: 5),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
