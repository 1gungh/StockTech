import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../market/presentation/providers/market_providers.dart';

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

final stockHistoryPeriodProvider =
    StateProvider.family<String, String>((ref, symbol) => '3mo');

final stockHistoryProvider =
    FutureProvider.family<Map<String, dynamic>, ({String symbol, String period})>(
      (ref, request) async {
        final response = await ref
            .watch(marketDioProvider)
            .get<Map<String, dynamic>>(
              '/stocks/${Uri.encodeComponent(request.symbol)}/history',
              queryParameters: {'period': request.period, 'interval': '1d'},
            );
        final data = response.data;
        if (data == null) {
          throw const FormatException('Data historis saham tidak tersedia.');
        }
        return data;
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
