import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

enum _MoverType { gainers, losers }

class _StockMover {
  final String ticker;
  final String company;
  final String price;
  final String change;

  const _StockMover({
    required this.ticker,
    required this.company,
    required this.price,
    required this.change,
  });
}

class TopMoversSection extends StatefulWidget {
  const TopMoversSection({super.key});

  @override
  State<TopMoversSection> createState() => _TopMoversSectionState();
}

class _TopMoversSectionState extends State<TopMoversSection> {
  _MoverType _selectedType = _MoverType.gainers;

  static const _gainers = [
    _StockMover(
      ticker: 'BBCA',
      company: 'Bank Central Asia',
      price: '9.875',
      change: '+3,25%',
    ),
    _StockMover(
      ticker: 'TLKM',
      company: 'Telkom Indonesia',
      price: '3.180',
      change: '+2,80%',
    ),
    _StockMover(
      ticker: 'ANTM',
      company: 'Aneka Tambang',
      price: '1.590',
      change: '+2,45%',
    ),
  ];

  static const _losers = [
    _StockMover(
      ticker: 'GOTO',
      company: 'GoTo Gojek Tokopedia',
      price: '68',
      change: '-3,20%',
    ),
    _StockMover(
      ticker: 'UNVR',
      company: 'Unilever Indonesia',
      price: '1.650',
      change: '-2,75%',
    ),
    _StockMover(
      ticker: 'BRPT',
      company: 'Barito Pacific',
      price: '1.020',
      change: '-1,85%',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final movers = _selectedType == _MoverType.gainers ? _gainers : _losers;

    final isPositive = _selectedType == _MoverType.gainers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Top Movers', style: AppTypography.heading2)),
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
          'Saham dengan perubahan harga terbesar.',
          style: AppTypography.bodySmall,
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            _buildTab('Top Gainers', _MoverType.gainers),
            const SizedBox(width: 10),
            _buildTab('Top Losers', _MoverType.losers),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 126,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: movers.length,
            physics: const BouncingScrollPhysics(),
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return _buildMoverCard(movers[index], isPositive);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTab(String label, _MoverType type) {
    final selected = _selectedType == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
      },
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.18)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.borderHighlight : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primaryLight : AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildMoverCard(_StockMover stock, bool isPositive) {
    final indicatorColor = isPositive ? AppColors.positive : AppColors.negative;

    final indicatorBackground = isPositive
        ? AppColors.positiveBackground
        : AppColors.negativeBackground;

    return Container(
      width: 155,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            stock.ticker,
            style: AppTypography.heading3.copyWith(fontSize: 15),
          ),

          Text(
            stock.company,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption,
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                stock.price,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: indicatorBackground,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  stock.change,
                  style: TextStyle(
                    color: indicatorColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
