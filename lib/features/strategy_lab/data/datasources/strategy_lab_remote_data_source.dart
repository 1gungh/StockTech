import 'package:dio/dio.dart';

import '../../domain/models/strategy_models.dart';

class StrategyLabApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isUnauthorized;

  const StrategyLabApiException(
    this.message, {
    this.statusCode,
    this.isUnauthorized = false,
  });

  @override
  String toString() => message;
}

class StrategyLabRemoteDataSource {
  final Dio dio;
  final Future<String?> Function() getAccessToken;

  const StrategyLabRemoteDataSource({
    required this.dio,
    required this.getAccessToken,
  });

  Future<List<StockSearchResult>> searchStocks(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    try {
      final response = await dio.get<dynamic>(
        '/stocks/search',
        queryParameters: {'q': trimmed},
      );
      final raw = response.data;
      dynamic items;
      if (raw is Map) {
        items = raw['items'] ?? raw['data'] ?? raw['results'];
        if (items is Map) {
          items = items['items'] ?? items['results'] ?? items['data'];
        }
      } else if (raw is List) {
        items = raw;
      }

      if (items is! List) {
        return const [];
      }

      return items
          .whereType<Map>()
          .map(
            (item) => StockSearchResult.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal mencari saham.');
    }
  }

  Future<BacktestResponse> runBacktest(Map<String, dynamic> body) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/strategies/backtest',
        data: body,
        options: await _optionalAuthOptions(),
      );
      final data = response.data;
      if (data == null) {
        throw const StrategyLabApiException(
          'Respons backtest kosong dari server.',
        );
      }
      return BacktestResponse.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal menjalankan backtest.');
    }
  }

  Future<SimulationResponse> runSimulation(Map<String, dynamic> body) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/strategies/simulate',
        data: body,
        options: await _optionalAuthOptions(),
      );
      final data = response.data;
      if (data == null) {
        throw const StrategyLabApiException(
          'Respons simulasi kosong dari server.',
        );
      }
      return SimulationResponse.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal menjalankan simulasi.');
    }
  }

  Future<List<HistoryItem>> getHistory() async {
    final options = await _requiredAuthOptions();
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/strategies/history',
        options: options,
      );
      final items = response.data?['items'];
      if (items is! List) {
        return const [];
      }
      return items
          .whereType<Map>()
          .map((item) => HistoryItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal memuat riwayat eksperimen.');
    }
  }

  Future<HistoryDetailResponse> getHistoryDetail(String id) async {
    final options = await _requiredAuthOptions();
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/strategies/history/${Uri.encodeComponent(id)}',
        options: options,
      );
      final data = response.data;
      if (data == null) {
        throw const StrategyLabApiException(
          'Detail riwayat tidak tersedia.',
        );
      }
      return HistoryDetailResponse.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal memuat detail riwayat.');
    }
  }

  Future<List<StrategyTemplateItem>> getTemplates() async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/strategies/templates',
      );
      final templates = response.data?['templates'];
      if (templates is! List) {
        return const [];
      }
      return templates
          .whereType<Map>()
          .map(
            (item) => StrategyTemplateItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Gagal memuat daftar template.');
    }
  }

  Future<Options?> _optionalAuthOptions() async {
    try {
      final token = await getAccessToken();
      if (token != null && token.isNotEmpty) {
        return Options(headers: {'Authorization': 'Bearer $token'});
      }
    } catch (_) {
      // Proceed without auth header if local token read fails.
    }
    return null;
  }

  Future<Options> _requiredAuthOptions() async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) {
      throw const StrategyLabApiException(
        'Masuk untuk melihat riwayat eksperimen.',
        statusCode: 401,
        isUnauthorized: true,
      );
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  StrategyLabApiException _mapDioError(
    DioException e, {
    required String fallback,
  }) {
    final statusCode = e.response?.statusCode;
    if (statusCode == 401) {
      return const StrategyLabApiException(
        'Masuk untuk melihat riwayat eksperimen.',
        statusCode: 401,
        isUnauthorized: true,
      );
    }

    final detail = _extractDetail(e.response?.data);
    if (detail != null && detail.isNotEmpty) {
      return StrategyLabApiException(detail, statusCode: statusCode);
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return StrategyLabApiException(
        'Koneksi ke server melebihi batas waktu. Coba lagi.',
        statusCode: statusCode,
      );
    }
    if (e.type == DioExceptionType.connectionError) {
      return StrategyLabApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        statusCode: statusCode,
      );
    }

    return StrategyLabApiException(fallback, statusCode: statusCode);
  }

  String? _extractDetail(dynamic data) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) {
          return (first['msg'] as String).trim();
        }
        return first.toString();
      }
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    } else if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }
    return null;
  }
}
