import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';
import 'market_chart.dart';

class MarketSummaryCard extends ConsumerWidget {
  const MarketSummaryCard({super.key});

  static final _number = NumberFormat.decimalPattern('id_ID');
  static final _percent = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 2,
  );
  static final _date = DateFormat('d MMM yyyy', 'id_ID');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(marketSummaryProvider);
    final sentiment = ref.watch(marketSentimentProvider);

    return summary.when(
      loading: () => const _SummaryState(
        message: 'Memuat ringkasan IHSG...',
        loading: true,
      ),
      error: (_, _) => _SummaryState(
        message:
            'Data IHSG belum dapat dimuat. Periksa koneksi lalu coba lagi.',
        onRetry: () => ref.invalidate(marketSummaryProvider),
      ),
      data: (data) {
        final last = _numberValue(data['last']);
        final changePct = _numberValue(data['change_pct']);
        final bars = data['chart_points'];
        final chartBars = bars is List
            ? bars.whereType<Map>().toList(growable: false)
            : const <Map>[];
        final closes = chartBars
            .map((bar) => _numberValue(bar['close']))
            .whereType<double>()
            .toList(growable: false);
        final latestBarDate = chartBars.isEmpty
            ? null
            : DateTime.tryParse(chartBars.last['timestamp']?.toString() ?? '');
        final metadata = data['metadata'];
        final source = metadata is Map ? metadata['source']?.toString() : null;
        final freshness = metadata is Map
            ? metadata['freshness']?.toString()
            : null;
        final isPositive = changePct != null && changePct >= 0;
        final changeColor = changePct == null
            ? AppColors.textSecondary
            : isPositive
            ? AppColors.positive
            : AppColors.negative;

        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF20295A), Color(0xFF171E40), AppColors.surface],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: .42),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: .12),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.primaryLight,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'IHSG',
                      style: AppTypography.heading3.copyWith(fontSize: 17),
                    ),
                  ),
                  _StatusChip(
                    label: freshness == 'stale' ? 'DATA LAMA' : 'DATA EOD',
                    warning: freshness == 'stale',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              LayoutBuilder(
                builder: (context, constraints) {
                  final content = Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              latestBarDate == null
                                  ? 'Penutupan terakhir'
                                  : 'Penutupan ${_date.format(latestBarDate)}',
                              style: AppTypography.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                last == null ? '—' : _number.format(last),
                                style: AppTypography.heading1.copyWith(
                                  fontSize: 31,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.8,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            _ChangePill(
                              changePct: changePct,
                              color: changeColor,
                              percentFormatter: _percent,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 6,
                        child: MarketChart(
                          values: closes,
                          color: changeColor,
                          height: 128,
                        ),
                      ),
                    ],
                  );
                  if (constraints.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        content,
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    );
                  }
                  return content;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(color: AppColors.border.withValues(alpha: .9)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _MarketMetric(
                      icon: Icons.waterfall_chart_rounded,
                      color: AppColors.primaryLight,
                      label: 'Net foreign',
                      value: 'Tidak tersedia',
                      valueColor: AppColors.textSecondary,
                    ),
                  ),
                  _VerticalDivider(),
                  Expanded(
                    child: sentiment.when(
                      data: (result) => _MarketMetric(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.primaryLight,
                        label: 'Advancers*',
                        value: '${result['tracked_universe_advancers'] ?? '—'}',
                        valueColor: AppColors.positive,
                      ),
                      loading: () => const _MarketMetric(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.primaryLight,
                        label: 'Advancers*',
                        value: '—',
                        valueColor: AppColors.textSecondary,
                      ),
                      error: (_, _) => const _MarketMetric(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.primaryLight,
                        label: 'Advancers*',
                        value: '—',
                        valueColor: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  _VerticalDivider(),
                  Expanded(
                    child: sentiment.when(
                      data: (result) => _MarketMetric(
                        icon: Icons.trending_down_rounded,
                        color: AppColors.negative,
                        label: 'Decliners*',
                        value: '${result['tracked_universe_decliners'] ?? '—'}',
                        valueColor: AppColors.negative,
                      ),
                      loading: () => const _MarketMetric(
                        icon: Icons.trending_down_rounded,
                        color: AppColors.negative,
                        label: 'Decliners*',
                        value: '—',
                        valueColor: AppColors.textSecondary,
                      ),
                      error: (_, _) => const _MarketMetric(
                        icon: Icons.trending_down_rounded,
                        color: AppColors.negative,
                        label: 'Decliners*',
                        value: '—',
                        valueColor: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '*Breadth hanya dari saham yang dipantau StockTech, bukan seluruh BEI. '
                '${source ?? 'Sumber data tidak diketahui'}${freshness == 'stale' ? ' • cache lama' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(fontSize: 9),
              ),
            ],
          ),
        );
      },
    );
  }

  static double? _numberValue(dynamic value) =>
      value is num ? value.toDouble() : null;
}

class _ChangePill extends StatelessWidget {
  final double? changePct;
  final Color color;
  final NumberFormat percentFormatter;

  const _ChangePill({
    required this.changePct,
    required this.color,
    required this.percentFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final positive = changePct != null && changePct! >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (changePct != null)
            Icon(
              positive
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 15,
              color: color,
            ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            changePct == null
                ? '—'
                : '${changePct! >= 0 ? '+' : ''}${percentFormatter.format(changePct!)}%',
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool warning;

  const _StatusChip({required this.label, required this.warning});

  @override
  Widget build(BuildContext context) {
    final color = warning ? AppColors.warning : AppColors.primaryLight;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: .3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: .4,
        ),
      ),
    );
  }
}

class _MarketMetric extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final Color valueColor;

  const _MarketMetric({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    width: 1,
    color: AppColors.border,
    margin: const EdgeInsets.symmetric(horizontal: 2),
  );
}

class _SummaryState extends StatelessWidget {
  final String message;
  final bool loading;
  final VoidCallback? onRetry;

  const _SummaryState({
    required this.message,
    this.loading = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (loading) const CircularProgressIndicator(),
          if (loading) const SizedBox(height: AppSpacing.md),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
