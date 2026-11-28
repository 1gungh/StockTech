import '../../domain/entities/stock.dart';

class StockModel {
  final String symbol;
  final String name;
  final String? sector;
  final String? subsector;
  final String? board;
  final DateTime? listingDate;
  final int? sharesOutstanding;
  final List<String> indexes;
  final double? last;
  final double? changePct;
  final double? marketCap;

  const StockModel({
    required this.symbol,
    required this.name,
    this.sector,
    this.subsector,
    this.board,
    this.listingDate,
    this.sharesOutstanding,
    this.indexes = const [],
    this.last,
    this.changePct,
    this.marketCap,
  });

  factory StockModel.fromJson(Map<String, dynamic> json) {
    final symbol = json['symbol'];

    if (symbol is! String || symbol.trim().isEmpty) {
      throw const FormatException('Stock symbol is missing or invalid.');
    }

    final name = json['name'];

    return StockModel(
      symbol: symbol.trim().toUpperCase(),
      name: name is String && name.trim().isNotEmpty
          ? name.trim()
          : symbol.trim(),

      sector: _asString(json['sector']),
      subsector: _asString(json['subsector']),
      board: _asString(json['board']),

      listingDate: _asDate(json['listing_date']),

      sharesOutstanding: _asInt(json['shares_outstanding']),

      indexes: _asStringList(json['indexes']),

      last: _asDouble(json['last']),

      changePct: _asDouble(json['change_pct']),

      marketCap: _asDouble(json['market_cap']),
    );
  }

  Stock toEntity() {
    return Stock(
      symbol: symbol,
      name: name,
      sector: sector,
      subsector: subsector,
      board: board,
      listingDate: listingDate,
      sharesOutstanding: sharesOutstanding,
      indexes: List.unmodifiable(indexes),
      last: last,
      changePct: changePct,
      marketCap: marketCap,
    );
  }

  static String? _asString(dynamic value) {
    if (value is! String || value.trim().isEmpty) {
      return null;
    }

    return value.trim();
  }

  static double? _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value);
    }

    return null;
  }

  static int? _asInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }

  static DateTime? _asDate(dynamic value) {
    if (value is! String || value.isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  static List<String> _asStringList(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
