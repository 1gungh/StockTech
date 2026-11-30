import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:stocktech/core/theme/app_theme.dart';
import 'package:stocktech/features/home/presentation/pages/home_page.dart';
import 'package:stocktech/features/home/presentation/widgets/market_news_section.dart';
import 'package:stocktech/features/market/presentation/providers/market_providers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('Home renders on a phone-sized viewport', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketSummaryProvider.overrideWith(
            (ref) async => {
              'last': 7000,
              'change_pct': 0.5,
              'chart_points': [
                {'timestamp': '2026-11-28T00:00:00+07:00', 'close': 6950},
                {'timestamp': '2026-11-29T00:00:00+07:00', 'close': 7000},
              ],
              'metadata': {'source': 'test', 'freshness': 'fresh'},
            },
          ),
          marketSentimentProvider.overrideWith(
            (ref) async => {
              'classification': 'Bullish',
              'score': 65,
              'explanation': 'Sentimen pasar positif.',
              'evidence': ['IHSG menguat.'],
              'breadth_sample_count': 10,
              'tracked_universe_advancers': 7,
              'tracked_universe_decliners': 3,
              'timestamp': '2026-11-29T13:00:00+07:00',
              'source': 'test',
              'ai_narrative_available': true,
            },
          ),
          marketMoversProvider('gainers').overrideWith(
            (ref) async => {
              'items': [
                {
                  'symbol': 'BBCA',
                  'name': 'Bank Central Asia',
                  'last': 9000,
                  'change_pct': 1.2,
                  'sparkline': [8900, 9000],
                },
              ],
              'metadata': {
                'source': 'test',
                'freshness': 'fresh',
                'retrieved_at': '2026-11-29T13:00:00+07:00',
              },
            },
          ),
          latestMarketNewsProvider.overrideWith(
            (ref) async => {'articles': const <Map<String, dynamic>>[]},
          ),
        ],
        child: MaterialApp(theme: AppTheme.darkTheme, home: const HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Top Movers'), findsOneWidget);
    expect(find.text('BBCA'), findsOneWidget);
  });
}
