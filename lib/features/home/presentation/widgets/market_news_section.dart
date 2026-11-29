import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class MarketNewsSection extends StatelessWidget {
  const MarketNewsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Berita Pasar', style: AppTypography.heading2),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            'Sumber berita pasar belum tersedia. StockTech tidak menampilkan '
            'judul atau ringkasan berita simulasi.',
            style: AppTypography.bodySmall.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}
