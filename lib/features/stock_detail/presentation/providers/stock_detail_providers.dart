import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/charts/chart_models.dart';
import '../../../market/presentation/providers/market_providers.dart';

class ChartIntervalUnavailableException implements Exception {
  final String message;

  const ChartIntervalUnavailableException([
    this.message = 'Interval tidak tersedia dari penyedia data',
  ]);

  @override
  String toString() => message;
}

final stockInfoProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, symbol) async {
      final response = await ref
          .watch(marketDioProvider)
          .get<Map<String, dynamic>>(
            '/stocks/${Uri.encodeComponent(symbol)}/info',
          );
      final data = response.data;
      if (data == null) {
        throw const FormatException('Informasi saham tidak tersedia.');
      }
      return data;
    });

final stockChartRangeProvider = StateProvider.family<ChartRange, String>(
  (ref, symbol) => ChartRange.m3,
);

final stockOhlcvProvider =
    FutureProvider.family<OhlcvResponse, ({String symbol, ChartRange range})>(
      (ref, request) async {
        try {
          final response = await ref
              .watch(marketDioProvider)
              .get<Map<String, dynamic>>(
                '/charts/${Uri.encodeComponent(request.symbol)}/ohlcv',
                queryParameters: {
                  'range': request.range.apiValue,
                  'interval': request.range.interval,
                },
              );
          final data = response.data;
          if (data == null) {
            throw const FormatException('Data grafik saham tidak tersedia.');
          }
          return OhlcvResponse.fromJson(data);
        } on DioException catch (e) {
          final code = e.response?.statusCode;
          if (code == 400 || code == 422) {
            throw const ChartIntervalUnavailableException();
          }
          rethrow;
        }
      },
    );

final stockAnalysisProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, symbol) async {
      final response = await ref
          .watch(marketDioProvider)
          .get<Map<String, dynamic>>(
            '/stocks/${Uri.encodeComponent(symbol)}/analysis',
          );
      final data = response.data;
      if (data == null) {
        throw const FormatException('Analisis saham tidak tersedia.');
      }
      return data;
    });

final stockNewsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, symbol) async {
      final response = await ref
          .watch(marketDioProvider)
          .get<Map<String, dynamic>>(
            '/news',
            queryParameters: {
              'symbol': symbol.trim().toUpperCase(),
              'limit': 10,
            },
          );
      final data = response.data;
      if (data == null) {
        throw const FormatException('Berita saham tidak tersedia.');
      }
      return data;
    });

final stockDisclosuresProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, symbol) async {
      final response = await ref
          .watch(marketDioProvider)
          .get<Map<String, dynamic>>(
            '/disclosures',
            queryParameters: {
              'symbol': symbol.trim().toUpperCase(),
              'limit': 10,
            },
          );
      final data = response.data;
      if (data == null) {
        throw const FormatException('Keterbukaan informasi tidak tersedia.');
      }
      return data;
    });
