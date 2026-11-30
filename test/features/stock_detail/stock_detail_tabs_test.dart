import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:stocktech/core/theme/app_theme.dart';
import 'package:stocktech/features/market/presentation/providers/market_providers.dart';
import 'package:stocktech/features/stock_detail/presentation/pages/stock_detail_page.dart';
import 'package:stocktech/features/stock_detail/presentation/providers/stock_detail_providers.dart';
import 'package:stocktech/features/trading_plan/data/models/trading_plan_model.dart';
import 'package:stocktech/features/trading_plan/presentation/providers/trading_plan_providers.dart';
import 'package:stocktech/features/watchlist/data/datasources/watchlist_remote_data_source.dart';
import 'package:stocktech/shared/widgets/charts/chart_models.dart';

Map<String, dynamic> _sampleStockInfo() => {
  'symbol': 'BBCA',
  'yf_symbol': 'BBCA.JK',
  'name': 'Bank Central Asia Tbk',
  'sector': 'Keuangan',
  'subsector': 'Perbankan',
  'board': 'Utama',
  'listing_date': '2000-05-31',
  'indexes': ['LQ45', 'IDX30', 'KOMPAS100'],
  'last': 9650.0,
  'previous_close': 9500.0,
  'change': 150.0,
  'change_pct': 1.58,
  'open': 9525.0,
  'high': 9700.0,
  'low': 9500.0,
  'volume': 84500000,
  'market_cap': 1189500000000000.0,
  'shares_outstanding': 123275050000,
  'pe_ratio': 21.45,
  'pb_ratio': 4.62,
  'roe': 0.214,
  'dividend_yield': null,
  'week_52_high': 10950.0,
  'week_52_low': 8775.0,
};

OhlcvResponse _sampleOhlcv() {
  final start = DateTime.utc(2026, 1, 10);
  final bars = List.generate(30, (i) {
    final base = 9300.0 + i * 12.0;
    return OhlcvBar(
      timestamp: start.add(Duration(days: i)),
      open: base,
      high: base + 50,
      low: base - 40,
      close: base + 20,
      volume: 60000000 + i * 500000.0,
    );
  });
  return OhlcvResponse(
    symbol: 'BBCA',
    range: '3M',
    interval: '1d',
    dataStatus: 'DELAYED',
    source: 'yfinance',
    retrievedAt: DateTime.utc(2026, 2, 10, 8, 30),
    freshness: 'fresh',
    cached: false,
    bars: bars,
  );
}

Map<String, dynamic> _sampleAnalysis() => {
  'symbol': 'BBCA',
  'quantitative': {
    'direction': 'Bullish',
    'score': 80,
    'latest_close': 9650.0,
    'indicators': {
      'sma20': 9520.0,
      'sma50': 9410.0,
      'ema20': 9545.0,
      'ema50': 9430.0,
      'rsi14': 58.4,
      'macd': 42.15,
      'macd_signal': 31.8,
      'macd_histogram': 10.35,
      'bb_upper': 9820.0,
      'bb_lower': 9220.0,
      'volume_ma20': 72500000.0,
    },
    'levels': {'support': 9200.0, 'resistance': 9900.0},
    'risk': {
      'risk_score': 3.2,
      'risk_level': 'Rendah',
      'annual_volatility_pct': 19.4,
      'max_drawdown_pct': -11.2,
      'var_95_1d_pct': -1.85,
      'beta_vs_ihsg': 0.94,
    },
    'historical_pattern': {
      'description': 'Rebound setelah RSI(14) < 38 dalam 10 hari perdagangan',
      'occurrences': 6,
      'positive_outcomes': 4,
      'small_sample_warning': true,
    },
    'evidence': [
      'Harga berada di atas EMA 20 dan EMA 50 (struktur uptrend).',
      'RSI(14) di level sehat (58.4).',
    ],
    'invalidation':
        'Skenario bullish melemah jika harga menutup di bawah support Rp 9,200.',
  },
  'ai_explanation': {
    'explanation': 'Tren jangka menengah masih konstruktif di atas EMA 20.',
  },
};

TradingPlanModel _sampleTradingPlan() => TradingPlanModel.fromJson({
  'symbol': 'BBCA',
  'horizon': 'H5',
  'timeframe': '1d',
  'source': 'yfinance',
  'data_status': 'DELAYED',
  'atr_pct': 1.8,
  'trend': {'direction': 'BULLISH'},
  'setup': {
    'bias': 'BULLISH',
    'type': 'SUPPORT_BOUNCE',
    'status': 'SETUP_AVAILABLE',
    'risk_class': 'RENDAH',
    'reward_risk': 2.2,
    'min_reward_risk': 1.5,
    'attractive': true,
    'entry_zone': {'low': 9500, 'high': 9650},
    'stop_loss': {'price': 9200, 'distance_pct': 3.5, 'basis': 'Support swing'},
    'take_profits': [
      {'label': 'TP1', 'price': 9900, 'reward_risk': 1.5, 'basis': 'Resistance'},
    ],
    'confirmation': ['Volume di atas rata-rata 20 hari'],
    'confirmation_met': true,
    'invalidation': 'Tutup di bawah Rp 9.200',
  },
  'supports': [
    {'label': 'S1', 'low': 9180, 'high': 9220, 'touches': 3},
  ],
  'resistances': [
    {'label': 'R1', 'low': 9880, 'high': 9920, 'touches': 2},
  ],
  'evidence': ['Struktur higher low terjaga'],
});

Map<String, dynamic> _sampleNews() => {
  'source': 'gdelt',
  'data_status': 'DELAYED',
  'symbol': 'BBCA',
  'total': 1,
  'articles': [
    {
      'headline': 'BBCA Catat Pertumbuhan Kredit Solid Kuartal Ini',
      'publisher': 'kontan.co.id',
      'url': 'https://investasi.kontan.co.id/news/bbca-kredit-solid',
      'published_at': '20260410T083000Z',
      'category': 'Berita Emiten',
    },
  ],
};

Map<String, dynamic> _sampleDisclosures() => {
  'source': 'idx_disclosure_feed',
  'data_status': 'UNAVAILABLE',
  'symbol': 'BBCA',
  'total': 0,
  'items': [],
  'note':
      'Feed resmi Keterbukaan Informasi BEI/IDX belum terkonfigurasi di server.',
};

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets(
    'StockDetailPage renders 5 tabs and switches between Overview, AI, Fundamental, Teknikal, and Berita cleanly',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            stockInfoProvider(
              'BBCA',
            ).overrideWith((ref) async => _sampleStockInfo()),
            stockOhlcvProvider(
              (symbol: 'BBCA', range: ChartRange.m3),
            ).overrideWith((ref) async => _sampleOhlcv()),
            stockAnalysisProvider(
              'BBCA',
            ).overrideWith((ref) async => _sampleAnalysis()),
            tradingPlanProvider(
              (symbol: 'BBCA', horizon: 'H5'),
            ).overrideWith((ref) async => _sampleTradingPlan()),
            stockNewsProvider(
              'BBCA',
            ).overrideWith((ref) async => _sampleNews()),
            stockDisclosuresProvider(
              'BBCA',
            ).overrideWith((ref) async => _sampleDisclosures()),
            watchlistItemsProvider.overrideWith(
              (ref) async => const [
                WatchlistStock(symbol: 'BBCA', name: 'Bank Central Asia Tbk'),
              ],
            ),
            stocksProvider.overrideWith((ref) async => const []),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StockDetailPage(ticker: 'BBCA'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // AppBar title & Watchlist star button
      expect(find.text('Analisis Saham'), findsOneWidget);
      expect(
        find.byKey(const Key('stock_detail_watchlist_button')),
        findsOneWidget,
      );

      // Stock identity & chart header
      expect(find.text('BBCA'), findsWidgets);
      expect(find.text('Bank Central Asia Tbk'), findsWidgets);
      expect(find.text('Grafik Harga'), findsOneWidget);

      // All 5 tabs exist
      expect(find.byKey(const Key('stock_tab_0')), findsOneWidget);
      expect(find.byKey(const Key('stock_tab_1')), findsOneWidget);
      expect(find.byKey(const Key('stock_tab_2')), findsOneWidget);
      expect(find.byKey(const Key('stock_tab_3')), findsOneWidget);
      expect(find.byKey(const Key('stock_tab_4')), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
      expect(find.text('Fundamental'), findsOneWidget);
      expect(find.text('Teknikal'), findsOneWidget);
      expect(find.text('Berita'), findsOneWidget);

      Future<void> scrollTo(Finder finder, {double delta = 250}) async {
        await tester.scrollUntilVisible(
          finder,
          delta,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }

      Future<void> selectTab(int index) async {
        final tabFinder = find.byKey(Key('stock_tab_$index'));
        if (tabFinder.evaluate().isEmpty) {
          await scrollTo(tabFinder, delta: -300);
        }
        await tester.ensureVisible(tabFinder);
        await tester.tap(tabFinder);
        await tester.pumpAndSettle();
      }

      // Default Tab 0: Overview
      await scrollTo(find.text('Ringkasan Harga'));
      expect(find.text('Ringkasan Harga'), findsOneWidget);
      expect(find.text('Pembukaan (Open)'), findsOneWidget);
      await scrollTo(find.text('Informasi Perusahaan'));
      expect(find.text('Informasi Perusahaan'), findsOneWidget);

      // Switch to Tab 1: AI
      await selectTab(1);
      await scrollTo(find.text('Analisis AI'));
      expect(find.text('Analisis AI'), findsOneWidget);
      await scrollTo(find.text('Rencana Trading'));
      expect(find.text('Rencana Trading'), findsOneWidget);

      // Switch to Tab 2: Fundamental
      await selectTab(2);
      await scrollTo(find.text('Metrik Fundamental'));
      expect(find.text('Metrik Fundamental'), findsOneWidget);
      await scrollTo(find.text('Dividend Yield'));
      expect(find.text('P/E Ratio'), findsOneWidget);
      expect(find.text('21,45x'), findsOneWidget);
      expect(find.text('Dividend Yield'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);

      // Switch to Tab 3: Teknikal
      await selectTab(3);
      await scrollTo(find.text('Indikator Teknikal'));
      expect(find.text('Indikator Teknikal'), findsOneWidget);
      expect(find.text('SMA 20'), findsOneWidget);
      await scrollTo(find.text('Bollinger Upper'));
      expect(find.text('Bollinger Upper'), findsOneWidget);
      await scrollTo(find.text('Metrik Risiko'));
      expect(find.text('Metrik Risiko'), findsOneWidget);
      expect(find.text('Volatilitas/thn'), findsOneWidget);
      await scrollTo(find.text('Bukti Pola Historis'));
      expect(find.text('Bukti Pola Historis'), findsOneWidget);
      await scrollTo(find.textContaining('Peringatan sampel kecil'));
      expect(find.textContaining('Peringatan sampel kecil'), findsOneWidget);

      // Switch to Tab 4: Berita
      await selectTab(4);
      await scrollTo(find.text('Berita Terkait BBCA'));
      expect(find.text('Berita Terkait BBCA'), findsOneWidget);
      expect(
        find.text('BBCA Catat Pertumbuhan Kredit Solid Kuartal Ini'),
        findsOneWidget,
      );
      expect(find.text('Salin tautan'), findsOneWidget);
      await scrollTo(find.text('Keterbukaan Informasi'));
      expect(find.text('Keterbukaan Informasi'), findsOneWidget);
      expect(
        find.textContaining('Feed resmi Keterbukaan Informasi BEI/IDX'),
        findsOneWidget,
      );
    },
  );
}
