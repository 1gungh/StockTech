import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/stock.dart';

class StockCard extends StatelessWidget {
  final Stock stock;
  final VoidCallback? onTap;

  const StockCard({super.key, required this.stock, this.onTap});

  static final _priceFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final _changeFormatter = NumberFormat.decimalPattern('id_ID');

  @override
  Widget build(BuildContext context) {
    final change = stock.changePct;

    final isPositive = change != null && change > 0;
    final isNegative = change != null && change < 0;

    final changeColor = isPositive
        ? AppColors.positive
        : isNegative
        ? AppColors.negative
        : AppColors.textMuted;

    final changeBackground = isPositive
        ? AppColors.positiveBackground
        : isNegative
        ? AppColors.negativeBackground
        : AppColors.surfaceElevated;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _buildStockIdentity(),

              const SizedBox(width: AppSpacing.sm),

              Expanded(
                child: _buildStockDetails(
                  changeColor: changeColor,
                  changeBackground: changeBackground,
                  change: change,
                ),
              ),

              const SizedBox(width: AppSpacing.sm),

              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStockIdentity() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      alignment: Alignment.center,
      child: Text(
        stock.symbol.length > 4 ? stock.symbol.substring(0, 4) : stock.symbol,
        style: const TextStyle(
          color: AppColors.primaryLight,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildStockDetails({
    required Color changeColor,
    required Color changeBackground,
    required double? change,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stock.symbol,
          style: AppTypography.heading3.copyWith(fontSize: 14),
        ),

        const SizedBox(height: 3),

        Text(
          stock.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption.copyWith(fontSize: 10),
        ),

        const SizedBox(height: 8),

        Row(
          children: [
            Expanded(
              child: Text(
                stock.sector ?? 'Sektor tidak tersedia',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(fontSize: 9),
              ),
            ),

            const SizedBox(width: 5),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: changeBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _formatChange(change),
                style: TextStyle(
                  color: changeColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 6),

        Text(
          stock.last == null
              ? 'Harga tidak tersedia'
              : _priceFormatter.format(stock.last),
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _formatChange(double? change) {
    if (change == null) {
      return '—';
    }

    final prefix = change > 0 ? '+' : '';

    return '$prefix${_changeFormatter.format(change)}%';
  }
}
