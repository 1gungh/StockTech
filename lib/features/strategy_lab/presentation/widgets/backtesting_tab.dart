import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../providers/strategy_lab_providers.dart';
import 'backtest_result_view.dart';
import 'strategy_lab_shared.dart';

class BacktestingTab extends ConsumerWidget {
  const BacktestingTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStock = ref.watch(selectedStockProvider);
    if (selectedStock == null) {
      return const SelectStockEmptyState(
        subtitle:
            'Pilih saham terlebih dahulu untuk melihat dan menjalankan hasil backtesting historis.',
      );
    }

    final backtestState = ref.watch(backtestRunProvider);
    final builderConfig = ref.watch(strategyBuilderProvider);

    void triggerRun() {
      final error = builderConfig.validate();
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
        return;
      }
      ref
          .read(backtestRunProvider.notifier)
          .run(symbol: selectedStock.symbol, config: builderConfig);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.md,
      ),
      child: backtestState.when(
        loading: () => const StrategyLoadingCard(
          message:
              'Menjalankan backtest historis, menghitung metrik, dan validasi walk-forward...',
        ),
        error: (error, _) => StrategyErrorCard(
          title: 'Backtest Gagal Dijalankan',
          message: error.toString(),
          onRetry: triggerRun,
        ),
        data: (result) {
          if (result == null) {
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
                  const Icon(
                    Icons.bar_chart_rounded,
                    size: 40,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Siap Menguji ${selectedStock.symbol}',
                    style: AppTypography.heading3,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Strategi "${builderConfig.strategyName}" (${builderConfig.period.label}) belum dijalankan.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: triggerRun,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Jalankan Backtest'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result.strategyName ?? builderConfig.strategyName,
                      style: AppTypography.heading3,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: triggerRun,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Uji Ulang'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryLight,
                      side: const BorderSide(color: AppColors.border),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              BacktestResultView(result: result),
              const SizedBox(height: AppSpacing.xl),
            ],
          );
        },
      ),
    );
  }
}
