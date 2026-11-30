import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/features/trading_plan/data/models/trading_plan_model.dart';

void main() {
  group('TradingPlanModel.fromJson', () {
    test('parses full valid trading-plan payload accurately', () {
      final fixture = <String, dynamic>{
        'symbol': 'BBCA',
        'methodology_version': 'tp-1.0.0',
        'horizon': 'H5',
        'timeframe': '1d',
        'lookback_bars': 250,
        'data_status': 'END_OF_DAY',
        'is_current': true,
        'metadata': {
          'source': 'yfinance',
          'retrieved_at': '2026-11-30T08:00:00+07:00',
          'freshness': 'fresh',
        },
        'analysis_timestamp': '2026-11-30T08:00:00+07:00',
        'last_bar_timestamp': '2026-11-28T00:00:00+07:00',
        'current_price': 9475.0,
        'trend': {
          'direction': 'BULLISH',
          'ema20': 9300.0,
          'ema50': 9100.0,
          'sma200': 8800.0,
          'adx14': 24.1,
          'rsi14': 61.2,
          'higher_timeframe_direction': 'BULLISH',
          'higher_timeframe_note': 'Struktur mingguan searah.',
        },
        'atr14': 145.0,
        'atr_pct': 1.53,
        'supports': [
          {
            'label': 'S1',
            'low': 9075.0,
            'high': 9125.0,
            'mid': 9100.0,
            'touches': 4,
            'strength': 0.78,
            'basis': 'Swing low berulang (4x) + EMA50',
          },
        ],
        'resistances': [
          {
            'label': 'R1',
            'low': 9775.0,
            'high': 9825.0,
            'mid': 9800.0,
            'touches': 3,
            'strength': 0.66,
            'basis': 'Swing high berulang (3x)',
          },
        ],
        'setup': {
          'bias': 'BULLISH',
          'type': 'SUPPORT_BOUNCE',
          'status': 'WAIT_FOR_CONFIRMATION',
          'entry_zone': {'low': 9100.0, 'high': 9175.0},
          'confirmation': [
            'Candle penolakan (pin bar / bullish engulfing) di zona S1',
          ],
          'confirmation_met': false,
          'invalidation': 'Penutupan harian di bawah 8.975',
          'stop_loss': {
            'price': 8975.0,
            'basis': 'Di bawah S1 - 0,5x ATR',
            'distance_pct': 1.9,
          },
          'take_profits': [
            {
              'label': 'TP1',
              'price': 9800.0,
              'basis': 'R1',
              'reward_risk': 3.1,
            },
          ],
          'reward_risk': 3.1,
          'min_reward_risk': 1.5,
          'attractive': true,
          'risk_class': 'SEDANG',
        },
        'evidence': ['Harga di atas EMA20 & EMA50'],
        'assumptions': ['Data EOD harian', 'Tick size BEI diterapkan'],
        'warnings': ['Data END_OF_DAY — bukan harga real-time'],
        'ai_explanation': {
          'ai_narrative_available': false,
          'model': null,
          'explanation': 'Narasi AI dinonaktifkan pada server.',
        },
        'disclaimer': 'Informasi analitis, bukan saran investasi.',
      };

      final plan = TradingPlanModel.fromJson(fixture);

      expect(plan.symbol, 'BBCA');
      expect(plan.methodologyVersion, 'tp-1.0.0');
      expect(plan.horizon, 'H5');
      expect(plan.dataStatus, TradingDataStatus.endOfDay);
      expect(plan.dataStatus.label, 'EOD');
      expect(plan.isCurrent, isTrue);
      expect(plan.isStaleOrNotCurrent, isFalse);
      expect(plan.source, 'yfinance');
      expect(plan.currentPrice, 9475.0);
      expect(plan.supports.length, 1);
      expect(plan.resistances.length, 1);
      expect(plan.setup, isNotNull);
      expect(plan.setup!.bias, TradingBias.bullish);
      expect(plan.setup!.type, SetupType.supportBounce);
      expect(plan.setup!.status, SetupStatus.waitForConfirmation);
      expect(plan.setup!.status.label, 'Tunggu Konfirmasi');
      expect(plan.setup!.entryZone!.low, 9100.0);
      expect(plan.setup!.stopLoss!.price, 8975.0);
      expect(plan.setup!.takeProfits.first.price, 9800.0);
      expect(plan.setup!.riskClass, RiskClass.sedang);
      expect(plan.aiExplanation!.aiNarrativeAvailable, isFalse);

      const overlay = TradingPlanOverlayState();
      expect(overlay.buildZones(plan).length, 3); // Entry + S1 + R1
      expect(overlay.buildLevels(plan).length, 2); // SL + TP1
    });

    test('parses NO_VALID_SETUP with nulls and unknown enums safely', () {
      final fixture = <String, dynamic>{
        'symbol': 'TLKM',
        'horizon': 'H1',
        'data_status': 'STALE',
        'is_current': false,
        'setup': {
          'bias': 'SIDEWAYS_FUTURE_ENUM',
          'type': 'NONE',
          'status': 'NO_VALID_SETUP',
          'entry_zone': null,
          'confirmation': <dynamic>[],
          'confirmation_met': false,
          'invalidation': null,
          'stop_loss': null,
          'take_profits': <dynamic>[],
          'reward_risk': null,
          'min_reward_risk': 1.5,
          'attractive': false,
          'risk_class': 'UNKNOWN_LEVEL',
        },
        'supports': <dynamic>[],
        'resistances': <dynamic>[],
      };

      final plan = TradingPlanModel.fromJson(fixture);

      expect(plan.symbol, 'TLKM');
      expect(plan.isCurrent, isFalse);
      expect(plan.dataStatus, TradingDataStatus.stale);
      expect(plan.isStaleOrNotCurrent, isTrue);
      expect(plan.setup!.status, SetupStatus.noValidSetup);
      expect(plan.setup!.status.label, 'Tidak Ada Setup Valid');
      expect(plan.setup!.bias, TradingBias.unknown);
      expect(plan.setup!.riskClass, RiskClass.unknown);
      expect(plan.setup!.entryZone, isNull);
      expect(plan.setup!.stopLoss, isNull);
      expect(plan.setup!.takeProfits, isEmpty);
      expect(plan.setup!.rewardRisk, isNull);

      const overlay = TradingPlanOverlayState();
      expect(overlay.buildZones(plan), isEmpty);
      expect(overlay.buildLevels(plan), isEmpty);
    });
  });
}
