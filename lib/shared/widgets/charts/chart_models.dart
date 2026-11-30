import 'package:flutter/material.dart';

/// Supported chart rendering styles.
enum ChartType {
  candlestick('Candle'),
  ohlc('OHLC'),
  line('Garis'),
  area('Area');

  final String label;
  const ChartType(this.label);
}

/// Supported chart time ranges and their derived backend intervals.
enum ChartRange {
  d1('1D', '5m'),
  w1('1W', '30m'),
  m1('1M', '1d'),
  m3('3M', '1d'),
  m6('6M', '1d'),
  y1('1Y', '1d'),
  y3('3Y', '1wk'),
  y5('5Y', '1wk'),
  max('MAX', '1mo');

  final String apiValue;
  final String interval;

  const ChartRange(this.apiValue, this.interval);

  bool get isIntraday => this == ChartRange.d1 || this == ChartRange.w1;
}

/// Single OHLCV bar.
class OhlcvBar {
  final DateTime timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  const OhlcvBar({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  bool get isBullish => close >= open;

  static OhlcvBar? tryFromJson(Map<String, dynamic> json) {
    final tsRaw = json['timestamp']?.toString();
    final ts = tsRaw != null ? DateTime.tryParse(tsRaw) : null;
    final open = _asDouble(json['open']);
    final high = _asDouble(json['high']);
    final low = _asDouble(json['low']);
    final close = _asDouble(json['close']);
    final volume = _asDouble(json['volume']) ?? 0.0;

    if (ts == null ||
        open == null ||
        high == null ||
        low == null ||
        close == null) {
      return null;
    }

    return OhlcvBar(
      timestamp: ts,
      open: open,
      high: high,
      low: low,
      close: close,
      volume: volume,
    );
  }

  static double? _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }
}

/// Parsed response for `GET /charts/{ticker}/ohlcv`.
class OhlcvResponse {
  final String symbol;
  final String range;
  final String interval;
  final String dataStatus;
  final String? source;
  final DateTime? retrievedAt;
  final String? freshness;
  final bool cached;
  final List<OhlcvBar> bars;
  final double? previousClose;
  final double? last;
  final double? change;
  final double? changePct;

  const OhlcvResponse({
    required this.symbol,
    required this.range,
    required this.interval,
    required this.dataStatus,
    this.source,
    this.retrievedAt,
    this.freshness,
    this.cached = false,
    required this.bars,
    this.previousClose,
    this.last,
    this.change,
    this.changePct,
  });

  factory OhlcvResponse.fromJson(Map<String, dynamic> json) {
    final metadata = json['metadata'] is Map
        ? Map<String, dynamic>.from(json['metadata'] as Map)
        : const <String, dynamic>{};

    final rawBars = json['bars'];
    final parsedBars = <OhlcvBar>[];
    if (rawBars is List) {
      for (final item in rawBars) {
        if (item is Map) {
          final bar = OhlcvBar.tryFromJson(Map<String, dynamic>.from(item));
          if (bar != null) parsedBars.add(bar);
        }
      }
    }

    return OhlcvResponse(
      symbol: json['symbol']?.toString() ?? '',
      range: json['range']?.toString() ?? '',
      interval: json['interval']?.toString() ?? '',
      dataStatus: json['data_status']?.toString() ?? 'UNKNOWN',
      source: metadata['source']?.toString(),
      retrievedAt: metadata['retrieved_at'] != null
          ? DateTime.tryParse(metadata['retrieved_at'].toString())
          : null,
      freshness: metadata['freshness']?.toString(),
      cached: metadata['cached'] == true,
      bars: parsedBars,
      previousClose: OhlcvBar._asDouble(json['previous_close']),
      last: OhlcvBar._asDouble(json['last']),
      change: OhlcvBar._asDouble(json['change']),
      changePct: OhlcvBar._asDouble(json['change_pct']),
    );
  }

  /// Human-readable Indonesian badge label for [dataStatus].
  /// Never labels as real-time unless `dataStatus == 'REALTIME'`.
  String get dataStatusLabel {
    switch (dataStatus.toUpperCase()) {
      case 'REALTIME':
        return 'Real-time';
      case 'DELAYED':
        return 'Tertunda';
      case 'END_OF_DAY':
        return 'EOD';
      case 'HISTORICAL':
        return 'Historis';
      case 'CACHED':
        return 'Cache';
      case 'STALE':
        return 'Usang';
      case 'UNAVAILABLE':
        return 'Tidak Tersedia';
      default:
        return 'Data Provider';
    }
  }

  bool get isStale =>
      dataStatus.toUpperCase() == 'STALE' || freshness == 'stale';
}

/// Horizontal price level line overlay (e.g. Stop Loss, TP1..TP3).
class ChartLevel {
  final double price;
  final String label;
  final Color color;
  final bool dashed;

  const ChartLevel({
    required this.price,
    required this.label,
    required this.color,
    this.dashed = false,
  });
}

/// Horizontal shaded price zone overlay (e.g. Entry Zone, Support, Resistance).
class ChartZone {
  final double low;
  final double high;
  final String label;
  final Color color;

  const ChartZone({
    required this.low,
    required this.high,
    required this.label,
    required this.color,
  });
}
