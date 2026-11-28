import 'package:flutter_test/flutter_test.dart';

import 'package:stocktech/features/market/data/models/stock_model.dart';

void main() {
  group('StockModel', () {
    final json = {
      'symbol': 'ADRO',
      'name': 'Alamtri Resources Indonesia Tbk.',
      'sector': 'Energi',
      'subsector': 'Minyak, Gas & Batu Bara',
      'board': 'Papan Utama',
      'listing_date': '2008-07-16',
      'shares_outstanding': 28800494200,
      'indexes': ['IDX30', 'LQ45', 'KOMPAS100'],
      'last': 2430.0,
      'change_pct': 0.0,
      'market_cap': 69985200906000.0,
    };

    test('parses valid stock JSON correctly', () {
      final stock = StockModel.fromJson(json);

      expect(stock.symbol, 'ADRO');
      expect(stock.name, 'Alamtri Resources Indonesia Tbk.');
      expect(stock.sector, 'Energi');
      expect(stock.subsector, 'Minyak, Gas & Batu Bara');
      expect(stock.board, 'Papan Utama');

      expect(stock.listingDate, DateTime(2008, 7, 16));

      expect(stock.sharesOutstanding, 28800494200);

      expect(stock.indexes, ['IDX30', 'LQ45', 'KOMPAS100']);

      expect(stock.last, 2430.0);
      expect(stock.changePct, 0.0);
      expect(stock.marketCap, 69985200906000.0);
    });

    test('converts model into domain entity', () {
      final model = StockModel.fromJson(json);
      final entity = model.toEntity();

      expect(entity.symbol, model.symbol);
      expect(entity.name, model.name);
      expect(entity.last, model.last);
      expect(entity.indexes, model.indexes);
    });

    test('handles missing optional fields', () {
      final model = StockModel.fromJson({
        'symbol': 'TEST',
        'name': 'Test Company',
      });

      expect(model.symbol, 'TEST');
      expect(model.sector, isNull);
      expect(model.last, isNull);
      expect(model.changePct, isNull);
      expect(model.indexes, isEmpty);
    });

    test('rejects missing stock symbol', () {
      expect(
        () => StockModel.fromJson({'name': 'Test Company'}),
        throwsFormatException,
      );
    });
  });
}
