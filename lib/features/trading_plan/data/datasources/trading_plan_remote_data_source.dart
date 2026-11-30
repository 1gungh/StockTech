import 'package:dio/dio.dart';

import '../models/trading_plan_model.dart';

class TradingPlanRemoteDataSource {
  final Dio dio;

  const TradingPlanRemoteDataSource({required this.dio});

  Future<TradingPlanModel> fetchTradingPlan({
    required String symbol,
    required String horizon,
    bool explain = true,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      '/stocks/${Uri.encodeComponent(symbol)}/trading-plan',
      queryParameters: {
        'horizon': horizon,
        'explain': explain,
      },
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Rencana trading tidak tersedia.');
    }
    return TradingPlanModel.fromJson(data);
  }
}
