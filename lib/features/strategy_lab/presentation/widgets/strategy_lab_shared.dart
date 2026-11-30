import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';

class StrategyFormatters {
  StrategyFormatters._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String idr(double? value) {
    if (value == null || !value.isFinite) return '—';
    return _idrFormat.format(value.round());
  }

  static String compactIdr(double? value) {
    if (value == null || !value.isFinite) return '—';
    final abs = value.abs();
    final sign = value < 0 ? '-' : '';
    if (abs >= 1e9) {
      return '${sign}Rp ${(abs / 1e9).toStringAsFixed(1)}M';
    }
    if (abs >= 1e6) {
      return '${sign}Rp ${(abs / 1e6).toStringAsFixed(1)}Jt';
    }
    if (abs >= 1e3) {
      return '${sign}Rp ${(abs / 1e3).toStringAsFixed(0)}rb';
    }
    return idr(value);
  }

  static String pct(double? value, {bool showSign = true, int decimals = 2}) {
    if (value == null || !value.isFinite) return '—';
    final sign = showSign && value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(decimals)}%';
  }

  static String probabilityPct(double? value, {int decimals = 1}) {
    if (value == null || !value.isFinite) return '—';
    final pctValue = value <= 1.0 && value >= 0.0 ? value * 100.0 : value;
    return '${pctValue.toStringAsFixed(decimals)}%';
  }

  static String ratio(double? value, {int decimals = 2}) {
    if (value == null || !value.isFinite) return '—';
    return value.toStringAsFixed(decimals);
  }

  static String integer(int? value) {
    if (value == null) return '—';
    return value.toString();
  }

  static String shortDate(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy').format(parsed.toLocal());
  }

  static String dateTime(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    return DateFormat('dd MMM yyyy, HH:mm').format(parsed.toLocal());
  }
}

/// Reusable empty state shown when no stock has been selected yet.
class SelectStockEmptyState extends StatelessWidget {
  final String subtitle;

  const SelectStockEmptyState({
    super.key,
    this.subtitle =
        'Cari dan pilih emiten pada kolom pencarian di atas untuk menjalankan eksperimen.',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.xxl),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primaryLight,
                  size: 28,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Pilih saham terlebih dahulu',
                textAlign: TextAlign.center,
                style: AppTypography.heading3,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Metadata strip displaying data source, data_status, range, and version.
class StrategyMetadataBanner extends StatelessWidget {
  final String symbol;
  final String? versionLabel;
  final String? dataStatus;
  final DataMetadata metadata;
  final DataRange range;
  final String? extraBadge;

  const StrategyMetadataBanner({
    super.key,
    required this.symbol,
    this.versionLabel,
    this.dataStatus,
    required this.metadata,
    required this.range,
    this.extraBadge,
  });

  @override
  Widget build(BuildContext context) {
    final rangeText = (range.start != null && range.end != null)
        ? '${StrategyFormatters.shortDate(range.start)} – ${StrategyFormatters.shortDate(range.end)}'
        : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Pill(
                text: symbol,
                background: AppColors.primary.withValues(alpha: 0.2),
                foreground: AppColors.primaryLight,
              ),
              if (extraBadge != null)
                _Pill(
                  text: extraBadge!,
                  background: AppColors.surfaceElevated,
                  foreground: AppColors.textPrimary,
                ),
              if (dataStatus != null)
                _Pill(
                  text: dataStatus!,
                  background: AppColors.warningBackground,
                  foreground: AppColors.warning,
                ),
              if (metadata.source != null)
                _Pill(
                  text: 'Sumber: ${metadata.source}',
                  background: AppColors.surfaceElevated,
                  foreground: AppColors.textSecondary,
                ),
              if (versionLabel != null)
                _Pill(
                  text: versionLabel!,
                  background: AppColors.surfaceElevated,
                  foreground: AppColors.textMuted,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Rentang data: $rangeText${range.bars != null ? ' (${range.bars} bar)' : ''}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Pill({
    required this.text,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}

class StrategyErrorCard extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  const StrategyErrorCard({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Coba Lagi',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.negativeBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.negative.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.negative,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary.withValues(alpha: 0.9),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(retryLabel),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class StrategyLoadingCard extends StatelessWidget {
  final String message;

  const StrategyLoadingCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
