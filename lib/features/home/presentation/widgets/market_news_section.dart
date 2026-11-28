import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class _MarketNews {
  final String category;
  final String headline;
  final String source;
  final String time;
  final IconData icon;

  const _MarketNews({
    required this.category,
    required this.headline,
    required this.source,
    required this.time,
    required this.icon,
  });
}

class MarketNewsSection extends StatelessWidget {
  const MarketNewsSection({super.key});

  static const _news = [
    _MarketNews(
      category: 'PASAR',
      headline: 'Pergerakan pasar saham menjadi perhatian investor',
      source: 'Contoh berita',
      time: 'Simulasi',
      icon: Icons.trending_up_rounded,
    ),
    _MarketNews(
      category: 'EKONOMI',
      headline: 'Investor mencermati perkembangan kondisi ekonomi',
      source: 'Contoh berita',
      time: 'Simulasi',
      icon: Icons.account_balance_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Berita Pasar', style: AppTypography.heading2),
            ),
            Text(
              'DATA DEMO',
              style: AppTypography.label.copyWith(
                color: AppColors.warning,
                fontSize: 9,
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        Text(
          'Informasi terbaru seputar pasar dan ekonomi.',
          style: AppTypography.bodySmall,
        ),

        const SizedBox(height: 14),

        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (int index = 0; index < _news.length; index++) ...[
                _buildNewsItem(_news[index]),

                if (index != _news.length - 1)
                  const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: AppColors.border,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewsItem(_MarketNews news) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(news.icon, color: AppColors.primaryLight, size: 21),
          ),

          const SizedBox(width: AppSpacing.md),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  news.category,
                  style: AppTypography.eyebrow.copyWith(fontSize: 9),
                ),

                const SizedBox(height: 5),

                Text(
                  news.headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  '${news.source} • ${news.time}',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 19,
          ),
        ],
      ),
    );
  }
}
