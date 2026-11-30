import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/features/strategy_lab/domain/models/strategy_models.dart';
import 'package:stocktech/features/strategy_lab/presentation/pages/strategy_lab_page.dart';
import 'package:stocktech/features/strategy_lab/presentation/providers/strategy_lab_providers.dart';

void main() {
  Widget createTestWidget({
    StockSearchResult? initialStock,
    List<StockSearchResult> searchResults = const [],
  }) {
    return ProviderScope(
      overrides: [
        selectedStockProvider.overrideWith((ref) => initialStock),
        stockSearchResultsProvider.overrideWith(
          (ref, query) async => searchResults,
        ),
        strategyHistoryProvider.overrideWith((ref) async => const []),
        strategyTemplatesProvider.overrideWith((ref) async => const []),
      ],
      child: const MaterialApp(
        home: StrategyLabPage(),
      ),
    );
  }

  testWidgets(
    'StrategyLabPage starts with empty search, no popular tickers, and disabled run button until stock selected',
    (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Search field exists and is empty.
      final searchFinder = find.byKey(const Key('strategy_stock_search_field'));
      expect(searchFinder, findsOneWidget);
      final searchField = tester.widget<TextField>(searchFinder);
      expect(searchField.controller?.text, isEmpty);

      // No hardcoded popular tickers appear anywhere on the initial screen.
      expect(find.text('BBCA'), findsNothing);
      expect(find.text('ANTM'), findsNothing);
      expect(find.text('TLKM'), findsNothing);
      expect(find.text('BBRI'), findsNothing);
      expect(find.text('GOTO'), findsNothing);
      expect(find.text('Saham populer untuk diuji:'), findsNothing);

      // Run button is disabled while no stock is selected.
      final runBtnFinder = find.byKey(const Key('run_backtest_button'));
      await tester.ensureVisible(runBtnFinder);
      final runBtn = tester.widget<ElevatedButton>(runBtnFinder);
      expect(runBtn.onPressed, isNull);
    },
  );

  testWidgets(
    'Backtesting and Simulasi tabs show "Pilih saham terlebih dahulu" when no stock is selected',
    (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Backtesting'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham terlebih dahulu'), findsOneWidget);

      await tester.tap(find.text('Simulasi'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih saham terlebih dahulu'), findsOneWidget);
    },
  );

  testWidgets(
    'Selecting a stock enables run button and displays compact selected-stock chip',
    (tester) async {
      const sampleStock = StockSearchResult(
        symbol: 'BMRI',
        name: 'Bank Mandiri (Persero) Tbk',
        sector: 'Financials',
        board: 'Main',
        listingStatus: 'Active',
        dataAvailable: true,
      );

      await tester.pumpWidget(createTestWidget(initialStock: sampleStock));
      await tester.pumpAndSettle();

      expect(find.text('BMRI'), findsOneWidget);
      expect(find.text('Bank Mandiri (Persero) Tbk'), findsOneWidget);
      expect(
        find.byKey(const Key('clear_selected_stock_button')),
        findsOneWidget,
      );

      final runBtnFinder = find.byKey(const Key('run_backtest_button'));
      await tester.ensureVisible(runBtnFinder);
      final runBtn = tester.widget<ElevatedButton>(runBtnFinder);
      expect(runBtn.onPressed, isNotNull);
    },
  );
}
