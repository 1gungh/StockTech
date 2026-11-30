import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/datasources/strategy_lab_remote_data_source.dart';
import '../../domain/models/strategy_models.dart';
import '../providers/strategy_lab_providers.dart';
import 'backtest_result_view.dart';
import 'simulation_result_view.dart';
import 'strategy_lab_shared.dart';

enum _HistoryFilter {
  all('Semua'),
  backtest('Backtest'),
  simulation('Simulasi');

  final String label;
  const _HistoryFilter(this.label);
}

class HistoryTab extends ConsumerStatefulWidget {
  const HistoryTab({super.key});

  @override
  ConsumerState<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<HistoryTab> {
  _HistoryFilter _filter = _HistoryFilter.all;
  final List<HistoryItem> _selectedForCompare = [];

  void _toggleCompare(HistoryItem item) {
    if (!item.isBacktest) return;
    setState(() {
      final existsIndex = _selectedForCompare.indexWhere(
        (e) => e.id == item.id,
      );
      if (existsIndex >= 0) {
        _selectedForCompare.removeAt(existsIndex);
      } else {
        if (_selectedForCompare.length >= 2) {
          _selectedForCompare.removeAt(0);
        }
        _selectedForCompare.add(item);
      }
    });
  }

  void _openDetailSheet(HistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.5,
          maxChildSize: 0.96,
          builder: (_, scrollController) {
            return _HistoryDetailSheet(
              item: item,
              scrollController: scrollController,
            );
          },
        );
      },
    );
  }

  void _openCompareSheet() {
    if (_selectedForCompare.length != 2) return;
    final first = _selectedForCompare[0];
    final second = _selectedForCompare[1];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, scrollController) {
            return _BacktestCompareSheet(
              first: first,
              second: second,
              scrollController: scrollController,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(strategyHistoryProvider);

    return historyAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.pageHorizontal),
        child: StrategyLoadingCard(message: 'Memuat riwayat eksperimen...'),
      ),
      error: (error, _) {
        final isUnauthorized =
            error is StrategyLabApiException && error.isUnauthorized;
        if (isUnauthorized) {
          return Center(
            child: Padding(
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
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 38,
                      color: AppColors.primaryLight,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Masuk untuk melihat riwayat eksperimen',
                      textAlign: TextAlign.center,
                      style: AppTypography.heading3,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Hasil backtest dan simulasi Anda akan tersimpan otomatis saat masuk ke akun StockTech.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
          child: StrategyErrorCard(
            title: 'Gagal Memuat Riwayat',
            message: error.toString(),
            onRetry: () => ref.invalidate(strategyHistoryProvider),
          ),
        );
      },
      data: (items) {
        final filtered = items.where((item) {
          switch (_filter) {
            case _HistoryFilter.all:
              return true;
            case _HistoryFilter.backtest:
              return item.isBacktest;
            case _HistoryFilter.simulation:
              return item.isSimulation;
          }
        }).toList(growable: false);

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            ref.invalidate(strategyHistoryProvider);
            await ref.read(strategyHistoryProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageHorizontal,
              vertical: AppSpacing.md,
            ),
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final f in _HistoryFilter.values)
                    ChoiceChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surfaceElevated,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _filter == f
                            ? AppColors.white
                            : AppColors.textSecondary,
                      ),
                      side: BorderSide(
                        color: _filter == f
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                ],
              ),
              if (_selectedForCompare.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_selectedForCompare.length}/2 backtest dipilih untuk dibandingkan',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _selectedForCompare.clear()),
                        child: const Text(
                          'Reset',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _selectedForCompare.length == 2
                            ? _openCompareSheet
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Bandingkan'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 36,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Belum ada riwayat eksperimen.',
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                for (final item in filtered) ...[
                  _HistoryCard(
                    item: item,
                    selectedForCompare: _selectedForCompare.any(
                      (e) => e.id == item.id,
                    ),
                    onTap: () => _openDetailSheet(item),
                    onToggleCompare: item.isBacktest
                        ? () => _toggleCompare(item)
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        );
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final HistoryItem item;
  final bool selectedForCompare;
  final VoidCallback onTap;
  final VoidCallback? onToggleCompare;

  const _HistoryCard({
    required this.item,
    required this.selectedForCompare,
    required this.onTap,
    this.onToggleCompare,
  });

  @override
  Widget build(BuildContext context) {
    final metric = item.headlineMetric;
    final metricValue = metric?.value;
    final metricText = metric == null
        ? '—'
        : metricValue == null
            ? '—'
            : '${metricValue > 0 ? '+' : ''}${metricValue.toStringAsFixed(2)}${metric.unit ?? ''}';

    final metricColor = metricValue == null
        ? AppColors.textSecondary
        : metricValue >= 0
            ? AppColors.positive
            : AppColors.negative;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: selectedForCompare ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onToggleCompare != null)
              Padding(
                padding: const EdgeInsets.only(right: 6, top: 2),
                child: Checkbox(
                  value: selectedForCompare,
                  onChanged: (_) => onToggleCompare!(),
                  activeColor: AppColors.primary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.isBacktest
                              ? AppColors.primary.withValues(alpha: 0.18)
                              : AppColors.accentBlue.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                        child: Text(
                          item.isBacktest ? 'Backtest' : 'Simulasi',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: item.isBacktest
                                ? AppColors.primaryLight
                                : AppColors.accentBlue,
                          ),
                        ),
                      ),
                      Text(
                        item.symbol,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${StrategyFormatters.dateTime(item.createdAt)}'
                    '${item.dataSource != null ? ' • ${item.dataSource}' : ''}',
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  metric?.label ?? 'Metrik',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 2),
                Text(
                  metricText,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: metricColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryDetailSheet extends ConsumerWidget {
  final HistoryItem item;
  final ScrollController scrollController;

  const _HistoryDetailSheet({
    required this.item,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(historyDetailProvider(item.id));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.symbol} • ${item.name}',
                      style: AppTypography.heading3,
                    ),
                    Text(
                      'Tersimpan ${StrategyFormatters.dateTime(item.createdAt)} (Read-only)',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.border, height: 1),
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            children: [
              detailAsync.when(
                loading: () => const StrategyLoadingCard(
                  message: 'Memuat detail eksperimen...',
                ),
                error: (error, _) => StrategyErrorCard(
                  title: 'Gagal Memuat Detail',
                  message: error.toString(),
                  onRetry: () => ref.invalidate(historyDetailProvider(item.id)),
                ),
                data: (detail) {
                  if (detail.backtestResult != null) {
                    return BacktestResultView(result: detail.backtestResult!);
                  }
                  if (detail.simulationResult != null) {
                    return SimulationResultView(
                      result: detail.simulationResult!,
                    );
                  }
                  return const StrategyErrorCard(
                    title: 'Data Tidak Tersedia',
                    message: 'Hasil eksperimen tidak dapat ditampilkan.',
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ],
    );
  }
}

class _BacktestCompareSheet extends ConsumerWidget {
  final HistoryItem first;
  final HistoryItem second;
  final ScrollController scrollController;

  const _BacktestCompareSheet({
    required this.first,
    required this.second,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstAsync = ref.watch(historyDetailProvider(first.id));
    final secondAsync = ref.watch(historyDetailProvider(second.id));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Perbandingan Backtest',
                  style: AppTypography.heading3,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.border, height: 1),
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
            children: [
              if (firstAsync.isLoading || secondAsync.isLoading)
                const StrategyLoadingCard(
                  message: 'Memuat kedua hasil backtest...',
                )
              else if (firstAsync.hasError || secondAsync.hasError)
                StrategyErrorCard(
                  title: 'Gagal Memuat Perbandingan',
                  message:
                      '${firstAsync.error ?? secondAsync.error ?? 'Terjadi kesalahan.'}',
                  onRetry: () {
                    ref.invalidate(historyDetailProvider(first.id));
                    ref.invalidate(historyDetailProvider(second.id));
                  },
                )
              else
                _CompareMetricsTable(
                  leftTitle: '${first.symbol}\n${first.name}',
                  rightTitle: '${second.symbol}\n${second.name}',
                  left: firstAsync.value?.backtestResult?.metrics,
                  right: secondAsync.value?.backtestResult?.metrics,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompareMetricsTable extends StatelessWidget {
  final String leftTitle;
  final String rightTitle;
  final BacktestMetrics? left;
  final BacktestMetrics? right;

  const _CompareMetricsTable({
    required this.leftTitle,
    required this.rightTitle,
    required this.left,
    required this.right,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String a, String b})>[
      (
        label: 'Net Return',
        a: StrategyFormatters.pct(left?.netReturnPct),
        b: StrategyFormatters.pct(right?.netReturnPct),
      ),
      (
        label: 'CAGR',
        a: StrategyFormatters.pct(left?.cagrPct),
        b: StrategyFormatters.pct(right?.cagrPct),
      ),
      (
        label: 'Win Rate',
        a: StrategyFormatters.pct(
          left?.winRatePct,
          showSign: false,
          decimals: 1,
        ),
        b: StrategyFormatters.pct(
          right?.winRatePct,
          showSign: false,
          decimals: 1,
        ),
      ),
      (
        label: 'Profit Factor',
        a: StrategyFormatters.ratio(left?.profitFactor),
        b: StrategyFormatters.ratio(right?.profitFactor),
      ),
      (
        label: 'Max Drawdown',
        a: StrategyFormatters.pct(left?.maxDrawdownPct, showSign: false),
        b: StrategyFormatters.pct(right?.maxDrawdownPct, showSign: false),
      ),
      (
        label: 'Sharpe Ratio',
        a: StrategyFormatters.ratio(left?.sharpeRatio),
        b: StrategyFormatters.ratio(right?.sharpeRatio),
      ),
      (
        label: 'Total Trades',
        a: StrategyFormatters.integer(left?.totalTrades),
        b: StrategyFormatters.integer(right?.totalTrades),
      ),
      (
        label: 'Buy & Hold',
        a: StrategyFormatters.pct(left?.buyAndHoldReturnPct),
        b: StrategyFormatters.pct(right?.buyAndHoldReturnPct),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                flex: 4,
                child: Text('Metrik', style: AppTypography.caption),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  leftTitle,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: Text(
                  rightTitle,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accentBlue,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: AppColors.border, height: 20),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(color: AppColors.border, height: 14),
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(rows[i].label, style: AppTypography.bodySmall),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    rows[i].a,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    rows[i].b,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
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
