import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../data/datasources/strategy_lab_remote_data_source.dart';
import '../../domain/models/strategy_models.dart';

/// Remote data source for Strategy Lab APIs, sharing `marketDioProvider` and Bearer token.
final strategyLabDataSourceProvider = Provider<StrategyLabRemoteDataSource>((
  ref,
) {
  return StrategyLabRemoteDataSource(
    dio: ref.watch(marketDioProvider),
    getAccessToken: ref.watch(authLocalDataSourceProvider).getAccessToken,
  );
});

/// Active tab index in Strategy Lab (0=Builder, 1=Backtesting, 2=Simulasi, 3=Riwayat, 4=Template).
final strategyLabTabProvider = StateProvider<int>((ref) => 0);

/// Currently selected stock for Strategy Lab. Starts `null` (search-first workflow).
final selectedStockProvider = StateProvider<StockSearchResult?>((ref) => null);

/// Debounced stock search query.
final stockSearchQueryProvider = StateProvider<String>((ref) => '');

/// Search results from `GET /stocks/search?q=`.
final stockSearchResultsProvider =
    FutureProvider.autoDispose.family<List<StockSearchResult>, String>((
      ref,
      query,
    ) async {
      final trimmed = query.trim();
      if (trimmed.isEmpty) return const [];
      return ref.watch(strategyLabDataSourceProvider).searchStocks(trimmed);
    });

/// Manages the Strategy Builder configuration state.
class StrategyBuilderNotifier extends StateNotifier<StrategyBuilderConfig> {
  int _counter = 100;

  StrategyBuilderNotifier() : super(StrategyBuilderConfig.initial());

  String _nextId(String prefix) {
    _counter += 1;
    return '$prefix-$_counter';
  }

  void setName(String name) {
    state = state.copyWith(strategyName: name);
  }

  void setPeriod(StrategyPeriod period) {
    state = state.copyWith(period: period);
  }

  void addIndicator(IndicatorType type, {Map<String, num>? parameters}) {
    final config = IndicatorConfig(
      id: _nextId('ind'),
      type: type,
      parameters: parameters ?? Map<String, num>.from(type.defaultParameters),
    );
    state = state.copyWith(indicators: [...state.indicators, config]);
  }

  void updateIndicator(String id, Map<String, num> parameters) {
    state = state.copyWith(
      indicators: [
        for (final item in state.indicators)
          if (item.id == id)
            item.copyWith(parameters: Map<String, num>.from(parameters))
          else
            item,
      ],
    );
  }

  void removeIndicator(String id) {
    state = state.copyWith(
      indicators: state.indicators.where((item) => item.id != id).toList(),
    );
  }

  void setEntryLogic(LogicOperator logic) {
    state = state.copyWith(entry: state.entry.copyWith(logic: logic));
  }

  void addEntryCondition({String? left, ConditionOperator? op, String? right}) {
    final operands = state.availableOperands;
    final defaultLeft = left ?? (operands.length > 5 ? operands[5] : 'CLOSE');
    final defaultRight = right ?? (operands.length > 6 ? operands[6] : '50');
    final condition = StrategyCondition(
      id: _nextId('entry'),
      left: defaultLeft,
      op: op ?? ConditionOperator.gt,
      right: defaultRight,
    );
    state = state.copyWith(
      entry: state.entry.copyWith(
        conditions: [...state.entry.conditions, condition],
      ),
    );
  }

  void updateEntryCondition(StrategyCondition updated) {
    state = state.copyWith(
      entry: state.entry.copyWith(
        conditions: [
          for (final c in state.entry.conditions)
            if (c.id == updated.id) updated else c,
        ],
      ),
    );
  }

  void removeEntryCondition(String id) {
    state = state.copyWith(
      entry: state.entry.copyWith(
        conditions: state.entry.conditions.where((c) => c.id != id).toList(),
      ),
    );
  }

  void setExitLogic(LogicOperator logic) {
    state = state.copyWith(exit: state.exit.copyWith(logic: logic));
  }

  void addExitCondition({String? left, ConditionOperator? op, String? right}) {
    final operands = state.availableOperands;
    final defaultLeft = left ?? (operands.length > 5 ? operands[5] : 'CLOSE');
    final defaultRight = right ?? (operands.length > 6 ? operands[6] : '70');
    final condition = StrategyCondition(
      id: _nextId('exit'),
      left: defaultLeft,
      op: op ?? ConditionOperator.lt,
      right: defaultRight,
    );
    state = state.copyWith(
      exit: state.exit.copyWith(
        conditions: [...state.exit.conditions, condition],
      ),
    );
  }

  void updateExitCondition(StrategyCondition updated) {
    state = state.copyWith(
      exit: state.exit.copyWith(
        conditions: [
          for (final c in state.exit.conditions)
            if (c.id == updated.id) updated else c,
        ],
      ),
    );
  }

  void removeExitCondition(String id) {
    state = state.copyWith(
      exit: state.exit.copyWith(
        conditions: state.exit.conditions.where((c) => c.id != id).toList(),
      ),
    );
  }

  void setStopLoss({bool? enabled, double? pct}) {
    state = state.copyWith(
      stopLossEnabled: enabled ?? state.stopLossEnabled,
      stopLossPct: pct ?? state.stopLossPct,
    );
  }

  void setTakeProfit({bool? enabled, double? pct}) {
    state = state.copyWith(
      takeProfitEnabled: enabled ?? state.takeProfitEnabled,
      takeProfitPct: pct ?? state.takeProfitPct,
    );
  }

  void setPositionSizePct(double pct) {
    state = state.copyWith(positionSizePct: pct);
  }

  void setInitialCapital(double capital) {
    state = state.copyWith(initialCapital: capital);
  }

  void setBuyFeePct(double pct) {
    state = state.copyWith(buyFeePct: pct);
  }

  void setSellFeePct(double pct) {
    state = state.copyWith(sellFeePct: pct);
  }

  void setSlippagePct(double pct) {
    state = state.copyWith(slippagePct: pct);
  }

  void setWalkForwardFolds(int folds) {
    state = state.copyWith(walkForwardFolds: folds);
  }

  void loadFromTemplate(StrategyTemplateItem template) {
    state = template.toBuilderConfig();
  }
}

final strategyBuilderProvider =
    StateNotifierProvider<StrategyBuilderNotifier, StrategyBuilderConfig>(
      (ref) => StrategyBuilderNotifier(),
    );

/// Executes `POST /strategies/backtest` and tracks idle/loading/error/data states.
class BacktestRunNotifier
    extends StateNotifier<AsyncValue<BacktestResponse?>> {
  final Ref _ref;

  BacktestRunNotifier(this._ref) : super(const AsyncData(null));

  Future<void> run({
    required String symbol,
    required StrategyBuilderConfig config,
  }) async {
    state = const AsyncLoading();
    try {
      final payload = config.toBacktestJson(symbol);
      final result = await _ref
          .read(strategyLabDataSourceProvider)
          .runBacktest(payload);
      state = AsyncData(result);
      _ref.invalidate(strategyHistoryProvider);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  void reset() {
    state = const AsyncData(null);
  }
}

final backtestRunProvider =
    StateNotifierProvider<BacktestRunNotifier, AsyncValue<BacktestResponse?>>(
      (ref) => BacktestRunNotifier(ref),
    );

/// Parameters for Monte Carlo simulation (`POST /strategies/simulate`).
final simulationParamsProvider = StateProvider<SimulationParams>(
  (ref) => const SimulationParams(),
);

/// Executes `POST /strategies/simulate` and tracks idle/loading/error/data states.
class SimulationRunNotifier
    extends StateNotifier<AsyncValue<SimulationResponse?>> {
  final Ref _ref;

  SimulationRunNotifier(this._ref) : super(const AsyncData(null));

  Future<void> run({
    required String symbol,
    required StrategyPeriod period,
    required SimulationParams params,
  }) async {
    state = const AsyncLoading();
    try {
      final payload = params.toRequestJson(symbol: symbol, period: period);
      final result = await _ref
          .read(strategyLabDataSourceProvider)
          .runSimulation(payload);
      state = AsyncData(result);
      _ref.invalidate(strategyHistoryProvider);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  void reset() {
    state = const AsyncData(null);
  }
}

final simulationRunProvider = StateNotifierProvider<
  SimulationRunNotifier,
  AsyncValue<SimulationResponse?>
>((ref) => SimulationRunNotifier(ref));

/// Experiment history from `GET /strategies/history` (Bearer auth required).
final strategyHistoryProvider = FutureProvider<List<HistoryItem>>((ref) {
  return ref.watch(strategyLabDataSourceProvider).getHistory();
});

/// Stored experiment detail from `GET /strategies/history/{id}`.
final historyDetailProvider =
    FutureProvider.family<HistoryDetailResponse, String>((ref, id) {
      return ref.watch(strategyLabDataSourceProvider).getHistoryDetail(id);
    });

/// Strategy templates from `GET /strategies/templates`.
final strategyTemplatesProvider = FutureProvider<List<StrategyTemplateItem>>((
  ref,
) {
  return ref.watch(strategyLabDataSourceProvider).getTemplates();
});

/// Category filter on Template tab (`null` = Semua).
final selectedTemplateCategoryProvider = StateProvider<String?>((ref) => null);
