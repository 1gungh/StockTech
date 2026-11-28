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

// Search Query

final stockSearchQueryProvider = StateProvider<String>((ref) {
  return '';
});

// Filtered Stock List

final filteredStocksProvider = Provider<AsyncValue<List<Stock>>>((ref) {
  final stocks = ref.watch(stocksProvider);
  final query = ref.watch(stockSearchQueryProvider).trim().toLowerCase();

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
