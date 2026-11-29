import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/stock_model.dart';

abstract interface class StockRemoteDataSource {
  Future<List<StockModel>> getInstruments();
  Future<List<StockModel>> searchStocks(String query);
}

class StockRemoteDataSourceImpl implements StockRemoteDataSource {
  final Dio dio;

  const StockRemoteDataSourceImpl({required this.dio});

  @override
  Future<List<StockModel>> getInstruments() async {
    final response = await dio.get('/market/instruments');

    return _extractInstruments(response.data);
  }

  @override
  Future<List<StockModel>> searchStocks(String query) async {
    final response = await dio.get(
      '/stocks/search',
      queryParameters: {'q': query},
    );
    return _extractInstruments(response.data);
  }

  List<StockModel> _extractInstruments(dynamic response) {
    dynamic payload = response;

    if (payload is String) {
      try {
        payload = jsonDecode(payload);
      } on FormatException {
        throw const FormatException('Market API returned invalid JSON.');
      }
    }

    if (payload is Map) {
      if (payload['is_success'] == false) {
        throw FormatException(
          payload['message']?.toString() ??
              'Market API request was unsuccessful.',
        );
      }

      payload =
          payload['data'] ??
          payload['results'] ??
          payload['items'] ??
          payload['instruments'];
    }

    if (payload is Map) {
      if (payload['is_success'] == false) {
        throw FormatException(
          payload['message']?.toString() ?? 'Market data retrieval failed.',
        );
      }

      payload =
          payload['data'] ??
          payload['items'] ??
          payload['instruments'] ??
          payload['results'];
    }

    if (payload is! List) {
      throw const FormatException(
        'Invalid market instruments response. '
        'Expected a list of stock instruments.',
      );
    }

    return payload
        .map((item) {
          if (item is! Map) {
            throw const FormatException('Invalid stock instrument item.');
          }

          return StockModel.fromJson(Map<String, dynamic>.from(item));
        })
        .toList(growable: false);
  }
}
