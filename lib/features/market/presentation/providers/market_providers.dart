import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

import '../../data/datasources/stock_remote_data_source.dart';
import '../../data/repositories/stock_repository_impl.dart';

import '../../domain/entities/stock.dart';
import '../../domain/repositories/stock_repository.dart';

// HTTP Client

final marketDioProvider = Provider<Dio>((ref) {
  final dio = ApiClient.create();

  ref.onDispose(dio.close);

  return dio;
});

// Remote Data Source

final stockRemoteDataSourceProvider = Provider<StockRemoteDataSource>((ref) {
  return StockRemoteDataSourceImpl(dio: ref.watch(marketDioProvider));
});

// Repository

final stockRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepositoryImpl(
    remoteDataSource: ref.watch(stockRemoteDataSourceProvider),
  );
});

// Stock List

final stocksProvider = FutureProvider<List<Stock>>((ref) {
  return ref.watch(stockRepositoryProvider).getInstruments();
});

final searchedStocksProvider =
    FutureProvider.family<List<Stock>, String>((ref, query) async {
      final models = await ref
          .watch(stockRemoteDataSourceProvider)
          .searchStocks(query);
      return models.map((model) => model.toEntity()).toList(growable: false);
    });

final marketSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final response = await ref
      .watch(marketDioProvider)
      .get<Map<String, dynamic>>('/market/summary');
  final data = response.data;
  if (data == null) {
    throw const FormatException('Ringkasan pasar tidak tersedia.');
  }
  return data;
});

final marketMoversProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, category) async {
      final response = await ref
          .watch(marketDioProvider)
          .get<Map<String, dynamic>>(
            '/market/movers',
            queryParameters: {'category': category, 'limit': 5},
          );
      final data = response.data;
      if (data == null) {
        throw const FormatException('Data pergerakan saham tidak tersedia.');
      }
      return data;
    });

final marketSentimentProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final response = await ref
      .watch(marketDioProvider)
      .get<Map<String, dynamic>>('/ai/sentiment');
  final data = response.data;
  if (data == null) {
    throw const FormatException('Analisis sentimen tidak tersedia.');
  }
  return data;
});

// Search Query

final stockSearchQueryProvider = StateProvider<String>((ref) {
  return '';
});

// Filtered Stock List

final filteredStocksProvider = Provider<AsyncValue<List<Stock>>>((ref) {
  final query = ref.watch(stockSearchQueryProvider).trim().toLowerCase();
  if (query.length >= 2) {
    return ref.watch(searchedStocksProvider(query));
  }

  final stocks = ref.watch(stocksProvider);
  return stocks.whenData((items) {
    if (query.isEmpty) {
      return items;
    }

    return items
        .where((stock) {
          return stock.symbol.toLowerCase().contains(query) ||
              stock.name.toLowerCase().contains(query) ||
              (stock.sector?.toLowerCase().contains(query) ?? false);
        })
        .toList(growable: false);
  });
});
