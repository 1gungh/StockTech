import 'dart:math' as math;

double? _asDouble(dynamic value) {
  if (value is num) {
    final d = value.toDouble();
    return d.isFinite ? d : null;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim());
    return (parsed != null && parsed.isFinite) ? parsed : null;
  }
  return null;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool? _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is String) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  if (value is num) return value != 0;
  return null;
}

String? _asString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}

List<String> _asStringList(dynamic value) {
  if (value is! List) return const [];
  return value
      .map((item) => _asString(item))
      .whereType<String>()
      .toList(growable: false);
}

String _formatCompactNumber(num value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toString();
}

/// Stock search result returned by `GET /stocks/search?q=`.
class StockSearchResult {
  final String symbol;
  final String name;
  final String? sector;
  final String? subsector;
  final String? board;
  final String? listingStatus;
  final String? tradingStatus;
  final bool? dataAvailable;

  const StockSearchResult({
    required this.symbol,
    required this.name,
    this.sector,
    this.subsector,
    this.board,
    this.listingStatus,
    this.tradingStatus,
    this.dataAvailable,
  });

  factory StockSearchResult.fromJson(Map<String, dynamic> json) {
    final rawSymbol = _asString(json['symbol']) ?? _asString(json['ticker']);
    if (rawSymbol == null) {
      throw const FormatException('Kode saham tidak ditemukan pada respons.');
    }
    final normalizedSymbol = rawSymbol.toUpperCase();
    return StockSearchResult(
      symbol: normalizedSymbol,
      name: _asString(json['name']) ??
          _asString(json['company_name']) ??
          normalizedSymbol,
      sector: _asString(json['sector']),
      subsector: _asString(json['subsector']),
      board: _asString(json['board']),
      listingStatus: _asString(json['listing_status']),
      tradingStatus: _asString(json['trading_status']),
      dataAvailable: _asBool(json['data_available']),
    );
  }
}

/// Supported technical indicators in Strategy Lab Builder.
enum IndicatorType {
  ema('EMA', 'Exponential Moving Average'),
  sma('SMA', 'Simple Moving Average'),
  rsi('RSI', 'Relative Strength Index'),
  macd('MACD', 'Moving Average Convergence Divergence'),
  bollingerBands('BB', 'Bollinger Bands'),
  atr('ATR', 'Average True Range'),
  adx('ADX', 'Average Directional Index'),
  volume('VOL', 'Volume SMA');

  final String shortName;
  final String fullName;
  const IndicatorType(this.shortName, this.fullName);

  Map<String, num> get defaultParameters {
    switch (this) {
      case IndicatorType.ema:
        return const {'period': 20};
      case IndicatorType.sma:
        return const {'period': 50};
      case IndicatorType.rsi:
        return const {'period': 14};
      case IndicatorType.macd:
        return const {'fast': 12, 'slow': 26, 'signal': 9};
      case IndicatorType.bollingerBands:
        return const {'period': 20, 'std_dev': 2.0};
      case IndicatorType.atr:
        return const {'period': 14};
      case IndicatorType.adx:
        return const {'period': 14};
      case IndicatorType.volume:
        return const {'period': 20};
    }
  }
}

enum LogicOperator {
  and('AND', 'DAN (Semua terpenuhi)'),
  or('OR', 'ATAU (Salah satu terpenuhi)');

  final String apiValue;
  final String label;
  const LogicOperator(this.apiValue, this.label);

  static LogicOperator fromApi(String? value) {
    return value?.toUpperCase() == 'OR' ? LogicOperator.or : LogicOperator.and;
  }
}

enum ConditionOperator {
  crossesAbove('crosses_above', 'Menembus ke atas'),
  crossesBelow('crosses_below', 'Menembus ke bawah'),
  gt('gt', '>'),
  gte('gte', '>='),
  lt('lt', '<'),
  lte('lte', '<=');

  final String apiValue;
  final String display;
  const ConditionOperator(this.apiValue, this.display);

  static ConditionOperator fromApi(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final op in ConditionOperator.values) {
      if (op.apiValue == normalized) return op;
    }
    return ConditionOperator.gt;
  }
}

enum StrategyTimeframe {
  d1('1d', 'Harian (1D)', true),
  h4('4h', '4 Jam (4H)', false),
  h1('1h', '1 Jam (1H)', false),
  w1('1wk', 'Mingguan (1W)', false);

  final String apiValue;
  final String label;
  final bool enabled;
  const StrategyTimeframe(this.apiValue, this.label, this.enabled);
}

enum StrategyPeriod {
  y1('1y', '1 Tahun'),
  y2('2y', '2 Tahun'),
  y3('3y', '3 Tahun'),
  y5('5y', '5 Tahun'),
  y10('10y', '10 Tahun');

  final String apiValue;
  final String label;
  const StrategyPeriod(this.apiValue, this.label);

  static StrategyPeriod fromApi(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final period in StrategyPeriod.values) {
      if (period.apiValue == normalized) return period;
    }
    return StrategyPeriod.y3;
  }
}

class IndicatorConfig {
  final String id;
  final IndicatorType type;
  final Map<String, num> parameters;

  const IndicatorConfig({
    required this.id,
    required this.type,
    required this.parameters,
  });

  IndicatorConfig copyWith({
    String? id,
    IndicatorType? type,
    Map<String, num>? parameters,
  }) {
    return IndicatorConfig(
      id: id ?? this.id,
      type: type ?? this.type,
      parameters: parameters ?? Map<String, num>.from(this.parameters),
    );
  }

  /// Generates contract-compliant operand strings from this indicator's parameters.
  List<String> get operands {
    switch (type) {
      case IndicatorType.ema:
        final n = (parameters['period'] ?? 20).toInt();
        return ['EMA($n)'];
      case IndicatorType.sma:
        final n = (parameters['period'] ?? 50).toInt();
        return ['SMA($n)'];
      case IndicatorType.rsi:
        final n = (parameters['period'] ?? 14).toInt();
        return ['RSI($n)'];
      case IndicatorType.macd:
        final f = (parameters['fast'] ?? 12).toInt();
        final s = (parameters['slow'] ?? 26).toInt();
        final sig = (parameters['signal'] ?? 9).toInt();
        return [
          'MACD($f,$s,$sig)',
          'MACD_SIGNAL($f,$s,$sig)',
          'MACD_HIST($f,$s,$sig)',
        ];
      case IndicatorType.bollingerBands:
        final n = (parameters['period'] ?? 20).toInt();
        final k = _formatCompactNumber(parameters['std_dev'] ?? 2.0);
        return [
          'BB_UPPER($n,$k)',
          'BB_MID($n,$k)',
          'BB_LOWER($n,$k)',
        ];
      case IndicatorType.atr:
        final n = (parameters['period'] ?? 14).toInt();
        return ['ATR($n)'];
      case IndicatorType.adx:
        final n = (parameters['period'] ?? 14).toInt();
        return ['ADX($n)'];
      case IndicatorType.volume:
        final n = (parameters['period'] ?? 20).toInt();
        return ['VOLUME_SMA($n)'];
    }
  }

  String get summaryLabel {
    switch (type) {
      case IndicatorType.ema:
        return 'EMA(${(parameters['period'] ?? 20).toInt()})';
      case IndicatorType.sma:
        return 'SMA(${(parameters['period'] ?? 50).toInt()})';
      case IndicatorType.rsi:
        return 'RSI(${(parameters['period'] ?? 14).toInt()})';
      case IndicatorType.macd:
        final f = (parameters['fast'] ?? 12).toInt();
        final s = (parameters['slow'] ?? 26).toInt();
        final sig = (parameters['signal'] ?? 9).toInt();
        return 'MACD($f, $s, $sig)';
      case IndicatorType.bollingerBands:
        final n = (parameters['period'] ?? 20).toInt();
        final k = _formatCompactNumber(parameters['std_dev'] ?? 2.0);
        return 'Bollinger($n, $k)';
      case IndicatorType.atr:
        return 'ATR(${(parameters['period'] ?? 14).toInt()})';
      case IndicatorType.adx:
        return 'ADX(${(parameters['period'] ?? 14).toInt()})';
      case IndicatorType.volume:
        return 'VOLUME_SMA(${(parameters['period'] ?? 20).toInt()})';
    }
  }
}

class StrategyCondition {
  final String id;
  final String left;
  final ConditionOperator op;
  final String right;

  const StrategyCondition({
    required this.id,
    required this.left,
    required this.op,
    required this.right,
  });

  StrategyCondition copyWith({
    String? id,
    String? left,
    ConditionOperator? op,
    String? right,
  }) {
    return StrategyCondition(
      id: id ?? this.id,
      left: left ?? this.left,
      op: op ?? this.op,
      right: right ?? this.right,
    );
  }

  Map<String, dynamic> toJson() => {
        'left': left.trim(),
        'op': op.apiValue,
        'right': right.trim(),
      };

  factory StrategyCondition.fromJson(
    Map<String, dynamic> json, {
    required String id,
  }) {
    return StrategyCondition(
      id: id,
      left: _asString(json['left']) ?? 'CLOSE',
      op: ConditionOperator.fromApi(_asString(json['op'])),
      right: _asString(json['right']) ?? '0',
    );
  }

  String get readableSummary => '$left ${op.display} $right';
}

class ConditionGroup {
  final LogicOperator logic;
  final List<StrategyCondition> conditions;

  const ConditionGroup({
    required this.logic,
    required this.conditions,
  });

  ConditionGroup copyWith({
    LogicOperator? logic,
    List<StrategyCondition>? conditions,
  }) {
    return ConditionGroup(
      logic: logic ?? this.logic,
      conditions: conditions ?? this.conditions,
    );
  }

  Map<String, dynamic> toJson() => {
        'logic': logic.apiValue,
        'conditions': conditions.map((c) => c.toJson()).toList(growable: false),
      };

  factory ConditionGroup.fromJson(
    Map<String, dynamic>? json, {
    required String idPrefix,
    LogicOperator fallbackLogic = LogicOperator.and,
  }) {
    if (json == null) {
      return ConditionGroup(logic: fallbackLogic, conditions: const []);
    }
    final rawConditions = json['conditions'];
    final parsed = <StrategyCondition>[];
    if (rawConditions is List) {
      for (var i = 0; i < rawConditions.length; i++) {
        final item = rawConditions[i];
        if (item is Map) {
          parsed.add(
            StrategyCondition.fromJson(
              Map<String, dynamic>.from(item),
              id: '$idPrefix-$i',
            ),
          );
        }
      }
    }
    return ConditionGroup(
      logic: LogicOperator.fromApi(_asString(json['logic'])),
      conditions: parsed,
    );
  }
}

const Object _sentinel = Object();

/// Immutable Builder configuration that serializes directly to `POST /strategies/backtest`.
class StrategyBuilderConfig {
  final String strategyName;
  final StrategyTimeframe timeframe;
  final StrategyPeriod period;
  final List<IndicatorConfig> indicators;
  final ConditionGroup entry;
  final ConditionGroup exit;
  final bool stopLossEnabled;
  final double? stopLossPct;
  final bool takeProfitEnabled;
  final double? takeProfitPct;
  final double positionSizePct;
  final double initialCapital;
  final double buyFeePct;
  final double sellFeePct;
  final double slippagePct;
  final int walkForwardFolds;

  const StrategyBuilderConfig({
    required this.strategyName,
    required this.timeframe,
    required this.period,
    required this.indicators,
    required this.entry,
    required this.exit,
    required this.stopLossEnabled,
    required this.stopLossPct,
    required this.takeProfitEnabled,
    required this.takeProfitPct,
    required this.positionSizePct,
    required this.initialCapital,
    required this.buyFeePct,
    required this.sellFeePct,
    required this.slippagePct,
    required this.walkForwardFolds,
  });

  factory StrategyBuilderConfig.initial() {
    return const StrategyBuilderConfig(
      strategyName: 'EMA 20/50 + RSI',
      timeframe: StrategyTimeframe.d1,
      period: StrategyPeriod.y3,
      indicators: [
        IndicatorConfig(
          id: 'ind-ema-20',
          type: IndicatorType.ema,
          parameters: {'period': 20},
        ),
        IndicatorConfig(
          id: 'ind-ema-50',
          type: IndicatorType.ema,
          parameters: {'period': 50},
        ),
        IndicatorConfig(
          id: 'ind-rsi-14',
          type: IndicatorType.rsi,
          parameters: {'period': 14},
        ),
      ],
      entry: ConditionGroup(
        logic: LogicOperator.and,
        conditions: [
          StrategyCondition(
            id: 'entry-1',
            left: 'EMA(20)',
            op: ConditionOperator.crossesAbove,
            right: 'EMA(50)',
          ),
          StrategyCondition(
            id: 'entry-2',
            left: 'RSI(14)',
            op: ConditionOperator.lt,
            right: '70',
          ),
        ],
      ),
      exit: ConditionGroup(
        logic: LogicOperator.or,
        conditions: [
          StrategyCondition(
            id: 'exit-1',
            left: 'EMA(20)',
            op: ConditionOperator.crossesBelow,
            right: 'EMA(50)',
          ),
          StrategyCondition(
            id: 'exit-2',
            left: 'RSI(14)',
            op: ConditionOperator.gt,
            right: '75',
          ),
        ],
      ),
      stopLossEnabled: true,
      stopLossPct: 5.0,
      takeProfitEnabled: true,
      takeProfitPct: 10.0,
      positionSizePct: 100.0,
      initialCapital: 100000000,
      buyFeePct: 0.15,
      sellFeePct: 0.25,
      slippagePct: 0.10,
      walkForwardFolds: 5,
    );
  }

  StrategyBuilderConfig copyWith({
    String? strategyName,
    StrategyTimeframe? timeframe,
    StrategyPeriod? period,
    List<IndicatorConfig>? indicators,
    ConditionGroup? entry,
    ConditionGroup? exit,
    bool? stopLossEnabled,
    Object? stopLossPct = _sentinel,
    bool? takeProfitEnabled,
    Object? takeProfitPct = _sentinel,
    double? positionSizePct,
    double? initialCapital,
    double? buyFeePct,
    double? sellFeePct,
    double? slippagePct,
    int? walkForwardFolds,
  }) {
    return StrategyBuilderConfig(
      strategyName: strategyName ?? this.strategyName,
      timeframe: timeframe ?? this.timeframe,
      period: period ?? this.period,
      indicators: indicators ?? this.indicators,
      entry: entry ?? this.entry,
      exit: exit ?? this.exit,
      stopLossEnabled: stopLossEnabled ?? this.stopLossEnabled,
      stopLossPct: identical(stopLossPct, _sentinel)
          ? this.stopLossPct
          : stopLossPct as double?,
      takeProfitEnabled: takeProfitEnabled ?? this.takeProfitEnabled,
      takeProfitPct: identical(takeProfitPct, _sentinel)
          ? this.takeProfitPct
          : takeProfitPct as double?,
      positionSizePct: positionSizePct ?? this.positionSizePct,
      initialCapital: initialCapital ?? this.initialCapital,
      buyFeePct: buyFeePct ?? this.buyFeePct,
      sellFeePct: sellFeePct ?? this.sellFeePct,
      slippagePct: slippagePct ?? this.slippagePct,
      walkForwardFolds: walkForwardFolds ?? this.walkForwardFolds,
    );
  }

  /// All available operands from price/volume primitives + configured indicators.
  List<String> get availableOperands {
    final result = <String>['CLOSE', 'OPEN', 'HIGH', 'LOW', 'VOLUME'];
    final seen = result.toSet();
    for (final indicator in indicators) {
      for (final operand in indicator.operands) {
        if (seen.add(operand)) {
          result.add(operand);
        }
      }
    }
    return result;
  }

  /// Validates the builder configuration before executing a backtest.
  /// Returns an Indonesian error message if invalid, or `null` if valid.
  String? validate() {
    if (strategyName.trim().isEmpty) {
      return 'Nama strategi wajib diisi.';
    }
    if (entry.conditions.isEmpty) {
      return 'Minimal 1 kondisi entry harus ditambahkan.';
    }
    if (exit.conditions.isEmpty) {
      return 'Minimal 1 kondisi exit harus ditambahkan.';
    }
    for (final condition in [...entry.conditions, ...exit.conditions]) {
      if (condition.left.trim().isEmpty || condition.right.trim().isEmpty) {
        return 'Semua operand kondisi entry/exit harus diisi.';
      }
    }
    if (stopLossEnabled) {
      final sl = stopLossPct;
      if (sl == null || sl <= 0 || sl > 99) {
        return 'Stop loss harus berada antara 0,1% dan 99%.';
      }
    }
    if (takeProfitEnabled) {
      final tp = takeProfitPct;
      if (tp == null || tp <= 0 || tp > 1000) {
        return 'Take profit harus berada antara 0,1% dan 1000%.';
      }
    }
    if (positionSizePct <= 0 || positionSizePct > 100) {
      return 'Ukuran posisi harus berada antara 1% dan 100%.';
    }
    if (initialCapital <= 0) {
      return 'Modal awal harus lebih besar dari 0.';
    }
    if (buyFeePct < 0 || buyFeePct > 10) {
      return 'Biaya beli harus antara 0% dan 10%.';
    }
    if (sellFeePct < 0 || sellFeePct > 10) {
      return 'Biaya jual harus antara 0% dan 10%.';
    }
    if (slippagePct < 0 || slippagePct > 10) {
      return 'Slippage harus antara 0% dan 10%.';
    }
    if (walkForwardFolds < 2 || walkForwardFolds > 20) {
      return 'Walk-forward folds harus antara 2 dan 20.';
    }
    return null;
  }

  /// Builds the exact `POST /strategies/backtest` request payload per API contract.
  Map<String, dynamic> toBacktestJson(String symbol) {
    return {
      'symbol': symbol.trim().toUpperCase(),
      'period': period.apiValue,
      'strategy_name': strategyName.trim(),
      'entry': entry.toJson(),
      'exit': exit.toJson(),
      'stop_loss_pct': stopLossEnabled ? stopLossPct : null,
      'take_profit_pct': takeProfitEnabled ? takeProfitPct : null,
      'position_size_pct': positionSizePct,
      'initial_capital': initialCapital.round(),
      'buy_fee_pct': buyFeePct,
      'sell_fee_pct': sellFeePct,
      'slippage_pct': slippagePct,
      'walk_forward_folds': walkForwardFolds,
    };
  }

  /// Creates a [StrategyBuilderConfig] from a backend template `config` object.
  factory StrategyBuilderConfig.fromTemplateConfig(
    Map<String, dynamic> config, {
    String? fallbackName,
  }) {
    final entry = ConditionGroup.fromJson(
      config['entry'] is Map
          ? Map<String, dynamic>.from(config['entry'] as Map)
          : null,
      idPrefix: 'tpl-entry',
      fallbackLogic: LogicOperator.and,
    );
    final exit = ConditionGroup.fromJson(
      config['exit'] is Map
          ? Map<String, dynamic>.from(config['exit'] as Map)
          : null,
      idPrefix: 'tpl-exit',
      fallbackLogic: LogicOperator.or,
    );

    final inferredIndicators = _inferIndicatorsFromConditions([
      ...entry.conditions,
      ...exit.conditions,
    ]);

    final sl = _asDouble(config['stop_loss_pct']);
    final tp = _asDouble(config['take_profit_pct']);

    return StrategyBuilderConfig(
      strategyName:
          _asString(config['strategy_name']) ?? fallbackName ?? 'Strategi Baru',
      timeframe: StrategyTimeframe.d1,
      period: StrategyPeriod.fromApi(_asString(config['period'])),
      indicators: inferredIndicators,
      entry: entry,
      exit: exit,
      stopLossEnabled: sl != null,
      stopLossPct: sl ?? 5.0,
      takeProfitEnabled: tp != null,
      takeProfitPct: tp ?? 10.0,
      positionSizePct: _asDouble(config['position_size_pct']) ?? 100.0,
      initialCapital: _asDouble(config['initial_capital']) ?? 100000000,
      buyFeePct: _asDouble(config['buy_fee_pct']) ?? 0.15,
      sellFeePct: _asDouble(config['sell_fee_pct']) ?? 0.25,
      slippagePct: _asDouble(config['slippage_pct']) ?? 0.10,
      walkForwardFolds: (_asInt(config['walk_forward_folds']) ?? 5).clamp(2, 20),
    );
  }

  static List<IndicatorConfig> _inferIndicatorsFromConditions(
    List<StrategyCondition> conditions,
  ) {
    final indicators = <IndicatorConfig>[];
    final seenKeys = <String>{};

    void parseOperand(String operand) {
      final trimmed = operand.trim().toUpperCase();
      final match = RegExp(r'^([A-Z_]+)\(([^)]+)\)$').firstMatch(trimmed);
      if (match == null) return;
      final fn = match.group(1)!;
      final rawArgs = match
          .group(2)!
          .split(',')
          .map((e) => double.tryParse(e.trim()))
          .whereType<double>()
          .toList();
      if (rawArgs.isEmpty) return;

      IndicatorConfig? candidate;
      String dedupKey = '';
      switch (fn) {
        case 'EMA':
          final n = rawArgs[0].toInt();
          dedupKey = 'EMA:$n';
          candidate = IndicatorConfig(
            id: 'ind-ema-$n',
            type: IndicatorType.ema,
            parameters: {'period': n},
          );
          break;
        case 'SMA':
          final n = rawArgs[0].toInt();
          dedupKey = 'SMA:$n';
          candidate = IndicatorConfig(
            id: 'ind-sma-$n',
            type: IndicatorType.sma,
            parameters: {'period': n},
          );
          break;
        case 'RSI':
          final n = rawArgs[0].toInt();
          dedupKey = 'RSI:$n';
          candidate = IndicatorConfig(
            id: 'ind-rsi-$n',
            type: IndicatorType.rsi,
            parameters: {'period': n},
          );
          break;
        case 'MACD':
        case 'MACD_SIGNAL':
        case 'MACD_HIST':
          if (rawArgs.length >= 3) {
            final f = rawArgs[0].toInt();
            final s = rawArgs[1].toInt();
            final sig = rawArgs[2].toInt();
            dedupKey = 'MACD:$f,$s,$sig';
            candidate = IndicatorConfig(
              id: 'ind-macd-$f-$s-$sig',
              type: IndicatorType.macd,
              parameters: {'fast': f, 'slow': s, 'signal': sig},
            );
          }
          break;
        case 'BB_UPPER':
        case 'BB_MID':
        case 'BB_LOWER':
          if (rawArgs.length >= 2) {
            final n = rawArgs[0].toInt();
            final k = rawArgs[1];
            dedupKey = 'BB:$n,${_formatCompactNumber(k)}';
            candidate = IndicatorConfig(
              id: 'ind-bb-$n-${_formatCompactNumber(k)}',
              type: IndicatorType.bollingerBands,
              parameters: {'period': n, 'std_dev': k},
            );
          }
          break;
        case 'ATR':
          final n = rawArgs[0].toInt();
          dedupKey = 'ATR:$n';
          candidate = IndicatorConfig(
            id: 'ind-atr-$n',
            type: IndicatorType.atr,
            parameters: {'period': n},
          );
          break;
        case 'ADX':
          final n = rawArgs[0].toInt();
          dedupKey = 'ADX:$n';
          candidate = IndicatorConfig(
            id: 'ind-adx-$n',
            type: IndicatorType.adx,
            parameters: {'period': n},
          );
          break;
        case 'VOLUME_SMA':
          final n = rawArgs[0].toInt();
          dedupKey = 'VOL:$n';
          candidate = IndicatorConfig(
            id: 'ind-vol-$n',
            type: IndicatorType.volume,
            parameters: {'period': n},
          );
          break;
      }

      if (candidate != null && seenKeys.add(dedupKey)) {
        indicators.add(candidate);
      }
    }

    for (final c in conditions) {
      parseOperand(c.left);
      parseOperand(c.right);
    }
    return indicators;
  }
}

class DataMetadata {
  final String? source;
  final String? retrievedAt;
  final String? freshness;
  final bool? cached;

  const DataMetadata({
    this.source,
    this.retrievedAt,
    this.freshness,
    this.cached,
  });

  factory DataMetadata.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DataMetadata();
    return DataMetadata(
      source: _asString(json['source']),
      retrievedAt: _asString(json['retrieved_at']),
      freshness: _asString(json['freshness']),
      cached: _asBool(json['cached']),
    );
  }
}

class DataRange {
  final String? start;
  final String? end;
  final int? bars;

  const DataRange({this.start, this.end, this.bars});

  factory DataRange.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DataRange();
    return DataRange(
      start: _asString(json['start']),
      end: _asString(json['end']),
      bars: _asInt(json['bars']),
    );
  }
}

class BacktestMetrics {
  final double? netReturnPct;
  final double? cagrPct;
  final double? winRatePct;
  final double? profitFactor;
  final double? maxDrawdownPct;
  final double? sharpeRatio;
  final int? totalTrades;
  final double? avgTradeReturnPct;
  final double? bestTradePct;
  final double? worstTradePct;
  final double? avgHoldingBars;
  final double? exposurePct;
  final double? buyAndHoldReturnPct;
  final double? finalEquity;

  const BacktestMetrics({
    this.netReturnPct,
    this.cagrPct,
    this.winRatePct,
    this.profitFactor,
    this.maxDrawdownPct,
    this.sharpeRatio,
    this.totalTrades,
    this.avgTradeReturnPct,
    this.bestTradePct,
    this.worstTradePct,
    this.avgHoldingBars,
    this.exposurePct,
    this.buyAndHoldReturnPct,
    this.finalEquity,
  });

  factory BacktestMetrics.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BacktestMetrics();
    return BacktestMetrics(
      netReturnPct: _asDouble(json['net_return_pct']),
      cagrPct: _asDouble(json['cagr_pct']),
      winRatePct: _asDouble(json['win_rate_pct']),
      profitFactor: _asDouble(json['profit_factor']),
      maxDrawdownPct: _asDouble(json['max_drawdown_pct']),
      sharpeRatio: _asDouble(json['sharpe_ratio']),
      totalTrades: _asInt(json['total_trades']),
      avgTradeReturnPct: _asDouble(json['avg_trade_return_pct']),
      bestTradePct: _asDouble(json['best_trade_pct']),
      worstTradePct: _asDouble(json['worst_trade_pct']),
      avgHoldingBars: _asDouble(json['avg_holding_bars']),
      exposurePct: _asDouble(json['exposure_pct']),
      buyAndHoldReturnPct: _asDouble(json['buy_and_hold_return_pct']),
      finalEquity: _asDouble(json['final_equity']),
    );
  }
}

class WalkForwardFold {
  final int fold;
  final String? start;
  final String? end;
  final double strategyReturnPct;
  final double? buyHoldReturnPct;
  final int trades;

  const WalkForwardFold({
    required this.fold,
    this.start,
    this.end,
    required this.strategyReturnPct,
    this.buyHoldReturnPct,
    required this.trades,
  });

  factory WalkForwardFold.fromJson(Map<String, dynamic> json) {
    return WalkForwardFold(
      fold: _asInt(json['fold']) ?? 0,
      start: _asString(json['start']),
      end: _asString(json['end']),
      strategyReturnPct: _asDouble(json['strategy_return_pct']) ?? 0.0,
      buyHoldReturnPct: _asDouble(json['buy_hold_return_pct']),
      trades: _asInt(json['trades']) ?? 0,
    );
  }
}

class EquityCurvePoint {
  final String timestamp;
  final double equity;
  final double? buyHold;

  const EquityCurvePoint({
    required this.timestamp,
    required this.equity,
    this.buyHold,
  });

  factory EquityCurvePoint.fromJson(Map<String, dynamic> json) {
    return EquityCurvePoint(
      timestamp: _asString(json['timestamp']) ?? '',
      equity: _asDouble(json['equity']) ?? 0.0,
      buyHold: _asDouble(json['buy_hold']),
    );
  }
}

class TradeRecord {
  final String entryTime;
  final String exitTime;
  final double entryPrice;
  final double exitPrice;
  final double returnPct;
  final double? pnl;
  final int? barsHeld;
  final String exitReason;

  const TradeRecord({
    required this.entryTime,
    required this.exitTime,
    required this.entryPrice,
    required this.exitPrice,
    required this.returnPct,
    this.pnl,
    this.barsHeld,
    required this.exitReason,
  });

  factory TradeRecord.fromJson(Map<String, dynamic> json) {
    return TradeRecord(
      entryTime: _asString(json['entry_time']) ?? '',
      exitTime: _asString(json['exit_time']) ?? '',
      entryPrice: _asDouble(json['entry_price']) ?? 0.0,
      exitPrice: _asDouble(json['exit_price']) ?? 0.0,
      returnPct: _asDouble(json['return_pct']) ?? 0.0,
      pnl: _asDouble(json['pnl']),
      barsHeld: _asInt(json['bars_held']),
      exitReason: _asString(json['exit_reason']) ?? 'SIGNAL',
    );
  }

  String get exitReasonIndonesian {
    switch (exitReason.toUpperCase()) {
      case 'STOP_LOSS':
        return 'Stop Loss';
      case 'TAKE_PROFIT':
        return 'Take Profit';
      case 'END_OF_DATA':
        return 'Akhir Data';
      case 'SIGNAL':
      default:
        return 'Sinyal Exit';
    }
  }
}

class BacktestResponse {
  final String? runId;
  final String symbol;
  final String period;
  final String? strategyName;
  final String? engineVersion;
  final String? dataStatus;
  final DataMetadata metadata;
  final DataRange dataRange;
  final BacktestMetrics metrics;
  final BacktestMetrics? inSample;
  final BacktestMetrics? outOfSample;
  final List<WalkForwardFold> walkForward;
  final int? walkForwardPositiveFolds;
  final List<EquityCurvePoint> equityCurve;
  final List<TradeRecord> trades;
  final List<String> assumptions;
  final List<String> warnings;

  const BacktestResponse({
    this.runId,
    required this.symbol,
    required this.period,
    this.strategyName,
    this.engineVersion,
    this.dataStatus,
    required this.metadata,
    required this.dataRange,
    required this.metrics,
    this.inSample,
    this.outOfSample,
    required this.walkForward,
    this.walkForwardPositiveFolds,
    required this.equityCurve,
    required this.trades,
    required this.assumptions,
    required this.warnings,
  });

  int get positiveFoldsCount {
    if (walkForwardPositiveFolds != null) return walkForwardPositiveFolds!;
    return walkForward.where((f) => f.strategyReturnPct > 0).length;
  }

  factory BacktestResponse.fromJson(Map<String, dynamic> json) {
    final wfList = json['walk_forward'] is List
        ? (json['walk_forward'] as List)
            .whereType<Map>()
            .map((e) => WalkForwardFold.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <WalkForwardFold>[];

    final equityList = json['equity_curve'] is List
        ? (json['equity_curve'] as List)
            .whereType<Map>()
            .map((e) => EquityCurvePoint.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <EquityCurvePoint>[];

    final tradeList = json['trades'] is List
        ? (json['trades'] as List)
            .whereType<Map>()
            .map((e) => TradeRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <TradeRecord>[];

    return BacktestResponse(
      runId: _asString(json['run_id']),
      symbol: (_asString(json['symbol']) ?? '-').toUpperCase(),
      period: _asString(json['period']) ?? '-',
      strategyName: _asString(json['strategy_name']),
      engineVersion: _asString(json['engine_version']),
      dataStatus: _asString(json['data_status']),
      metadata: DataMetadata.fromJson(
        json['metadata'] is Map
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : null,
      ),
      dataRange: DataRange.fromJson(
        json['data_range'] is Map
            ? Map<String, dynamic>.from(json['data_range'] as Map)
            : null,
      ),
      metrics: BacktestMetrics.fromJson(
        json['metrics'] is Map
            ? Map<String, dynamic>.from(json['metrics'] as Map)
            : null,
      ),
      inSample: json['in_sample'] is Map
          ? BacktestMetrics.fromJson(
              Map<String, dynamic>.from(json['in_sample'] as Map),
            )
          : null,
      outOfSample: json['out_of_sample'] is Map
          ? BacktestMetrics.fromJson(
              Map<String, dynamic>.from(json['out_of_sample'] as Map),
            )
          : null,
      walkForward: wfList,
      walkForwardPositiveFolds: _asInt(json['walk_forward_positive_folds']),
      equityCurve: equityList,
      trades: tradeList,
      assumptions: _asStringList(json['assumptions']),
      warnings: _asStringList(json['warnings']),
    );
  }
}

enum SimulationMethod {
  bootstrap('bootstrap', 'Bootstrap Blok'),
  gbm('gbm', 'Geometric Brownian Motion (GBM)');

  final String apiValue;
  final String label;
  const SimulationMethod(this.apiValue, this.label);

  static SimulationMethod fromApi(String? value) {
    return value?.toLowerCase() == 'gbm'
        ? SimulationMethod.gbm
        : SimulationMethod.bootstrap;
  }
}

class SimulationParams {
  final int horizonDays;
  final int nPaths;
  final SimulationMethod method;
  final int blockSize;

  const SimulationParams({
    this.horizonDays = 60,
    this.nPaths = 1000,
    this.method = SimulationMethod.bootstrap,
    this.blockSize = 5,
  });

  SimulationParams copyWith({
    int? horizonDays,
    int? nPaths,
    SimulationMethod? method,
    int? blockSize,
  }) {
    return SimulationParams(
      horizonDays: horizonDays ?? this.horizonDays,
      nPaths: nPaths ?? this.nPaths,
      method: method ?? this.method,
      blockSize: blockSize ?? this.blockSize,
    );
  }

  Map<String, dynamic> toRequestJson({
    required String symbol,
    required StrategyPeriod period,
  }) {
    return {
      'symbol': symbol.trim().toUpperCase(),
      'period': period.apiValue,
      'horizon_days': horizonDays,
      'n_paths': nPaths,
      'method': method.apiValue,
      if (method == SimulationMethod.bootstrap) 'block_size': blockSize,
    };
  }
}

class PercentileBand {
  final int step;
  final double p5;
  final double p25;
  final double p50;
  final double p75;
  final double p95;

  const PercentileBand({
    required this.step,
    required this.p5,
    required this.p25,
    required this.p50,
    required this.p75,
    required this.p95,
  });

  factory PercentileBand.fromJson(Map<String, dynamic> json) {
    return PercentileBand(
      step: _asInt(json['step']) ?? 0,
      p5: _asDouble(json['p5']) ?? 0.0,
      p25: _asDouble(json['p25']) ?? 0.0,
      p50: _asDouble(json['p50']) ?? 0.0,
      p75: _asDouble(json['p75']) ?? 0.0,
      p95: _asDouble(json['p95']) ?? 0.0,
    );
  }
}

class SimulationScenario {
  final String name;
  final String label;
  final double? probability;
  final List<double> returnRangePct;
  final double? medianPrice;
  final String? definition;

  const SimulationScenario({
    required this.name,
    required this.label,
    this.probability,
    required this.returnRangePct,
    this.medianPrice,
    this.definition,
  });

  factory SimulationScenario.fromJson(Map<String, dynamic> json) {
    final rangeRaw = json['return_range_pct'];
    final range = rangeRaw is List
        ? rangeRaw.map(_asDouble).whereType<double>().toList(growable: false)
        : const <double>[];
    final name = (_asString(json['name']) ?? 'BASE').toUpperCase();
    return SimulationScenario(
      name: name,
      label: _asString(json['label']) ?? name,
      probability: _asDouble(json['probability']),
      returnRangePct: range,
      medianPrice: _asDouble(json['median_price']),
      definition: _asString(json['definition']),
    );
  }
}

class HistogramBin {
  final double fromPct;
  final double toPct;
  final int count;

  const HistogramBin({
    required this.fromPct,
    required this.toPct,
    required this.count,
  });

  double get midpoint => (fromPct + toPct) / 2.0;

  factory HistogramBin.fromJson(Map<String, dynamic> json) {
    return HistogramBin(
      fromPct: _asDouble(json['from_pct']) ?? 0.0,
      toPct: _asDouble(json['to_pct']) ?? 0.0,
      count: _asInt(json['count']) ?? 0,
    );
  }
}

class SimulationResponse {
  final String? runId;
  final String symbol;
  final String? modelVersion;
  final String method;
  final String? dataStatus;
  final DataMetadata metadata;
  final DataRange dataPeriod;
  final double? startPrice;
  final int horizonDays;
  final int nPaths;
  final List<PercentileBand> percentileBands;
  final List<List<double>> samplePaths;
  final Map<String, double> finalPricePercentiles;
  final Map<String, double> returnPercentiles;
  final double? probabilityProfit;
  final double? expectedShortfall95Pct;
  final double? var95Pct;
  final List<SimulationScenario> scenarios;
  final List<HistogramBin> histogram;
  final List<String> assumptions;
  final String? disclaimer;

  const SimulationResponse({
    this.runId,
    required this.symbol,
    this.modelVersion,
    required this.method,
    this.dataStatus,
    required this.metadata,
    required this.dataPeriod,
    this.startPrice,
    required this.horizonDays,
    required this.nPaths,
    required this.percentileBands,
    required this.samplePaths,
    required this.finalPricePercentiles,
    required this.returnPercentiles,
    this.probabilityProfit,
    this.expectedShortfall95Pct,
    this.var95Pct,
    required this.scenarios,
    required this.histogram,
    required this.assumptions,
    this.disclaimer,
  });

  factory SimulationResponse.fromJson(Map<String, dynamic> json) {
    final bands = json['percentile_bands'] is List
        ? (json['percentile_bands'] as List)
            .whereType<Map>()
            .map((e) => PercentileBand.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <PercentileBand>[];

    final paths = <List<double>>[];
    if (json['sample_paths'] is List) {
      for (final rawPath in (json['sample_paths'] as List)) {
        if (rawPath is List) {
          final parsed = rawPath
              .map(_asDouble)
              .whereType<double>()
              .toList(growable: false);
          if (parsed.isNotEmpty) paths.add(parsed);
        }
      }
    }

    Map<String, double> parseDoubleMap(dynamic raw) {
      if (raw is! Map) return const {};
      final result = <String, double>{};
      raw.forEach((key, value) {
        final d = _asDouble(value);
        if (d != null) {
          result[key.toString()] = d;
        }
      });
      return result;
    }

    final scenarios = json['scenarios'] is List
        ? (json['scenarios'] as List)
            .whereType<Map>()
            .map(
              (e) => SimulationScenario.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(growable: false)
        : const <SimulationScenario>[];

    final histogram = json['histogram'] is List
        ? (json['histogram'] as List)
            .whereType<Map>()
            .map((e) => HistogramBin.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <HistogramBin>[];

    return SimulationResponse(
      runId: _asString(json['run_id']),
      symbol: (_asString(json['symbol']) ?? '-').toUpperCase(),
      modelVersion: _asString(json['model_version']),
      method: _asString(json['method']) ?? 'bootstrap',
      dataStatus: _asString(json['data_status']),
      metadata: DataMetadata.fromJson(
        json['metadata'] is Map
            ? Map<String, dynamic>.from(json['metadata'] as Map)
            : null,
      ),
      dataPeriod: DataRange.fromJson(
        json['data_period'] is Map
            ? Map<String, dynamic>.from(json['data_period'] as Map)
            : null,
      ),
      startPrice: _asDouble(json['start_price']),
      horizonDays: _asInt(json['horizon_days']) ?? math.max(bands.length - 1, 0),
      nPaths: _asInt(json['n_paths']) ?? 0,
      percentileBands: bands,
      samplePaths: paths,
      finalPricePercentiles: parseDoubleMap(json['final_price_percentiles']),
      returnPercentiles: parseDoubleMap(json['return_percentiles']),
      probabilityProfit: _asDouble(json['probability_profit']),
      expectedShortfall95Pct: _asDouble(json['expected_shortfall_95_pct']),
      var95Pct: _asDouble(json['var_95_pct']),
      scenarios: scenarios,
      histogram: histogram,
      assumptions: _asStringList(json['assumptions']),
      disclaimer: _asString(json['disclaimer']),
    );
  }
}

class HistoryHeadlineMetric {
  final String label;
  final double? value;
  final String? unit;

  const HistoryHeadlineMetric({
    required this.label,
    this.value,
    this.unit,
  });

  factory HistoryHeadlineMetric.fromJson(Map<String, dynamic> json) {
    return HistoryHeadlineMetric(
      label: _asString(json['label']) ?? 'Metrik',
      value: _asDouble(json['value']),
      unit: _asString(json['unit']),
    );
  }
}

class HistoryItem {
  final String id;
  final String kind; // BACKTEST | SIMULATION
  final String symbol;
  final String name;
  final String createdAt;
  final HistoryHeadlineMetric? headlineMetric;
  final String? engineVersion;
  final String? dataSource;

  const HistoryItem({
    required this.id,
    required this.kind,
    required this.symbol,
    required this.name,
    required this.createdAt,
    this.headlineMetric,
    this.engineVersion,
    this.dataSource,
  });

  bool get isBacktest => kind.toUpperCase() == 'BACKTEST';
  bool get isSimulation => kind.toUpperCase() == 'SIMULATION';

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: _asString(json['id']) ?? '',
      kind: (_asString(json['kind']) ?? 'BACKTEST').toUpperCase(),
      symbol: (_asString(json['symbol']) ?? '-').toUpperCase(),
      name: _asString(json['name']) ?? 'Eksperimen Strategi',
      createdAt: _asString(json['created_at']) ?? '',
      headlineMetric: json['headline_metric'] is Map
          ? HistoryHeadlineMetric.fromJson(
              Map<String, dynamic>.from(json['headline_metric'] as Map),
            )
          : null,
      engineVersion: _asString(json['engine_version']),
      dataSource: _asString(json['data_source']),
    );
  }
}

class HistoryDetailResponse {
  final String kind;
  final Map<String, dynamic> request;
  final BacktestResponse? backtestResult;
  final SimulationResponse? simulationResult;

  const HistoryDetailResponse({
    required this.kind,
    required this.request,
    this.backtestResult,
    this.simulationResult,
  });

  bool get isBacktest => kind.toUpperCase() == 'BACKTEST';
  bool get isSimulation => kind.toUpperCase() == 'SIMULATION';

  factory HistoryDetailResponse.fromJson(Map<String, dynamic> json) {
    final kind = (_asString(json['kind']) ?? 'BACKTEST').toUpperCase();
    final request = json['request'] is Map
        ? Map<String, dynamic>.from(json['request'] as Map)
        : const <String, dynamic>{};
    final resultMap = json['result'] is Map
        ? Map<String, dynamic>.from(json['result'] as Map)
        : null;

    return HistoryDetailResponse(
      kind: kind,
      request: request,
      backtestResult:
          kind == 'BACKTEST' && resultMap != null
              ? BacktestResponse.fromJson(resultMap)
              : null,
      simulationResult:
          kind == 'SIMULATION' && resultMap != null
              ? SimulationResponse.fromJson(resultMap)
              : null,
    );
  }
}

/// Strategy template returned by `GET /strategies/templates`.
/// Intentionally carries NO win-rate or performance numbers.
class StrategyTemplateItem {
  final String id;
  final String name;
  final String description;
  final String category;
  final String difficulty;
  final Map<String, dynamic> config;

  const StrategyTemplateItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.config,
  });

  String get categoryLabel {
    switch (category.toUpperCase()) {
      case 'TREND':
        return 'Trend';
      case 'MEAN_REVERSION':
        return 'Mean Reversion';
      case 'MOMENTUM':
        return 'Momentum';
      case 'BREAKOUT':
        return 'Breakout';
      case 'VOLATILITY':
        return 'Volatilitas';
      default:
        return category;
    }
  }

  String get difficultyLabel {
    switch (difficulty.toUpperCase()) {
      case 'PEMULA':
        return 'Pemula';
      case 'MENENGAH':
        return 'Menengah';
      case 'LANJUTAN':
        return 'Lanjutan';
      default:
        return difficulty;
    }
  }

  StrategyBuilderConfig toBuilderConfig() {
    return StrategyBuilderConfig.fromTemplateConfig(
      config,
      fallbackName: name,
    );
  }

  factory StrategyTemplateItem.fromJson(Map<String, dynamic> json) {
    return StrategyTemplateItem(
      id: _asString(json['id']) ?? '',
      name: _asString(json['name']) ?? 'Template Strategi',
      description: _asString(json['description']) ?? '',
      category: (_asString(json['category']) ?? 'TREND').toUpperCase(),
      difficulty: (_asString(json['difficulty']) ?? 'PEMULA').toUpperCase(),
      config: json['config'] is Map
          ? Map<String, dynamic>.from(json['config'] as Map)
          : const <String, dynamic>{},
    );
  }
}
