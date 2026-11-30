import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import '../providers/strategy_lab_providers.dart';

class StrategyBuilderTab extends ConsumerStatefulWidget {
  const StrategyBuilderTab({super.key});

  @override
  ConsumerState<StrategyBuilderTab> createState() => _StrategyBuilderTabState();
}

class _StrategyBuilderTabState extends ConsumerState<StrategyBuilderTab> {
  late final TextEditingController _nameController;
  late final TextEditingController _stopLossController;
  late final TextEditingController _takeProfitController;
  late final TextEditingController _positionSizeController;
  late final TextEditingController _initialCapitalController;
  late final TextEditingController _buyFeeController;
  late final TextEditingController _sellFeeController;
  late final TextEditingController _slippageController;

  String? _validationError;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(strategyBuilderProvider);
    _nameController = TextEditingController(text: cfg.strategyName);
    _stopLossController = TextEditingController(
      text: (cfg.stopLossPct ?? 5.0).toString(),
    );
    _takeProfitController = TextEditingController(
      text: (cfg.takeProfitPct ?? 10.0).toString(),
    );
    _positionSizeController = TextEditingController(
      text: cfg.positionSizePct.toString(),
    );
    _initialCapitalController = TextEditingController(
      text: cfg.initialCapital.round().toString(),
    );
    _buyFeeController = TextEditingController(text: cfg.buyFeePct.toString());
    _sellFeeController = TextEditingController(text: cfg.sellFeePct.toString());
    _slippageController = TextEditingController(
      text: cfg.slippagePct.toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _stopLossController.dispose();
    _takeProfitController.dispose();
    _positionSizeController.dispose();
    _initialCapitalController.dispose();
    _buyFeeController.dispose();
    _sellFeeController.dispose();
    _slippageController.dispose();
    super.dispose();
  }

  void _syncController(TextEditingController controller, String target) {
    if (controller.text != target) {
      controller.value = TextEditingValue(
        text: target,
        selection: TextSelection.collapsed(offset: target.length),
      );
    }
  }

  void _runBacktest(StockSearchResult stock, StrategyBuilderConfig config) {
    final error = config.validate();
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }
    setState(() => _validationError = null);
    ref
        .read(backtestRunProvider.notifier)
        .run(symbol: stock.symbol, config: config);
    ref.read(strategyLabTabProvider.notifier).state = 1;
  }

  void _runSimulation(StockSearchResult stock, StrategyBuilderConfig config) {
    setState(() => _validationError = null);
    final params = ref.read(simulationParamsProvider);
    ref
        .read(simulationRunProvider.notifier)
        .run(symbol: stock.symbol, period: config.period, params: params);
    ref.read(strategyLabTabProvider.notifier).state = 2;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<StrategyBuilderConfig>(strategyBuilderProvider, (prev, next) {
      if (prev?.strategyName != next.strategyName) {
        _syncController(_nameController, next.strategyName);
      }
      if (prev?.stopLossPct != next.stopLossPct && next.stopLossPct != null) {
        _syncController(_stopLossController, next.stopLossPct.toString());
      }
      if (prev?.takeProfitPct != next.takeProfitPct &&
          next.takeProfitPct != null) {
        _syncController(_takeProfitController, next.takeProfitPct.toString());
      }
      if (prev?.positionSizePct != next.positionSizePct) {
        _syncController(
          _positionSizeController,
          next.positionSizePct.toString(),
        );
      }
      if (prev?.initialCapital != next.initialCapital) {
        _syncController(
          _initialCapitalController,
          next.initialCapital.round().toString(),
        );
      }
      if (prev?.buyFeePct != next.buyFeePct) {
        _syncController(_buyFeeController, next.buyFeePct.toString());
      }
      if (prev?.sellFeePct != next.sellFeePct) {
        _syncController(_sellFeeController, next.sellFeePct.toString());
      }
      if (prev?.slippagePct != next.slippagePct) {
        _syncController(_slippageController, next.slippagePct.toString());
      }
    });

    final selectedStock = ref.watch(selectedStockProvider);
    final config = ref.watch(strategyBuilderProvider);
    final notifier = ref.read(strategyBuilderProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selectedStock == null) ...[
            _SelectStockNotice(),
            const SizedBox(height: AppSpacing.md),
          ],
          _buildGeneralSection(config, notifier),
          const SizedBox(height: AppSpacing.lg),
          _buildIndicatorsSection(context, config, notifier),
          const SizedBox(height: AppSpacing.lg),
          _buildConditionGroupCard(
            title: 'Kondisi Entry (Beli)',
            accent: AppColors.positive,
            group: config.entry,
            availableOperands: config.availableOperands,
            onLogicChanged: notifier.setEntryLogic,
            onAdd: () => notifier.addEntryCondition(),
            onUpdate: notifier.updateEntryCondition,
            onRemove: notifier.removeEntryCondition,
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildConditionGroupCard(
            title: 'Kondisi Exit (Jual)',
            accent: AppColors.negative,
            group: config.exit,
            availableOperands: config.availableOperands,
            onLogicChanged: notifier.setExitLogic,
            onAdd: () => notifier.addExitCondition(),
            onUpdate: notifier.updateExitCondition,
            onRemove: notifier.removeExitCondition,
          ),
          const SizedBox(height: AppSpacing.lg),
          _buildRiskAndCostsSection(config, notifier),
          if (_validationError != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.negativeBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.negative.withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _validationError!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          _buildActionButtons(selectedStock, config),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _buildGeneralSection(
    StrategyBuilderConfig config,
    StrategyBuilderNotifier notifier,
  ) {
    return _SectionCard(
      title: 'Konfigurasi Strategi',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nama Strategi', style: AppTypography.caption),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            style: AppTypography.body,
            onChanged: notifier.setName,
            decoration: _inputDecoration('Contoh: EMA 20/50 + RSI'),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Timeframe', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tf in StrategyTimeframe.values)
                _TimeframeChip(
                  timeframe: tf,
                  selected: config.timeframe == tf,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('Periode Data Historis', style: AppTypography.caption),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final period in StrategyPeriod.values)
                ChoiceChip(
                  label: Text(period.label),
                  selected: config.period == period,
                  onSelected: (_) => notifier.setPeriod(period),
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: config.period == period
                        ? AppColors.white
                        : AppColors.textSecondary,
                  ),
                  side: BorderSide(
                    color: config.period == period
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIndicatorsSection(
    BuildContext context,
    StrategyBuilderConfig config,
    StrategyBuilderNotifier notifier,
  ) {
    return _SectionCard(
      title: 'Indikator Teknis',
      trailing: TextButton.icon(
        onPressed: () => _showAddIndicatorSheet(context, notifier),
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Tambah'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      child: config.indicators.isEmpty
          ? Text(
              'Belum ada indikator. Tambahkan indikator agar operand tersedia untuk kondisi entry/exit.',
              style: AppTypography.bodySmall,
            )
          : Column(
              children: [
                for (var i = 0; i < config.indicators.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _IndicatorRow(
                    indicator: config.indicators[i],
                    onEdit: () => _showEditIndicatorDialog(
                      context,
                      config.indicators[i],
                      notifier,
                    ),
                    onDelete: () =>
                        notifier.removeIndicator(config.indicators[i].id),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildConditionGroupCard({
    required String title,
    required Color accent,
    required ConditionGroup group,
    required List<String> availableOperands,
    required ValueChanged<LogicOperator> onLogicChanged,
    required VoidCallback onAdd,
    required ValueChanged<StrategyCondition> onUpdate,
    required ValueChanged<String> onRemove,
  }) {
    return _SectionCard(
      title: title,
      accent: accent,
      trailing: TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 16),
        label: const Text('Kondisi'),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryLight,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Logika grup:', style: AppTypography.caption),
              const SizedBox(width: AppSpacing.sm),
              for (final op in LogicOperator.values) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(op.apiValue),
                    selected: group.logic == op,
                    onSelected: (_) => onLogicChanged(op),
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surfaceElevated,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: group.logic == op
                          ? AppColors.white
                          : AppColors.textSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: group.logic == op
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (group.conditions.isEmpty)
            Text(
              'Belum ada kondisi. Tambahkan minimal 1 kondisi.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.warning,
              ),
            )
          else
            for (var i = 0; i < group.conditions.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Center(
                    child: Text(
                      group.logic.apiValue,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ),
                ),
              _ConditionEditorRow(
                key: ValueKey(group.conditions[i].id),
                condition: group.conditions[i],
                availableOperands: availableOperands,
                onChanged: onUpdate,
                onDelete: () => onRemove(group.conditions[i].id),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildRiskAndCostsSection(
    StrategyBuilderConfig config,
    StrategyBuilderNotifier notifier,
  ) {
    return _SectionCard(
      title: 'Manajemen Risiko, Biaya & Walk-Forward',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Stop Loss (%)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Switch.adaptive(
                value: config.stopLossEnabled,
                activeTrackColor: AppColors.primary,
                onChanged: (v) => notifier.setStopLoss(enabled: v),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                width: 92,
                child: TextField(
                  controller: _stopLossController,
                  enabled: config.stopLossEnabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: AppTypography.body,
                  decoration: _inputDecoration('5.0', suffix: '%'),
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setStopLoss(pct: parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Take Profit (%)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Switch.adaptive(
                value: config.takeProfitEnabled,
                activeTrackColor: AppColors.primary,
                onChanged: (v) => notifier.setTakeProfit(enabled: v),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                width: 92,
                child: TextField(
                  controller: _takeProfitController,
                  enabled: config.takeProfitEnabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: AppTypography.body,
                  decoration: _inputDecoration('10.0', suffix: '%'),
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setTakeProfit(pct: parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _LabeledNumberField(
                  label: 'Ukuran Posisi (%)',
                  controller: _positionSizeController,
                  suffix: '%',
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setPositionSizePct(parsed);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LabeledNumberField(
                  label: 'Modal Awal (IDR)',
                  controller: _initialCapitalController,
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', ''));
                    if (parsed != null) notifier.setInitialCapital(parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _LabeledNumberField(
                  label: 'Biaya Beli (%)',
                  controller: _buyFeeController,
                  suffix: '%',
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setBuyFeePct(parsed);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LabeledNumberField(
                  label: 'Biaya Jual (%)',
                  controller: _sellFeeController,
                  suffix: '%',
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setSellFeePct(parsed);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LabeledNumberField(
                  label: 'Slippage (%)',
                  controller: _slippageController,
                  suffix: '%',
                  onChanged: (v) {
                    final parsed = double.tryParse(v.replaceAll(',', '.'));
                    if (parsed != null) notifier.setSlippagePct(parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Walk-Forward Folds',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Jumlah lipatan validasi out-of-sample (2–10)',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: config.walkForwardFolds > 2
                    ? () => notifier.setWalkForwardFolds(
                          config.walkForwardFolds - 1,
                        )
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
                color: AppColors.textSecondary,
              ),
              Text(
                '${config.walkForwardFolds}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              IconButton(
                onPressed: config.walkForwardFolds < 10
                    ? () => notifier.setWalkForwardFolds(
                          config.walkForwardFolds + 1,
                        )
                    : null,
                icon: const Icon(Icons.add_circle_outline),
                color: AppColors.primaryLight,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    StockSearchResult? selectedStock,
    StrategyBuilderConfig config,
  ) {
    final canRun = selectedStock != null;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            key: const Key('run_backtest_button'),
            onPressed: canRun
                ? () => _runBacktest(selectedStock, config)
                : null,
            icon: const Icon(Icons.play_arrow_rounded, size: 20),
            label: const Text('Jalankan Backtest'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              disabledBackgroundColor: AppColors.surfaceElevated,
              disabledForegroundColor: AppColors.textMuted,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            key: const Key('run_simulation_button'),
            onPressed: canRun
                ? () => _runSimulation(selectedStock, config)
                : null,
            icon: const Icon(Icons.auto_graph_rounded, size: 18),
            label: const Text('Jalankan Simulasi'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
              disabledForegroundColor: AppColors.textMuted,
              side: BorderSide(
                color: canRun ? AppColors.primary : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddIndicatorSheet(
    BuildContext context,
    StrategyBuilderNotifier notifier,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih Indikator', style: AppTypography.heading3),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: IndicatorType.values.length,
                    separatorBuilder: (_, _) =>
                        const Divider(color: AppColors.border, height: 1),
                    itemBuilder: (_, index) {
                      final type = IndicatorType.values[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          type.shortName,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          type.fullName,
                          style: AppTypography.caption,
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline,
                          color: AppColors.primaryLight,
                        ),
                        onTap: () {
                          notifier.addIndicator(type);
                          Navigator.of(ctx).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditIndicatorDialog(
    BuildContext context,
    IndicatorConfig indicator,
    StrategyBuilderNotifier notifier,
  ) {
    final controllers = <String, TextEditingController>{
      for (final entry in indicator.parameters.entries)
        entry.key: TextEditingController(text: entry.value.toString()),
    };

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text(
            'Ubah Parameter ${indicator.type.shortName}',
            style: AppTypography.heading3,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in controllers.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: TextField(
                    controller: entry.value,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppTypography.body,
                    decoration: _inputDecoration(entry.key).copyWith(
                      labelText: _paramLabel(entry.key),
                      labelStyle: AppTypography.caption,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final updated = <String, num>{};
                for (final entry in controllers.entries) {
                  final raw = entry.value.text.trim().replaceAll(',', '.');
                  final parsed = double.tryParse(raw);
                  if (parsed != null && parsed > 0) {
                    updated[entry.key] =
                        entry.key == 'std_dev' ? parsed : parsed.round();
                  } else {
                    updated[entry.key] = indicator.parameters[entry.key] ?? 14;
                  }
                }
                notifier.updateIndicator(indicator.id, updated);
                Navigator.of(ctx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    ).then((_) {
      for (final c in controllers.values) {
        c.dispose();
      }
    });
  }

  String _paramLabel(String key) {
    switch (key) {
      case 'period':
        return 'Periode';
      case 'fast':
        return 'Fast Period';
      case 'slow':
        return 'Slow Period';
      case 'signal':
        return 'Signal Period';
      case 'std_dev':
        return 'Standar Deviasi (k)';
      default:
        return key;
    }
  }
}

class _SelectStockNotice extends StatelessWidget {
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
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Pilih saham terlebih dahulu pada kolom pencarian di atas untuk menjalankan backtest atau simulasi.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Color? accent;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.accent,
    this.trailing,
    required this.child,
  });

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
              if (accent != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(child: Text(title, style: AppTypography.heading3)),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _TimeframeChip extends StatelessWidget {
  final StrategyTimeframe timeframe;
  final bool selected;

  const _TimeframeChip({required this.timeframe, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primary
            : AppColors.surfaceElevated.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            timeframe.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.white : AppColors.textMuted,
            ),
          ),
          if (!timeframe.enabled) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: const Text(
                'segera',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IndicatorRow extends StatelessWidget {
  final IndicatorConfig indicator;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _IndicatorRow({
    required this.indicator,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  indicator.summaryLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Operand: ${indicator.operands.join(', ')}',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.tune_rounded, size: 18),
            color: AppColors.primaryLight,
            tooltip: 'Ubah parameter',
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: AppColors.negative,
            tooltip: 'Hapus indikator',
          ),
        ],
      ),
    );
  }
}

class _ConditionEditorRow extends StatefulWidget {
  final StrategyCondition condition;
  final List<String> availableOperands;
  final ValueChanged<StrategyCondition> onChanged;
  final VoidCallback onDelete;

  const _ConditionEditorRow({
    super.key,
    required this.condition,
    required this.availableOperands,
    required this.onChanged,
    required this.onDelete,
  });

  @override
  State<_ConditionEditorRow> createState() => _ConditionEditorRowState();
}

class _ConditionEditorRowState extends State<_ConditionEditorRow> {
  static const String _numericOption = '__NUMERIC__';
  late bool _rightIsNumeric;
  late TextEditingController _numericController;

  @override
  void initState() {
    super.initState();
    _rightIsNumeric = _isNumericLiteral(widget.condition.right);
    _numericController = TextEditingController(
      text: _rightIsNumeric ? widget.condition.right : '50',
    );
  }

  @override
  void didUpdateWidget(covariant _ConditionEditorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.condition.right != widget.condition.right) {
      final numeric = _isNumericLiteral(widget.condition.right);
      _rightIsNumeric = numeric;
      if (numeric && _numericController.text != widget.condition.right) {
        _numericController.text = widget.condition.right;
      }
    }
  }

  @override
  void dispose() {
    _numericController.dispose();
    super.dispose();
  }

  bool _isNumericLiteral(String value) {
    return double.tryParse(value.trim()) != null;
  }

  @override
  Widget build(BuildContext context) {
    final leftOptions = <String>[
      ...widget.availableOperands,
      if (!widget.availableOperands.contains(widget.condition.left))
        widget.condition.left,
    ];
    final rightOptions = <String>[
      ...widget.availableOperands,
      if (!_rightIsNumeric &&
          !widget.availableOperands.contains(widget.condition.right))
        widget.condition.right,
      _numericOption,
    ];

    final selectedRightDropdown = _rightIsNumeric
        ? _numericOption
        : widget.condition.right;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: widget.condition.left,
                  isExpanded: true,
                  dropdownColor: AppColors.surfaceElevated,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _compactDropdownDecoration('Operand Kiri'),
                  items: [
                    for (final op in leftOptions)
                      DropdownMenuItem(
                        value: op,
                        child: Text(op, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      widget.onChanged(widget.condition.copyWith(left: v));
                    }
                  },
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: widget.onDelete,
                icon: const Icon(Icons.close_rounded, size: 18),
                color: AppColors.negative,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                flex: 5,
                child: DropdownButtonFormField<ConditionOperator>(
                  initialValue: widget.condition.op,
                  isExpanded: true,
                  dropdownColor: AppColors.surfaceElevated,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _compactDropdownDecoration('Operator'),
                  items: [
                    for (final op in ConditionOperator.values)
                      DropdownMenuItem(
                        value: op,
                        child: Text(
                          op.display,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      widget.onChanged(widget.condition.copyWith(op: v));
                    }
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 5,
                child: DropdownButtonFormField<String>(
                  initialValue: selectedRightDropdown,
                  isExpanded: true,
                  dropdownColor: AppColors.surfaceElevated,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                  ),
                  decoration: _compactDropdownDecoration('Operand Kanan'),
                  items: [
                    for (final op in rightOptions)
                      DropdownMenuItem(
                        value: op,
                        child: Text(
                          op == _numericOption ? 'Angka (Nilai)' : op,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    if (v == _numericOption) {
                      setState(() => _rightIsNumeric = true);
                      final literal = _numericController.text.trim().isEmpty
                          ? '50'
                          : _numericController.text.trim();
                      widget.onChanged(widget.condition.copyWith(right: literal));
                    } else {
                      setState(() => _rightIsNumeric = false);
                      widget.onChanged(widget.condition.copyWith(right: v));
                    }
                  },
                ),
              ),
            ],
          ),
          if (_rightIsNumeric) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _numericController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: AppTypography.body,
              decoration: _inputDecoration('Masukkan angka (mis. 30, 70)'),
              onChanged: (v) {
                widget.onChanged(
                  widget.condition.copyWith(right: v.trim().replaceAll(',', '.')),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  InputDecoration _compactDropdownDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 11, color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.inputBackground,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

class _LabeledNumberField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? suffix;
  final ValueChanged<String> onChanged;

  const _LabeledNumberField({
    required this.label,
    required this.controller,
    this.suffix,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTypography.body,
          decoration: _inputDecoration('', suffix: suffix),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

InputDecoration _inputDecoration(String hint, {String? suffix}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
    suffixText: suffix,
    suffixStyle: AppTypography.caption,
    filled: true,
    fillColor: AppColors.inputBackground,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
    ),
  );
}
