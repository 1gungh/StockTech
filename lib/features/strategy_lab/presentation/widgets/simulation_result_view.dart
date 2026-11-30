import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import 'strategy_lab_shared.dart';

/// Reusable read-only view for rendering a [SimulationResponse].
/// Used in both [SimulationTab] and [HistoryTab] detail view.
class SimulationResultView extends StatelessWidget {
  final SimulationResponse result;

  const SimulationResultView({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DisclaimerBanner(disclaimer: result.disclaimer),
        const SizedBox(height: AppSpacing.md),
        StrategyMetadataBanner(
          symbol: result.symbol,
          extraBadge:
              '${SimulationMethod.fromApi(result.method).label} • ${result.horizonDays}H • ${result.nPaths} jalur',
          dataStatus: result.dataStatus,
          metadata: result.metadata,
          range: result.dataPeriod,
          versionLabel: result.modelVersion != null
              ? 'Model ${result.modelVersion}'
              : null,
        ),
        if (result.percentileBands.length >= 2) ...[
          const SizedBox(height: AppSpacing.lg),
          _FanChartCard(
            bands: result.percentileBands,
            samplePaths: result.samplePaths,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _RiskMetricsRow(result: result),
        if (result.scenarios.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _ScenariosSection(scenarios: result.scenarios),
        ],
        if (result.finalPricePercentiles.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _PercentilesTableCard(
            pricePercentiles: result.finalPricePercentiles,
            returnPercentiles: result.returnPercentiles,
          ),
        ],
        if (result.histogram.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _ReturnHistogramCard(histogram: result.histogram),
        ],
        if (result.assumptions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _SimulationAssumptionsCard(assumptions: result.assumptions),
        ],
      ],
    );
  }
}

class _DisclaimerBanner extends StatelessWidget {
  final String? disclaimer;

  const _DisclaimerBanner({this.disclaimer});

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Simulasi probabilistik, bukan prediksi pasti',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                  ),
                ),
                if (disclaimer != null &&
                    disclaimer!.toLowerCase() !=
                        'simulasi probabilistik, bukan prediksi pasti.') ...[
                  const SizedBox(height: 2),
                  Text(
                    disclaimer!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FanChartCard extends StatelessWidget {
  final List<PercentileBand> bands;
  final List<List<double>> samplePaths;

  const _FanChartCard({
    required this.bands,
    required this.samplePaths,
  });

  @override
  Widget build(BuildContext context) {
    final p5Spots = <FlSpot>[];
    final p25Spots = <FlSpot>[];
    final p50Spots = <FlSpot>[];
    final p75Spots = <FlSpot>[];
    final p95Spots = <FlSpot>[];

    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final b in bands) {
      final x = b.step.toDouble();
      p5Spots.add(FlSpot(x, b.p5));
      p25Spots.add(FlSpot(x, b.p25));
      p50Spots.add(FlSpot(x, b.p50));
      p75Spots.add(FlSpot(x, b.p75));
      p95Spots.add(FlSpot(x, b.p95));
      minY = math.min(minY, b.p5);
      maxY = math.max(maxY, b.p95);
    }

    final limitedSamplePaths = samplePaths.take(5).toList(growable: false);
    final sampleBarData = <LineChartBarData>[];
    for (final path in limitedSamplePaths) {
      final spots = <FlSpot>[];
      for (var i = 0; i < path.length; i++) {
        spots.add(FlSpot(i.toDouble(), path[i]));
        minY = math.min(minY, path[i]);
        maxY = math.max(maxY, path[i]);
      }
      if (spots.length >= 2) {
        sampleBarData.add(
          LineChartBarData(
            spots: spots,
            isCurved: false,
            color: AppColors.aiViolet.withValues(alpha: 0.25),
            barWidth: 1.0,
            dotData: const FlDotData(show: false),
          ),
        );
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

    // Indices: 0=p5, 1=p25, 2=p50, 3=p75, 4=p95, 5..=samplePaths
    final lineBars = <LineChartBarData>[
      LineChartBarData(
        spots: p5Spots,
        isCurved: true,
        color: AppColors.primary.withValues(alpha: 0.25),
        barWidth: 1,
        dotData: const FlDotData(show: false),
      ),
      LineChartBarData(
        spots: p25Spots,
        isCurved: true,
        color: AppColors.primary.withValues(alpha: 0.45),
        barWidth: 1,
        dotData: const FlDotData(show: false),
      ),
      LineChartBarData(
        spots: p50Spots,
        isCurved: true,
        color: AppColors.primaryLight,
        barWidth: 2.6,
        dotData: const FlDotData(show: false),
      ),
      LineChartBarData(
        spots: p75Spots,
        isCurved: true,
        color: AppColors.primary.withValues(alpha: 0.45),
        barWidth: 1,
        dotData: const FlDotData(show: false),
      ),
      LineChartBarData(
        spots: p95Spots,
        isCurved: true,
        color: AppColors.primary.withValues(alpha: 0.25),
        barWidth: 1,
        dotData: const FlDotData(show: false),
      ),
      ...sampleBarData,
    ];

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
          const Text('Fan Chart Proyeksi Harga', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              _BandLegend(
                color: AppColors.primaryLight,
                label: 'Median (P50)',
              ),
              _BandLegend(
                color: AppColors.primary.withValues(alpha: 0.35),
                label: 'P25–P75',
              ),
              _BandLegend(
                color: AppColors.primary.withValues(alpha: 0.14),
                label: 'P5–P95',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 220,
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
                betweenBarsData: [
                  BetweenBarsData(
                    fromIndex: 0,
                    toIndex: 4,
                    color: AppColors.primary.withValues(alpha: 0.10),
                  ),
                  BetweenBarsData(
                    fromIndex: 1,
                    toIndex: 3,
                    color: AppColors.primary.withValues(alpha: 0.22),
                  ),
                ],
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
                      interval: math.max((bands.length / 4).floorToDouble(), 1),
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'H${value.toInt()}',
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 56,
                      getTitlesWidget: (value, meta) => Text(
                        StrategyFormatters.compactIdr(value),
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: lineBars,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskMetricsRow extends StatelessWidget {
  final SimulationResponse result;

  const _RiskMetricsRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        label: 'Probabilitas Profit',
        value: StrategyFormatters.probabilityPct(result.probabilityProfit),
        color: AppColors.positive,
      ),
      (
        label: 'VaR 95%',
        value: StrategyFormatters.pct(result.var95Pct),
        color: AppColors.negative,
      ),
      (
        label: 'Expected Shortfall 95%',
        value: StrategyFormatters.pct(result.expectedShortfall95Pct),
        color: AppColors.negative,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 460;
        if (wide) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MetricBox(
                    label: cards[i].label,
                    value: cards[i].value,
                    color: cards[i].color,
                  ),
                ),
              ],
            ],
          );
        }
        return Column(
          children: [
            _MetricBox(
              label: cards[0].label,
              value: cards[0].value,
              color: cards[0].color,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: cards[1].label,
                    value: cards[1].value,
                    color: cards[1].color,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MetricBox(
                    label: cards[2].label,
                    value: cards[2].value,
                    color: cards[2].color,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScenariosSection extends StatelessWidget {
  final List<SimulationScenario> scenarios;

  const _ScenariosSection({required this.scenarios});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Skenario Probabilistik', style: AppTypography.heading3),
        const SizedBox(height: AppSpacing.sm),
        for (final scenario in scenarios) ...[
          _ScenarioCard(scenario: scenario),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  final SimulationScenario scenario;

  const _ScenarioCard({required this.scenario});

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(scenario.name);
    final rangeText = scenario.returnRangePct.length >= 2
        ? '${StrategyFormatters.pct(scenario.returnRangePct[0], decimals: 1)} s/d ${StrategyFormatters.pct(scenario.returnRangePct[1], decimals: 1)}'
        : '—';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  scenario.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'Probabilitas ${StrategyFormatters.probabilityPct(scenario.probability)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rentang return: $rangeText',
                  style: AppTypography.bodySmall,
                ),
              ),
              Text(
                'Median: ${StrategyFormatters.idr(scenario.medianPrice)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (scenario.definition != null) ...[
            const SizedBox(height: 4),
            Text(
              scenario.definition!,
              style: AppTypography.caption,
            ),
          ],
        ],
      ),
    );
  }

  Color _accentColor(String name) {
    switch (name.toUpperCase()) {
      case 'BULLISH':
        return AppColors.positive;
      case 'BEARISH':
        return AppColors.negative;
      default:
        return AppColors.accentBlue;
    }
  }
}

class _PercentilesTableCard extends StatelessWidget {
  final Map<String, double> pricePercentiles;
  final Map<String, double> returnPercentiles;

  const _PercentilesTableCard({
    required this.pricePercentiles,
    required this.returnPercentiles,
  });

  static const _orderedKeys = ['p5', 'p10', 'p25', 'p50', 'p75', 'p90', 'p95'];

  @override
  Widget build(BuildContext context) {
    final keys = [
      for (final k in _orderedKeys)
        if (pricePercentiles.containsKey(k)) k,
      for (final k in pricePercentiles.keys)
        if (!_orderedKeys.contains(k)) k,
    ];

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
          const Text('Persentil Harga Akhir', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const Divider(color: AppColors.border, height: 12),
            Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    keys[i].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    StrategyFormatters.idr(pricePercentiles[keys[i]]),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (returnPercentiles.containsKey(keys[i]))
                  Text(
                    StrategyFormatters.pct(returnPercentiles[keys[i]], decimals: 1),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: (returnPercentiles[keys[i]] ?? 0) >= 0
                          ? AppColors.positive
                          : AppColors.negative,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ReturnHistogramCard extends StatelessWidget {
  final List<HistogramBin> histogram;

  const _ReturnHistogramCard({required this.histogram});

  @override
  Widget build(BuildContext context) {
    final maxCount = histogram.fold<int>(
      1,
      (prev, e) => math.max(prev, e.count),
    );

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
          const Text('Distribusi Return Akhir', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxCount * 1.15,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: AppColors.border.withValues(alpha: 0.4),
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
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(
                          fontSize: 9,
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
                        if (idx < 0 || idx >= histogram.length) {
                          return const SizedBox.shrink();
                        }
                        final step = math.max((histogram.length / 4).ceil(), 1);
                        if (idx % step != 0 && idx != histogram.length - 1) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${histogram[idx].fromPct.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < histogram.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: histogram[i].count.toDouble(),
                          width: histogram.length > 16 ? 8 : 14,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3),
                          ),
                          color: histogram[i].midpoint >= 0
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

class _SimulationAssumptionsCard extends StatelessWidget {
  final List<String> assumptions;

  const _SimulationAssumptionsCard({required this.assumptions});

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
          const Text('Asumsi Model Simulasi', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.sm),
          for (final item in assumptions)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• $item', style: AppTypography.bodySmall),
            ),
        ],
      ),
    );
  }
}

class _BandLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _BandLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
