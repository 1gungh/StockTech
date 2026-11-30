import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/core/theme/app_colors.dart';
import 'package:stocktech/shared/widgets/charts/charts.dart';

List<OhlcvBar> _buildDeterministicBars(int count) {
  final start = DateTime(2026, 1, 2);
  final bars = <OhlcvBar>[];
  double price = 9000;
  for (int i = 0; i < count; i++) {
    final delta = ((i % 7) - 3) * 25.0;
    final open = price;
    final close = (open + delta).clamp(8000.0, 11000.0);
    final high = (open > close ? open : close) + 45.0;
    final low = (open < close ? open : close) - 40.0;
    bars.add(
      OhlcvBar(
        timestamp: start.add(Duration(days: i)),
        open: open,
        high: high,
        low: low,
        close: close,
        volume: 1000000.0 + (i * 50000.0),
      ),
    );
    price = close;
  }
  return bars;
}

void main() {
  testWidgets('StockChart renders 50 deterministic bars without exceptions', (
    tester,
  ) async {
    final bars = _buildDeterministicBars(50);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: SizedBox(
            width: 400,
            height: 360,
            child: StockChart(
              bars: bars,
              symbol: 'BBCA',
              levels: const [
                ChartLevel(
                  price: 8850,
                  label: 'SL',
                  color: AppColors.chartStopLoss,
                  dashed: true,
                ),
                ChartLevel(
                  price: 9400,
                  label: 'TP1',
                  color: AppColors.chartTarget,
                  dashed: true,
                ),
              ],
              zones: const [
                ChartZone(
                  low: 8950,
                  high: 9050,
                  label: 'Entry',
                  color: AppColors.chartEntry,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(StockChart), findsOneWidget);

    // Switch chart types and toggle overlays to verify repainting stability
    await tester.tap(find.text('OHLC'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Area'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('EMA 20'));
    await tester.tap(find.text('BB(20,2)'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
