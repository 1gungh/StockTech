import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/features/strategy_lab/domain/models/strategy_models.dart';

void main() {
  group('StrategyBuilderConfig serialization & validation', () {
    test('serializes to exact POST /strategies/backtest contract JSON', () {
      const config = StrategyBuilderConfig(
        strategyName: 'EMA 20/50 + RSI',
        timeframe: StrategyTimeframe.d1,
        period: StrategyPeriod.y3,
        indicators: [
          IndicatorConfig(
            id: 'i1',
            type: IndicatorType.ema,
            parameters: {'period': 20},
          ),
          IndicatorConfig(
            id: 'i2',
            type: IndicatorType.ema,
            parameters: {'period': 50},
          ),
          IndicatorConfig(
            id: 'i3',
            type: IndicatorType.rsi,
            parameters: {'period': 14},
          ),
        ],
        entry: ConditionGroup(
          logic: LogicOperator.and,
          conditions: [
            StrategyCondition(
              id: 'e1',
              left: 'EMA(20)',
              op: ConditionOperator.crossesAbove,
              right: 'EMA(50)',
            ),
            StrategyCondition(
              id: 'e2',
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
              id: 'x1',
              left: 'EMA(20)',
              op: ConditionOperator.crossesBelow,
              right: 'EMA(50)',
            ),
            StrategyCondition(
              id: 'x2',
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

      expect(config.validate(), isNull);

      final json = config.toBacktestJson('bbca');
      expect(json, {
        'symbol': 'BBCA',
        'period': '3y',
        'strategy_name': 'EMA 20/50 + RSI',
        'entry': {
          'logic': 'AND',
          'conditions': [
            {'left': 'EMA(20)', 'op': 'crosses_above', 'right': 'EMA(50)'},
            {'left': 'RSI(14)', 'op': 'lt', 'right': '70'},
          ],
        },
        'exit': {
          'logic': 'OR',
          'conditions': [
            {'left': 'EMA(20)', 'op': 'crosses_below', 'right': 'EMA(50)'},
            {'left': 'RSI(14)', 'op': 'gt', 'right': '75'},
          ],
        },
        'stop_loss_pct': 5.0,
        'take_profit_pct': 10.0,
        'position_size_pct': 100.0,
        'initial_capital': 100000000,
        'buy_fee_pct': 0.15,
        'sell_fee_pct': 0.25,
        'slippage_pct': 0.10,
        'walk_forward_folds': 5,
      });
    });

    test('serializes null stop_loss_pct / take_profit_pct when disabled', () {
      final config = StrategyBuilderConfig.initial().copyWith(
        stopLossEnabled: false,
        takeProfitEnabled: false,
      );
      final json = config.toBacktestJson('TLKM');
      expect(json['stop_loss_pct'], isNull);
      expect(json['take_profit_pct'], isNull);
    });

    test('validates entry/exit non-empty and numeric bounds', () {
      final noEntry = StrategyBuilderConfig.initial().copyWith(
        entry: const ConditionGroup(logic: LogicOperator.and, conditions: []),
      );
      expect(noEntry.validate(), isNotNull);

      final noExit = StrategyBuilderConfig.initial().copyWith(
        exit: const ConditionGroup(logic: LogicOperator.or, conditions: []),
      );
      expect(noExit.validate(), isNotNull);

      final badPosition = StrategyBuilderConfig.initial().copyWith(
        positionSizePct: 150.0,
      );
      expect(badPosition.validate(), isNotNull);
    });

    test('generates contract operands for all 8 indicators', () {
      final config = StrategyBuilderConfig.initial().copyWith(
        indicators: const [
          IndicatorConfig(id: '1', type: IndicatorType.ema, parameters: {'period': 20}),
          IndicatorConfig(id: '2', type: IndicatorType.sma, parameters: {'period': 50}),
          IndicatorConfig(id: '3', type: IndicatorType.rsi, parameters: {'period': 14}),
          IndicatorConfig(
            id: '4',
            type: IndicatorType.macd,
            parameters: {'fast': 12, 'slow': 26, 'signal': 9},
          ),
          IndicatorConfig(
            id: '5',
            type: IndicatorType.bollingerBands,
            parameters: {'period': 20, 'std_dev': 2.0},
          ),
          IndicatorConfig(id: '6', type: IndicatorType.atr, parameters: {'period': 14}),
          IndicatorConfig(id: '7', type: IndicatorType.adx, parameters: {'period': 14}),
          IndicatorConfig(id: '8', type: IndicatorType.volume, parameters: {'period': 20}),
        ],
      );

      final operands = config.availableOperands;
      expect(
        operands,
        containsAll([
          'CLOSE',
          'VOLUME',
          'EMA(20)',
          'SMA(50)',
          'RSI(14)',
          'MACD(12,26,9)',
          'MACD_SIGNAL(12,26,9)',
          'MACD_HIST(12,26,9)',
          'BB_UPPER(20,2)',
          'BB_MID(20,2)',
          'BB_LOWER(20,2)',
          'ATR(14)',
          'ADX(14)',
          'VOLUME_SMA(20)',
        ]),
      );
    });
  });

  group('Response fixtures parsing', () {
    test('parses BacktestResponse fixture including nullable Sharpe', () {
      final fixture = <String, dynamic>{
        'run_id': 'run-123',
        'symbol': 'BBCA',
        'period': '3y',
        'engine_version': 'bt-2.0.0',
        'data_status': 'END_OF_DAY',
        'metadata': {
          'source': 'yfinance',
          'retrieved_at': '2026-11-30T08:00:00+07:00',
          'freshness': 'fresh',
          'cached': false,
        },
        'data_range': {
          'start': '2023-11-30T00:00:00+07:00',
          'end': '2026-11-28T00:00:00+07:00',
          'bars': 740,
        },
        'metrics': {
          'net_return_pct': 14.2,
          'cagr_pct': 4.5,
          'win_rate_pct': 57.0,
          'profit_factor': 1.6,
          'max_drawdown_pct': -8.4,
          'sharpe_ratio': null,
          'total_trades': 24,
          'avg_trade_return_pct': 0.4,
          'best_trade_pct': 9.1,
          'worst_trade_pct': -5.0,
          'avg_holding_bars': 7.5,
          'exposure_pct': 41.0,
          'buy_and_hold_return_pct': 9.7,
          'final_equity': 114200000,
        },
        'in_sample': {'net_return_pct': 10.1, 'win_rate_pct': 60.0, 'total_trades': 16},
        'out_of_sample': {'net_return_pct': 3.7, 'win_rate_pct': 50.0, 'total_trades': 8},
        'walk_forward': [
          {
            'fold': 1,
            'start': '2024-01-01T00:00:00+07:00',
            'end': '2024-06-30T00:00:00+07:00',
            'strategy_return_pct': 2.1,
            'buy_hold_return_pct': 1.0,
            'trades': 6,
          },
          {
            'fold': 2,
            'start': '2024-07-01T00:00:00+07:00',
            'end': '2024-12-31T00:00:00+07:00',
            'strategy_return_pct': -1.4,
            'buy_hold_return_pct': 0.5,
            'trades': 5,
          },
        ],
        'walk_forward_positive_folds': 1,
        'equity_curve': [
          {'timestamp': '2023-11-30T00:00:00+07:00', 'equity': 100000000, 'buy_hold': 100000000},
          {'timestamp': '2026-11-28T00:00:00+07:00', 'equity': 114200000, 'buy_hold': 109700000},
        ],
        'trades': [
          {
            'entry_time': '2024-02-01T00:00:00+07:00',
            'exit_time': '2024-02-10T00:00:00+07:00',
            'entry_price': 9000,
            'exit_price': 9300,
            'return_pct': 2.9,
            'pnl': 2900000,
            'bars_held': 5,
            'exit_reason': 'TAKE_PROFIT',
          },
        ],
        'assumptions': ['Data EOD harian'],
        'warnings': ['Jumlah trade < 30 — signifikansi statistik rendah'],
      };

      final parsed = BacktestResponse.fromJson(fixture);
      expect(parsed.runId, 'run-123');
      expect(parsed.symbol, 'BBCA');
      expect(parsed.engineVersion, 'bt-2.0.0');
      expect(parsed.dataStatus, 'END_OF_DAY');
      expect(parsed.metadata.source, 'yfinance');
      expect(parsed.dataRange.bars, 740);
      expect(parsed.metrics.netReturnPct, 14.2);
      expect(parsed.metrics.sharpeRatio, isNull);
      expect(parsed.metrics.totalTrades, 24);
      expect(parsed.inSample?.netReturnPct, 10.1);
      expect(parsed.outOfSample?.netReturnPct, 3.7);
      expect(parsed.walkForward.length, 2);
      expect(parsed.positiveFoldsCount, 1);
      expect(parsed.equityCurve.length, 2);
      expect(parsed.trades.single.exitReasonIndonesian, 'Take Profit');
      expect(parsed.warnings.single, contains('< 30'));
    });

    test('parses SimulationResponse fixture completely', () {
      final fixture = <String, dynamic>{
        'run_id': 'sim-456',
        'symbol': 'BBCA',
        'model_version': 'mc-1.0.0',
        'method': 'bootstrap',
        'data_status': 'END_OF_DAY',
        'metadata': {'source': 'yfinance', 'cached': false},
        'data_period': {
          'start': '2023-11-30T00:00:00+07:00',
          'end': '2026-11-28T00:00:00+07:00',
          'bars': 740,
        },
        'start_price': 9475.0,
        'horizon_days': 60,
        'n_paths': 1000,
        'percentile_bands': [
          {'step': 0, 'p5': 9475, 'p25': 9475, 'p50': 9475, 'p75': 9475, 'p95': 9475},
          {'step': 60, 'p5': 8600, 'p25': 9150, 'p50': 9520, 'p75': 9900, 'p95': 10450},
        ],
        'sample_paths': [
          [9475.0, 9500.0, 9600.0],
        ],
        'final_price_percentiles': {
          'p5': 8600,
          'p25': 9150,
          'p50': 9520,
          'p75': 9900,
          'p95': 10450,
        },
        'return_percentiles': {'p5': -9.2, 'p50': 0.5, 'p95': 10.3},
        'probability_profit': 0.54,
        'expected_shortfall_95_pct': -12.3,
        'var_95_pct': -9.2,
        'scenarios': [
          {
            'name': 'BEARISH',
            'label': 'Bearish',
            'probability': 0.27,
            'return_range_pct': [-30.1, -4.2],
            'median_price': 8900,
            'definition': 'Return akhir < -0,5σ horizon',
          },
          {
            'name': 'BASE',
            'label': 'Base',
            'probability': 0.46,
            'return_range_pct': [-4.2, 4.2],
            'median_price': 9520,
            'definition': 'Dalam ±0,5σ horizon',
          },
          {
            'name': 'BULLISH',
            'label': 'Bullish',
            'probability': 0.27,
            'return_range_pct': [4.2, 28.0],
            'median_price': 10200,
            'definition': 'Return akhir > +0,5σ horizon',
          },
        ],
        'histogram': [
          {'from_pct': -20, 'to_pct': -15, 'count': 12},
          {'from_pct': 0, 'to_pct': 5, 'count': 240},
        ],
        'assumptions': ['Bootstrap blok 5 hari atas return log harian 3 tahun terakhir'],
        'disclaimer': 'Simulasi probabilistik, bukan prediksi pasti.',
      };

      final parsed = SimulationResponse.fromJson(fixture);
      expect(parsed.runId, 'sim-456');
      expect(parsed.modelVersion, 'mc-1.0.0');
      expect(parsed.percentileBands.length, 2);
      expect(parsed.percentileBands.last.p95, 10450);
      expect(parsed.samplePaths.single.length, 3);
      expect(parsed.finalPricePercentiles['p50'], 9520);
      expect(parsed.probabilityProfit, 0.54);
      expect(parsed.var95Pct, -9.2);
      expect(parsed.expectedShortfall95Pct, -12.3);
      expect(parsed.scenarios.length, 3);
      expect(parsed.scenarios.first.definition, 'Return akhir < -0,5σ horizon');
      expect(parsed.histogram.length, 2);
      expect(parsed.disclaimer, 'Simulasi probabilistik, bukan prediksi pasti.');
    });

    test('parses StrategyTemplateItem and infers indicators into BuilderConfig', () {
      final template = StrategyTemplateItem.fromJson({
        'id': 'golden_cross',
        'name': 'Golden Cross EMA',
        'description': 'Persilangan EMA jangka menengah.',
        'category': 'TREND',
        'difficulty': 'PEMULA',
        'config': {
          'period': '3y',
          'strategy_name': 'Golden Cross EMA',
          'entry': {
            'logic': 'AND',
            'conditions': [
              {'left': 'EMA(20)', 'op': 'crosses_above', 'right': 'EMA(50)'},
            ],
          },
          'exit': {
            'logic': 'OR',
            'conditions': [
              {'left': 'EMA(20)', 'op': 'crosses_below', 'right': 'EMA(50)'},
            ],
          },
          'stop_loss_pct': 5.0,
          'take_profit_pct': 12.0,
        },
      });

      final config = template.toBuilderConfig();
      expect(config.strategyName, 'Golden Cross EMA');
      expect(config.indicators.length, 2);
      expect(config.availableOperands, containsAll(['EMA(20)', 'EMA(50)']));
      expect(config.entry.conditions.length, 1);
      expect(config.exit.conditions.length, 1);
    });
  });
}
