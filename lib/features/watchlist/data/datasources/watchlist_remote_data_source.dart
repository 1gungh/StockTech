import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class WatchlistStock {
  final String symbol;
  final String name;
  final String? sector;
  final double? last;
  final double? changePct;
  final List<double> sparkline;

  const WatchlistStock({
    required this.symbol,
    required this.name,
    this.sector,
    this.last,
    this.changePct,
    this.sparkline = const [],
  });

  factory WatchlistStock.fromJson(Map<String, dynamic> json) {
    final symbol = json['symbol'];
    if (symbol is! String || symbol.trim().isEmpty) {
      throw const FormatException('Kode saham pada watchlist tidak valid.');
    }

    return WatchlistStock(
      symbol: symbol.toUpperCase(),
      name: json['name'] is String ? json['name'] as String : symbol,
      sector: json['sector'] is String ? json['sector'] as String : null,
      last: _asDouble(json['last']),
      changePct: _asDouble(json['change_pct']),
      sparkline: json['sparkline'] is List
          ? (json['sparkline'] as List)
                .map(_asDouble)
                .whereType<double>()
                .toList(growable: false)
          : const [],
    );
  }

  static double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

final watchlistDataSourceProvider = Provider<WatchlistRemoteDataSource>((ref) {
  final dio = ApiClient.create();
  ref.onDispose(dio.close);
  return WatchlistRemoteDataSource(
    dio: dio,
    getAccessToken: ref.watch(authLocalDataSourceProvider).getAccessToken,
  );
});

final watchlistItemsProvider = FutureProvider<List<WatchlistStock>>((ref) {
  return ref.watch(watchlistDataSourceProvider).getItems();
});

class WatchlistRemoteDataSource {
  final Dio dio;
  final Future<String?> Function() getAccessToken;

  const WatchlistRemoteDataSource({
    required this.dio,
    required this.getAccessToken,
  });

  Future<List<WatchlistStock>> getItems() async {
    final response = await dio.get<Map<String, dynamic>>(
      '/watchlist',
      options: await _authorizedOptions(),
    );
    final items = response.data?['items'];
    if (items is! List) {
      throw const FormatException('Format respons watchlist tidak valid.');
    }

    return items
        .whereType<Map>()
        .map((item) => WatchlistStock.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<void> add(String symbol) async {
    await dio.post<void>(
      '/watchlist',
      data: {'symbol': symbol.trim().toUpperCase()},
      options: await _authorizedOptions(),
    );
  }

  Future<void> remove(String symbol) async {
    await dio.delete<void>(
      '/watchlist/${Uri.encodeComponent(symbol)}',
      options: await _authorizedOptions(),
    );
  }

  Future<Options> _authorizedOptions() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Silakan masuk untuk menggunakan watchlist.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }
}
