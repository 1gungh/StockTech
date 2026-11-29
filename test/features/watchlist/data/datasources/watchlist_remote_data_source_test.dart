import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/features/watchlist/data/datasources/watchlist_remote_data_source.dart';

void main() {
  group('WatchlistStock', () {
    test('parses available quote data', () {
      final stock = WatchlistStock.fromJson({
        'symbol': 'bbca',
        'name': 'Bank Central Asia',
        'sector': 'Keuangan',
        'last': 9475,
        'change_pct': 1.25,
        'sparkline': [9300, 9475],
      });

      expect(stock.symbol, 'BBCA');
      expect(stock.name, 'Bank Central Asia');
      expect(stock.last, 9475);
      expect(stock.changePct, 1.25);
      expect(stock.sparkline, [9300, 9475]);
    });

    test('preserves unavailable quote fields as unavailable', () {
      final stock = WatchlistStock.fromJson({'symbol': 'BBRI'});

      expect(stock.last, isNull);
      expect(stock.changePct, isNull);
      expect(stock.sparkline, isEmpty);
    });

    test('rejects an invalid ticker response', () {
      expect(
        () => WatchlistStock.fromJson({'name': 'Unknown'}),
        throwsFormatException,
      );
    });
  });
}
