import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../market/presentation/providers/market_providers.dart';
import '../../data/datasources/trading_plan_remote_data_source.dart';
import '../../data/models/trading_plan_model.dart';

const List<String> tradingPlanHorizons = ['H1', 'H5', 'H20', 'H60'];

final tradingPlanRemoteDataSourceProvider =
    Provider<TradingPlanRemoteDataSource>((ref) {
      return TradingPlanRemoteDataSource(dio: ref.watch(marketDioProvider));
    });

final tradingPlanHorizonProvider = StateProvider.family<String, String>(
  (ref, symbol) => 'H5',
);

final tradingPlanProvider = FutureProvider.family<
    TradingPlanModel,
    ({String symbol, String horizon})>((ref, request) {
  return ref
      .watch(tradingPlanRemoteDataSourceProvider)
      .fetchTradingPlan(
        symbol: request.symbol,
        horizon: request.horizon,
        explain: true,
      );
});

final tradingPlanOverlayProvider =
    StateProvider.family<TradingPlanOverlayState, String>(
      (ref, symbol) => const TradingPlanOverlayState(),
    );
