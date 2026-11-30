import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import '../providers/strategy_lab_providers.dart';
import 'simulation_result_view.dart';
import 'strategy_lab_shared.dart';

class SimulationTab extends ConsumerWidget {
  const SimulationTab({super.key});

  static const List<int> _horizonOptions = [20, 60, 120, 252];
  static const List<int> _pathsOptions = [500, 1000, 2000];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedStock = ref.watch(selectedStockProvider);
    if (selectedStock == null) {
      return const SelectStockEmptyState(
        subtitle:
            'Pilih saham terlebih dahulu untuk menjalankan simulasi Monte Carlo.',
      );
    }

    final params = ref.watch(simulationParamsProvider);
    final builderPeriod = ref.watch(
      strategyBuilderProvider.select((c) => c.period),
    );
    final simState = ref.watch(simulationRunProvider);

    void triggerRun() {
      ref.read(simulationRunProvider.notifier).run(
            symbol: selectedStock.symbol,
            period: builderPeriod,
            params: params,
          );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildParametersCard(
            ref: ref,
            params: params,
            periodLabel: builderPeriod.label,
            isLoading: simState.isLoading,
            onRun: triggerRun,
          ),
          const SizedBox(height: AppSpacing.lg),
          simState.when(
            loading: () => const StrategyLoadingCard(
              message:
                  'Menjalankan simulasi Monte Carlo & menghitung distribusi skenario...',
            ),
            error: (error, _) => StrategyErrorCard(
              title: 'Simulasi Gagal Dijalankan',
              message: error.toString(),
              onRetry: triggerRun,
            ),
            data: (result) {
              if (result == null) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.auto_graph_rounded,
                        size: 36,
                        color: AppColors.primaryLight,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Atur parameter di atas lalu tekan "Jalankan Simulasi" untuk memproyeksikan distribusi harga ${selectedStock.symbol}.',
                        textAlign: TextAlign.center,
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                );
              }
              return SimulationResultView(result: result);
            },
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildParametersCard({
    required WidgetRef ref,
    required SimulationParams params,
    required String periodLabel,
    required bool isLoading,
    required VoidCallback onRun,
  }) {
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
                  'Parameter Simulasi Monte Carlo',
                  style: AppTypography.heading3,
                ),
              ),
              Text(
                'Data $periodLabel',
                style: AppTypography.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Horizon Hari Bursa', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final days in _horizonOptions)
                ChoiceChip(
                  label: Text('$days hari'),
                  selected: params.horizonDays == days,
                  onSelected: (_) {
                    ref.read(simulationParamsProvider.notifier).state =
                        params.copyWith(horizonDays: days);
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: params.horizonDays == days
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: params.horizonDays == days
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Jumlah Jalur (Paths)', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final n in _pathsOptions)
                ChoiceChip(
                  label: Text('$n jalur'),
                  selected: params.nPaths == n,
                  onSelected: (_) {
                    ref.read(simulationParamsProvider.notifier).state =
                        params.copyWith(nPaths: n);
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: params.nPaths == n
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: params.nPaths == n
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Metode Simulasi', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final method in SimulationMethod.values)
                ChoiceChip(
                  label: Text(method.label),
                  selected: params.method == method,
                  onSelected: (_) {
                    ref.read(simulationParamsProvider.notifier).state =
                        params.copyWith(method: method);
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: params.method == method
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: params.method == method
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onRun,
              icon: const Icon(Icons.auto_graph_rounded, size: 18),
              label: const Text('Jalankan Simulasi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                disabledBackgroundColor: AppColors.surfaceElevated,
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
}
