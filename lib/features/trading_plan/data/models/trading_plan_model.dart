import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/charts/chart_models.dart';

enum TradingBias {
  bullish('Bullish'),
  neutral('Netral'),
  bearish('Bearish'),
  unknown('Tidak Diketahui');

  final String label;
  const TradingBias(this.label);

  static TradingBias fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'BULLISH':
        return TradingBias.bullish;
      case 'NEUTRAL':
        return TradingBias.neutral;
      case 'BEARISH':
        return TradingBias.bearish;
      default:
        return TradingBias.unknown;
    }
  }
}

enum SetupType {
  supportBounce('Support Bounce'),
  breakout('Breakout'),
  breakoutRetest('Breakout Retest'),
  none('Tidak Ada'),
  unknown('Lainnya');

  final String label;
  const SetupType(this.label);

  static SetupType fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'SUPPORT_BOUNCE':
        return SetupType.supportBounce;
      case 'BREAKOUT':
        return SetupType.breakout;
      case 'BREAKOUT_RETEST':
        return SetupType.breakoutRetest;
      case 'NONE':
        return SetupType.none;
      default:
        return SetupType.unknown;
    }
  }
}

enum SetupStatus {
  setupAvailable('Setup Tersedia'),
  waitForConfirmation('Tunggu Konfirmasi'),
  entryZoneApproaching('Mendekati Zona Entry'),
  breakoutConfirmed('Breakout Terkonfirmasi'),
  retestInProgress('Retest Berlangsung'),
  targetReached('Target Tercapai'),
  stopLossHit('Stop Loss Tersentuh'),
  setupInvalidated('Setup Tidak Berlaku'),
  noValidSetup('Tidak Ada Setup Valid'),
  unknown('Status Tidak Diketahui');

  final String label;
  const SetupStatus(this.label);

  static SetupStatus fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'SETUP_AVAILABLE':
        return SetupStatus.setupAvailable;
      case 'WAIT_FOR_CONFIRMATION':
        return SetupStatus.waitForConfirmation;
      case 'ENTRY_ZONE_APPROACHING':
        return SetupStatus.entryZoneApproaching;
      case 'BREAKOUT_CONFIRMED':
        return SetupStatus.breakoutConfirmed;
      case 'RETEST_IN_PROGRESS':
        return SetupStatus.retestInProgress;
      case 'TARGET_REACHED':
        return SetupStatus.targetReached;
      case 'STOP_LOSS_HIT':
        return SetupStatus.stopLossHit;
      case 'SETUP_INVALIDATED':
        return SetupStatus.setupInvalidated;
      case 'NO_VALID_SETUP':
        return SetupStatus.noValidSetup;
      default:
        return SetupStatus.unknown;
    }
  }
}

enum RiskClass {
  rendah('Rendah'),
  sedang('Sedang'),
  tinggi('Tinggi'),
  unknown('Tidak Diketahui');

  final String label;
  const RiskClass(this.label);

  static RiskClass fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'RENDAH':
      case 'LOW':
        return RiskClass.rendah;
      case 'SEDANG':
      case 'MEDIUM':
        return RiskClass.sedang;
      case 'TINGGI':
      case 'HIGH':
        return RiskClass.tinggi;
      default:
        return RiskClass.unknown;
    }
  }
}

enum TradingDataStatus {
  realtime('Real-time'),
  delayed('Tertunda'),
  endOfDay('EOD'),
  historical('Historis'),
  cached('Cache'),
  stale('Usang'),
  unavailable('Tidak Tersedia'),
  unknown('Data Provider');

  final String label;
  const TradingDataStatus(this.label);

  static TradingDataStatus fromApi(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'REALTIME':
        return TradingDataStatus.realtime;
      case 'DELAYED':
        return TradingDataStatus.delayed;
      case 'END_OF_DAY':
        return TradingDataStatus.endOfDay;
      case 'HISTORICAL':
        return TradingDataStatus.historical;
      case 'CACHED':
        return TradingDataStatus.cached;
      case 'STALE':
        return TradingDataStatus.stale;
      case 'UNAVAILABLE':
        return TradingDataStatus.unavailable;
      default:
        return TradingDataStatus.unknown;
    }
  }
}

class TradingTrendModel {
  final TradingBias direction;
  final double? ema20;
  final double? ema50;
  final double? sma200;
  final double? adx14;
  final double? rsi14;
  final TradingBias? higherTimeframeDirection;
  final String? higherTimeframeNote;

  const TradingTrendModel({
    required this.direction,
    this.ema20,
    this.ema50,
    this.sma200,
    this.adx14,
    this.rsi14,
    this.higherTimeframeDirection,
    this.higherTimeframeNote,
  });

  factory TradingTrendModel.fromJson(Map<String, dynamic> json) {
    final htfRaw = json['higher_timeframe_direction']?.toString();
    return TradingTrendModel(
      direction: TradingBias.fromApi(json['direction']?.toString()),
      ema20: _asDouble(json['ema20']),
      ema50: _asDouble(json['ema50']),
      sma200: _asDouble(json['sma200']),
      adx14: _asDouble(json['adx14']),
      rsi14: _asDouble(json['rsi14']),
      higherTimeframeDirection: htfRaw != null
          ? TradingBias.fromApi(htfRaw)
          : null,
      higherTimeframeNote: json['higher_timeframe_note']?.toString(),
    );
  }
}

class PriceZoneModel {
  final String label;
  final double? low;
  final double? high;
  final double? mid;
  final int? touches;
  final double? strength;
  final String? basis;

  const PriceZoneModel({
    required this.label,
    this.low,
    this.high,
    this.mid,
    this.touches,
    this.strength,
    this.basis,
  });

  factory PriceZoneModel.fromJson(Map<String, dynamic> json) {
    return PriceZoneModel(
      label: json['label']?.toString() ?? '',
      low: _asDouble(json['low']),
      high: _asDouble(json['high']),
      mid: _asDouble(json['mid']),
      touches: _asInt(json['touches']),
      strength: _asDouble(json['strength']),
      basis: json['basis']?.toString(),
    );
  }
}

class EntryZoneModel {
  final double? low;
  final double? high;

  const EntryZoneModel({this.low, this.high});

  factory EntryZoneModel.fromJson(Map<String, dynamic> json) {
    return EntryZoneModel(
      low: _asDouble(json['low']),
      high: _asDouble(json['high']),
    );
  }

  bool get isValid => low != null && high != null;
}

class StopLossModel {
  final double? price;
  final String? basis;
  final double? distancePct;

  const StopLossModel({this.price, this.basis, this.distancePct});

  factory StopLossModel.fromJson(Map<String, dynamic> json) {
    return StopLossModel(
      price: _asDouble(json['price']),
      basis: json['basis']?.toString(),
      distancePct: _asDouble(json['distance_pct']),
    );
  }
}

class TakeProfitModel {
  final String label;
  final double? price;
  final String? basis;
  final double? rewardRisk;

  const TakeProfitModel({
    required this.label,
    this.price,
    this.basis,
    this.rewardRisk,
  });

  factory TakeProfitModel.fromJson(Map<String, dynamic> json) {
    return TakeProfitModel(
      label: json['label']?.toString() ?? 'TP',
      price: _asDouble(json['price']),
      basis: json['basis']?.toString(),
      rewardRisk: _asDouble(json['reward_risk']),
    );
  }
}

class TradingSetupModel {
  final TradingBias bias;
  final SetupType type;
  final SetupStatus status;
  final String? rawStatus;
  final EntryZoneModel? entryZone;
  final List<String> confirmation;
  final bool confirmationMet;
  final String? invalidation;
  final StopLossModel? stopLoss;
  final List<TakeProfitModel> takeProfits;
  final double? rewardRisk;
  final double? minRewardRisk;
  final bool? attractive;
  final RiskClass riskClass;

  const TradingSetupModel({
    required this.bias,
    required this.type,
    required this.status,
    this.rawStatus,
    this.entryZone,
    this.confirmation = const [],
    this.confirmationMet = false,
    this.invalidation,
    this.stopLoss,
    this.takeProfits = const [],
    this.rewardRisk,
    this.minRewardRisk,
    this.attractive,
    required this.riskClass,
  });

  factory TradingSetupModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status']?.toString();
    final entryMap = _asMap(json['entry_zone']);
    final slMap = _asMap(json['stop_loss']);
    final rawTps = json['take_profits'];
    final tps = <TakeProfitModel>[];
    if (rawTps is List) {
      for (final item in rawTps) {
        final m = _asMap(item);
        if (m != null) tps.add(TakeProfitModel.fromJson(m));
      }
    }

    return TradingSetupModel(
      bias: TradingBias.fromApi(json['bias']?.toString()),
      type: SetupType.fromApi(json['type']?.toString()),
      status: SetupStatus.fromApi(rawStatus),
      rawStatus: rawStatus,
      entryZone: entryMap != null ? EntryZoneModel.fromJson(entryMap) : null,
      confirmation: _asStringList(json['confirmation']),
      confirmationMet: json['confirmation_met'] == true,
      invalidation: json['invalidation']?.toString(),
      stopLoss: slMap != null ? StopLossModel.fromJson(slMap) : null,
      takeProfits: tps,
      rewardRisk: _asDouble(json['reward_risk']),
      minRewardRisk: _asDouble(json['min_reward_risk']),
      attractive: json['attractive'] is bool ? json['attractive'] as bool : null,
      riskClass: RiskClass.fromApi(json['risk_class']?.toString()),
    );
  }
}

class AiExplanationModel {
  final bool aiNarrativeAvailable;
  final String? model;
  final String? explanation;

  const AiExplanationModel({
    required this.aiNarrativeAvailable,
    this.model,
    this.explanation,
  });

  factory AiExplanationModel.fromJson(Map<String, dynamic> json) {
    return AiExplanationModel(
      aiNarrativeAvailable: json['ai_narrative_available'] == true,
      model: json['model']?.toString(),
      explanation: json['explanation']?.toString(),
    );
  }
}

class TradingPlanModel {
  final String symbol;
  final String? methodologyVersion;
  final String horizon;
  final String? timeframe;
  final int? lookbackBars;
  final TradingDataStatus dataStatus;
  final String? rawDataStatus;
  final bool isCurrent;
  final String? source;
  final DateTime? retrievedAt;
  final String? freshness;
  final DateTime? analysisTimestamp;
  final DateTime? lastBarTimestamp;
  final double? currentPrice;
  final TradingTrendModel? trend;
  final double? atr14;
  final double? atrPct;
  final List<PriceZoneModel> supports;
  final List<PriceZoneModel> resistances;
  final TradingSetupModel? setup;
  final List<String> evidence;
  final List<String> assumptions;
  final List<String> warnings;
  final AiExplanationModel? aiExplanation;
  final String? disclaimer;

  const TradingPlanModel({
    required this.symbol,
    this.methodologyVersion,
    required this.horizon,
    this.timeframe,
    this.lookbackBars,
    required this.dataStatus,
    this.rawDataStatus,
    required this.isCurrent,
    this.source,
    this.retrievedAt,
    this.freshness,
    this.analysisTimestamp,
    this.lastBarTimestamp,
    this.currentPrice,
    this.trend,
    this.atr14,
    this.atrPct,
    this.supports = const [],
    this.resistances = const [],
    this.setup,
    this.evidence = const [],
    this.assumptions = const [],
    this.warnings = const [],
    this.aiExplanation,
    this.disclaimer,
  });

  bool get isStaleOrNotCurrent =>
      !isCurrent ||
      dataStatus == TradingDataStatus.stale ||
      freshness?.toLowerCase() == 'stale';

  factory TradingPlanModel.fromJson(Map<String, dynamic> json) {
    final metadata = _asMap(json['metadata']) ?? const <String, dynamic>{};
    final trendMap = _asMap(json['trend']);
    final setupMap = _asMap(json['setup']);
    final aiMap = _asMap(json['ai_explanation']);

    final rawSupports = json['supports'];
    final supports = <PriceZoneModel>[];
    if (rawSupports is List) {
      for (final item in rawSupports) {
        final m = _asMap(item);
        if (m != null) supports.add(PriceZoneModel.fromJson(m));
      }
    }

    final rawResistances = json['resistances'];
    final resistances = <PriceZoneModel>[];
    if (rawResistances is List) {
      for (final item in rawResistances) {
        final m = _asMap(item);
        if (m != null) resistances.add(PriceZoneModel.fromJson(m));
      }
    }

    final rawDataStatus = json['data_status']?.toString();

    return TradingPlanModel(
      symbol: json['symbol']?.toString() ?? '',
      methodologyVersion: json['methodology_version']?.toString(),
      horizon: json['horizon']?.toString() ?? 'H5',
      timeframe: json['timeframe']?.toString(),
      lookbackBars: _asInt(json['lookback_bars']),
      dataStatus: TradingDataStatus.fromApi(rawDataStatus),
      rawDataStatus: rawDataStatus,
      isCurrent: json['is_current'] != false,
      source: metadata['source']?.toString(),
      retrievedAt: _asDateTime(metadata['retrieved_at']),
      freshness: metadata['freshness']?.toString(),
      analysisTimestamp: _asDateTime(json['analysis_timestamp']),
      lastBarTimestamp: _asDateTime(json['last_bar_timestamp']),
      currentPrice: _asDouble(json['current_price']),
      trend: trendMap != null ? TradingTrendModel.fromJson(trendMap) : null,
      atr14: _asDouble(json['atr14']),
      atrPct: _asDouble(json['atr_pct']),
      supports: supports,
      resistances: resistances,
      setup: setupMap != null ? TradingSetupModel.fromJson(setupMap) : null,
      evidence: _asStringList(json['evidence']),
      assumptions: _asStringList(json['assumptions']),
      warnings: _asStringList(json['warnings']),
      aiExplanation: aiMap != null ? AiExplanationModel.fromJson(aiMap) : null,
      disclaimer: json['disclaimer']?.toString(),
    );
  }
}

/// Overlay visibility toggles shared between [TradingPlanCard] and [StockChart].
class TradingPlanOverlayState {
  final bool showEntry;
  final bool showSupport;
  final bool showResistance;
  final bool showStopLoss;
  final bool showTakeProfit;

  const TradingPlanOverlayState({
    this.showEntry = true,
    this.showSupport = true,
    this.showResistance = true,
    this.showStopLoss = true,
    this.showTakeProfit = true,
  });

  TradingPlanOverlayState copyWith({
    bool? showEntry,
    bool? showSupport,
    bool? showResistance,
    bool? showStopLoss,
    bool? showTakeProfit,
  }) {
    return TradingPlanOverlayState(
      showEntry: showEntry ?? this.showEntry,
      showSupport: showSupport ?? this.showSupport,
      showResistance: showResistance ?? this.showResistance,
      showStopLoss: showStopLoss ?? this.showStopLoss,
      showTakeProfit: showTakeProfit ?? this.showTakeProfit,
    );
  }

  List<ChartZone> buildZones(TradingPlanModel plan) {
    final result = <ChartZone>[];
    if (showEntry) {
      final ez = plan.setup?.entryZone;
      if (ez != null && ez.isValid) {
        result.add(
          ChartZone(
            low: ez.low!,
            high: ez.high!,
            label: 'Entry',
            color: AppColors.chartEntry,
          ),
        );
      }
    }
    if (showSupport) {
      for (final s in plan.supports) {
        if (s.low != null && s.high != null) {
          result.add(
            ChartZone(
              low: s.low!,
              high: s.high!,
              label: s.label.isEmpty ? 'S' : s.label,
              color: AppColors.chartSupport,
            ),
          );
        }
      }
    }
    if (showResistance) {
      for (final r in plan.resistances) {
        if (r.low != null && r.high != null) {
          result.add(
            ChartZone(
              low: r.low!,
              high: r.high!,
              label: r.label.isEmpty ? 'R' : r.label,
              color: AppColors.chartResistance,
            ),
          );
        }
      }
    }
    return result;
  }

  List<ChartLevel> buildLevels(TradingPlanModel plan) {
    final result = <ChartLevel>[];
    if (showStopLoss) {
      final sl = plan.setup?.stopLoss?.price;
      if (sl != null) {
        result.add(
          ChartLevel(
            price: sl,
            label: 'SL',
            color: AppColors.chartStopLoss,
            dashed: true,
          ),
        );
      }
    }
    if (showTakeProfit) {
      final tps = plan.setup?.takeProfits ?? const <TakeProfitModel>[];
      for (final tp in tps) {
        if (tp.price != null) {
          result.add(
            ChartLevel(
              price: tp.price!,
              label: tp.label.isEmpty ? 'TP' : tp.label,
              color: AppColors.chartTarget,
              dashed: true,
            ),
          );
        }
      }
    }
    return result;
  }
}

Map<String, dynamic>? _asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

double? _asDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

DateTime? _asDateTime(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

List<String> _asStringList(dynamic v) {
  if (v is! List) return const [];
  return v
      .where((e) => e != null && e.toString().trim().isNotEmpty)
      .map((e) => e.toString())
      .toList(growable: false);
}
