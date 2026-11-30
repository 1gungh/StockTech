import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import 'strategy_lab_shared.dart';

/// Reusable read-only view for rendering a [BacktestResponse].
/// Used in both [BacktestingTab] and [HistoryTab] detail view.
class BacktestResultView extends StatelessWidget {
  final BacktestResponse result;

  const BacktestResultView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StrategyMetadataBanner(
          symbol: result.symbol,
          extraBadge: 'Periode ${result.period.toUpperCase()}',
          dataStatus: result.dataStatus,
          metadata: result.metadata,
          range: result.dataRange,
          versionLabel: result.engineVersion != null
              ? 'Engine ${result.engineVersion}'
              : null,
        ),
        if (result.warnings.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _WarningsBox(warnings: result.warnings),
        ],
        const SizedBox(height: AppSpacing.lg),
        _MetricsGrid(metrics: result.metrics),
        if (result.equityCurve.length >= 2) ...[
          const SizedBox(height: AppSpacing.lg),
          _EquityCurveCard(curve: result.equityCurve),
        ],
        if (result.inSample != null || result.outOfSample != null) ...[
          const SizedBox(height: AppSpacing.lg),
          _InOutSampleCard(
            inSample: result.inSample,
            outOfSample: result.outOfSample,
          ),
        ],
        if (result.walkForward.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _WalkForwardCard(
            folds: result.walkForward,
            positiveCount: result.positiveFoldsCount,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _TradeLogCard(trades: result.trades),
        if (result.assumptions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _AssumptionsCard(assumptions: result.assumptions),
        ],
      ],
    );
  }
}

class _WarningsBox extends StatelessWidget {
  final List<String> warnings;

  const _WarningsBox({required this.warnings});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 18,
              ),
              SizedBox(width: AppSpacing.sm),
              Text(
                'Peringatan Statistik & Data',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final warning in warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $warning',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final BacktestMetrics metrics;

  const _MetricsGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final items = <({String label, String value, Color color})>[
      (
        label: 'Net Return',
        value: StrategyFormatters.pct(metrics.netReturnPct),
        color: _signColor(metrics.netReturnPct),
      ),
      (
        label: 'CAGR',
        value: StrategyFormatters.pct(metrics.cagrPct),
        color: _signColor(metrics.cagrPct),
      ),
      (
        label: 'Win Rate',
        value: StrategyFormatters.pct(metrics.winRatePct, showSign: false, decimals: 1),
        color: AppColors.textPrimary,
      ),
      (
        label: 'Profit Factor',
        value: StrategyFormatters.ratio(metrics.profitFactor),
        color: (metrics.profitFactor ?? 0) >= 1.0
            ? AppColors.positive
            : AppColors.textPrimary,
      ),
      (
        label: 'Max Drawdown',
        value: StrategyFormatters.pct(metrics.maxDrawdownPct, showSign: false),
        color: metrics.maxDrawdownPct != null
            ? AppColors.negative
            : AppColors.textSecondary,
      ),
      (
        label: 'Sharpe Ratio',
        value: StrategyFormatters.ratio(metrics.sharpeRatio),
        color: AppColors.textPrimary,
      ),
      (
        label: 'Total Trades',
        value: StrategyFormatters.integer(metrics.totalTrades),
        color: AppColors.textPrimary,
      ),
      (
        label: 'Rata-rata Trade',
        value: StrategyFormatters.pct(metrics.avgTradeReturnPct),
        color: _signColor(metrics.avgTradeReturnPct),
      ),
      (
        label: 'Buy & Hold',
        value: StrategyFormatters.pct(metrics.buyAndHoldReturnPct),
        color: _signColor(metrics.buyAndHoldReturnPct),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        final spacing = AppSpacing.sm;
        final itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.value,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: item.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Color _signColor(double? value) {
    if (value == null) return AppColors.textSecondary;
    if (value > 0) return AppColors.positive;
    if (value < 0) return AppColors.negative;
    return AppColors.textPrimary;
  }
}

class _EquityCurveCard extends StatelessWidget {
  final List<EquityCurvePoint> curve;

  const _EquityCurveCard({required this.curve});

  @override
  Widget build(BuildContext context) {
    final strategySpots = <FlSpot>[];
    final buyHoldSpots = <FlSpot>[];
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (var i = 0; i < curve.length; i++) {
      final point = curve[i];
      strategySpots.add(FlSpot(i.toDouble(), point.equity));
      minY = math.min(minY, point.equity);
      maxY = math.max(maxY, point.equity);
      if (point.buyHold != null) {
        buyHoldSpots.add(FlSpot(i.toDouble(), point.buyHold!));
        minY = math.min(minY, point.buyHold!);
        maxY = math.max(maxY, point.buyHold!);
      }
    }

    if (!minY.isFinite || !maxY.isFinite) {
      return const SizedBox.shrink();
    }
    if ((maxY - minY).abs() < 1e-6) {
      minY -= 1;
      maxY += 1;
    } else {
      final pad = (maxY - minY) * 0.08;
      minY -= pad;
      maxY += pad;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kurva Ekuitas vs Buy & Hold', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: const [
              _LegendDot(color: AppColors.primary, label: 'Strategi'),
              _LegendDot(color: AppColors.textSecondary, label: 'Buy & Hold'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 210,
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.border.withValues(alpha: 0.45),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: math.max((curve.length / 3).floorToDouble(), 1),
                      getTitlesWidget: (value, meta) {
                        final idx = value.round();
                        if (idx < 0 || idx >= curve.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            StrategyFormatters.shortDate(curve[idx].timestamp),
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 56,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          StrategyFormatters.compactIdr(value),
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  if (buyHoldSpots.length >= 2)
                    LineChartBarData(
                      spots: buyHoldSpots,
                      isCurved: false,
                      color: AppColors.textSecondary,
                      barWidth: 1.8,
                      dashArray: [5, 4],
                      dotData: const FlDotData(show: false),
                    ),
                  LineChartBarData(
                    spots: strategySpots,
                    isCurved: false,
                    color: AppColors.primary,
                    barWidth: 2.4,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InOutSampleCard extends StatelessWidget {
  final BacktestMetrics? inSample;
  final BacktestMetrics? outOfSample;

  const _InOutSampleCard({this.inSample, this.outOfSample});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Perbandingan In-Sample vs Out-of-Sample',
            style: AppTypography.heading3,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _SampleColumn(
                  title: 'In-Sample',
                  metrics: inSample,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _SampleColumn(
                  title: 'Out-of-Sample',
                  metrics: outOfSample,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SampleColumn extends StatelessWidget {
  final String title;
  final BacktestMetrics? metrics;

  const _SampleColumn({required this.title, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _MiniStatRow(
            label: 'Return',
            value: StrategyFormatters.pct(metrics?.netReturnPct),
          ),
          _MiniStatRow(
            label: 'Win Rate',
            value: StrategyFormatters.pct(
              metrics?.winRatePct,
              showSign: false,
              decimals: 1,
            ),
          ),
          _MiniStatRow(
            label: 'Max DD',
            value: StrategyFormatters.pct(
              metrics?.maxDrawdownPct,
              showSign: false,
            ),
          ),
          _MiniStatRow(
            label: 'Sharpe',
            value: StrategyFormatters.ratio(metrics?.sharpeRatio),
          ),
          _MiniStatRow(
            label: 'Trades',
            value: StrategyFormatters.integer(metrics?.totalTrades),
          ),
        ],
      ),
    );
  }
}

class _MiniStatRow extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.caption),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalkForwardCard extends StatelessWidget {
  final List<WalkForwardFold> folds;
  final int positiveCount;

  const _WalkForwardCard({
    required this.folds,
    required this.positiveCount,
  });

  @override
  Widget build(BuildContext context) {
    var minY = 0.0;
    var maxY = 0.0;
    for (final f in folds) {
      minY = math.min(minY, f.strategyReturnPct);
      maxY = math.max(maxY, f.strategyReturnPct);
    }
    if ((maxY - minY).abs() < 1e-6) {
      minY = -5;
      maxY = 5;
    } else {
      final pad = (maxY - minY) * 0.18;
      minY = minY < 0 ? minY - pad : 0;
      maxY = maxY > 0 ? maxY + pad : 0;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Validasi Walk-Forward',
                  style: AppTypography.heading3,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: positiveCount >= (folds.length / 2)
                      ? AppColors.positiveBackground
                      : AppColors.warningBackground,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  '$positiveCount dari ${folds.length} fold positif',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: positiveCount >= (folds.length / 2)
                        ? AppColors.positive
                        : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 170,
            child: BarChart(
              BarChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: value == 0
                        ? AppColors.textMuted.withValues(alpha: 0.6)
                        : AppColors.border.withValues(alpha: 0.4),
                    strokeWidth: value == 0 ? 1.2 : 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) => Text(
                        '${value.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= folds.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'F${folds[idx].fold}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < folds.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: folds[i].strategyReturnPct,
                          width: 18,
                          borderRadius: BorderRadius.circular(4),
                          color: folds[i].strategyReturnPct >= 0
                              ? AppColors.positive
                              : AppColors.negative,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TradeLogCard extends StatelessWidget {
  final List<TradeRecord> trades;

  const _TradeLogCard({required this.trades});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Daftar Transaksi', style: AppTypography.heading3),
              ),
              Text(
                '${trades.length} transaksi',
                style: AppTypography.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (trades.isEmpty)
            Text(
              'Tidak ada transaksi yang tereksekusi pada rentang data ini.',
              style: AppTypography.bodySmall,
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: math.min(trades.length, 30),
              separatorBuilder: (_, _) =>
                  const Divider(color: AppColors.border, height: 16),
              itemBuilder: (context, index) {
                final t = trades[index];
                final isProfit = t.returnPct >= 0;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${StrategyFormatters.shortDate(t.entryTime)} → ${StrategyFormatters.shortDate(t.exitTime)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Beli ${StrategyFormatters.idr(t.entryPrice)} • Jual ${StrategyFormatters.idr(t.exitPrice)}',
                            style: AppTypography.caption,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(
                                AppRadius.full,
                              ),
                            ),
                            child: Text(
                              t.exitReasonIndonesian,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          StrategyFormatters.pct(t.returnPct),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isProfit
                                ? AppColors.positive
                                : AppColors.negative,
                          ),
                        ),
                        if (t.barsHeld != null)
                          Text(
                            '${t.barsHeld} bar',
                            style: AppTypography.caption,
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _AssumptionsCard extends StatelessWidget {
  final List<String> assumptions;

  const _AssumptionsCard({required this.assumptions});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Asumsi Pengujian', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.sm),
          for (final item in assumptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $item',
                style: AppTypography.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
