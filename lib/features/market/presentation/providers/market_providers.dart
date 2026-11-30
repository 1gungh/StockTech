import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

import '../../data/datasources/stock_remote_data_source.dart';
import '../../data/models/stock_model.dart';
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

// Full Paginated IDX Stock Master (951+ equities)

class StockUniverseState {
  final List<Stock> items;
  final int total;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final String query;
  final String? selectedSector;
  final String? selectedBoard;
  final List<String> sectors;
  final List<String> boards;

  const StockUniverseState({
    this.items = const [],
    this.total = 0,
    this.page = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.query = '',
    this.selectedSector,
    this.selectedBoard,
    this.sectors = const [],
    this.boards = const [],
  });

  StockUniverseState copyWith({
    List<Stock>? items,
    int? total,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool clearError = false,
    String? query,
    String? selectedSector,
    bool clearSector = false,
    String? selectedBoard,
    bool clearBoard = false,
    List<String>? sectors,
    List<String>? boards,
  }) {
    return StockUniverseState(
      items: items ?? this.items,
      total: total ?? this.total,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      query: query ?? this.query,
      selectedSector: clearSector
          ? null
          : (selectedSector ?? this.selectedSector),
      selectedBoard: clearBoard ? null : (selectedBoard ?? this.selectedBoard),
      sectors: sectors ?? this.sectors,
      boards: boards ?? this.boards,
    );
  }
}

class StockUniverseController extends StateNotifier<StockUniverseState> {
  final Dio _dio;
  static const int _pageSize = 30;
  int _requestToken = 0;

  StockUniverseController(this._dio) : super(const StockUniverseState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    final token = ++_requestToken;
    state = state.copyWith(isLoading: true, clearError: true);
    await _fetchPage(page: 1, append: false, token: token);
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final token = _requestToken;
    state = state.copyWith(isLoadingMore: true, clearError: true);
    await _fetchPage(page: state.page + 1, append: true, token: token);
  }

  Future<void> setQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed == state.query) return;
    state = state.copyWith(query: trimmed);
    await loadInitial();
  }

  Future<void> setSector(String? sector) async {
    if (sector == state.selectedSector) return;
    state = state.copyWith(
      selectedSector: sector,
      clearSector: sector == null,
    );
    await loadInitial();
  }

  Future<void> setBoard(String? board) async {
    if (board == state.selectedBoard) return;
    state = state.copyWith(
      selectedBoard: board,
      clearBoard: board == null,
    );
    await loadInitial();
  }

  Future<void> _fetchPage({
    required int page,
    required bool append,
    required int token,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/stocks/universe',
        queryParameters: {
          'page': page,
          'limit': _pageSize,
          if (state.selectedSector != null) 'sector': state.selectedSector,
          if (state.selectedBoard != null) 'board': state.selectedBoard,
          if (state.query.isNotEmpty) 'q': state.query,
          'with_quotes': true,
        },
      );
      if (token != _requestToken) return;

      final payload = response.data ?? const <String, dynamic>{};
      final rawData = payload['data'];
      final fetched = rawData is List
          ? rawData
                .whereType<Map>()
                .map((e) => StockModel.fromJson(Map<String, dynamic>.from(e)).toEntity())
                .toList(growable: false)
          : const <Stock>[];

      final rawSectors = payload['sectors'];
      final sectors = rawSectors is List
          ? rawSectors.whereType<String>().toList(growable: false)
          : state.sectors;
      final rawBoards = payload['boards'];
      final boards = rawBoards is List
          ? rawBoards.whereType<String>().toList(growable: false)
          : state.boards;

      final total = (payload['total'] as num?)?.toInt() ?? fetched.length;
      final hasMore = payload['has_more'] == true;

      state = state.copyWith(
        items: append ? [...state.items, ...fetched] : fetched,
        total: total,
        page: page,
        hasMore: hasMore,
        isLoading: false,
        isLoadingMore: false,
        clearError: true,
        sectors: sectors,
        boards: boards,
      );
    } catch (_) {
      if (token != _requestToken) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: 'Tidak dapat memuat daftar saham BEI. Periksa koneksi server.',
      );
    }
  }
}

final stockUniverseControllerProvider =
    StateNotifierProvider<StockUniverseController, StockUniverseState>((ref) {
      return StockUniverseController(ref.watch(marketDioProvider));
    });
