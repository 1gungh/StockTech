import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:stocktech/shared/widgets/charts/indicators.dart';

void main() {
  group('computeSma', () {
    test('returns empty list for empty input', () {
      expect(computeSma(const [], 3), isEmpty);
    });

    test('returns all nulls when period exceeds length or is non-positive', () {
      expect(computeSma([10, 20], 5), [null, null]);
      expect(computeSma([10, 20], 0), [null, null]);
    });

    test('computes deterministic SMA values accurately', () {
      final values = [10.0, 20.0, 30.0, 40.0, 50.0];
      final sma3 = computeSma(values, 3);

      expect(sma3.length, values.length);
      expect(sma3[0], isNull);
      expect(sma3[1], isNull);
      expect(sma3[2], closeTo(20.0, 1e-9));
      expect(sma3[3], closeTo(30.0, 1e-9));
      expect(sma3[4], closeTo(40.0, 1e-9));
    });
  });

  group('computeEma', () {
    test('returns empty list for empty input', () {
      expect(computeEma(const [], 3), isEmpty);
    });

    test('computes deterministic EMA seeded by initial SMA', () {
      // period = 3 => multiplier = 2 / (3 + 1) = 0.5
      // SMA(0..2) = (10 + 20 + 30) / 3 = 20.0
      // idx 3 (40): (40 - 20) * 0.5 + 20 = 30.0
      // idx 4 (50): (50 - 30) * 0.5 + 30 = 40.0
      // idx 5 (20): (20 - 40) * 0.5 + 40 = 30.0
      final values = [10.0, 20.0, 30.0, 40.0, 50.0, 20.0];
      final ema3 = computeEma(values, 3);

      expect(ema3[0], isNull);
      expect(ema3[1], isNull);
      expect(ema3[2], closeTo(20.0, 1e-9));
      expect(ema3[3], closeTo(30.0, 1e-9));
      expect(ema3[4], closeTo(40.0, 1e-9));
      expect(ema3[5], closeTo(30.0, 1e-9));
    });
  });

  group('computeBollingerBands', () {
    test('handles empty and short inputs gracefully', () {
      final empty = computeBollingerBands(const [], 20, 2.0);
      expect(empty.upper, isEmpty);
      expect(empty.middle, isEmpty);
      expect(empty.lower, isEmpty);

      final short = computeBollingerBands([100.0, 102.0], 5, 2.0);
      expect(short.upper, [null, null]);
      expect(short.middle, [null, null]);
      expect(short.lower, [null, null]);
    });

    test('computes exact upper, middle, lower bands on deterministic data', () {
      // Window [10, 20, 30]: mean = 20, variance = ((100 + 0 + 100) / 3) = 200/3
      // stdDev = sqrt(200/3) ~= 8.16496580927726
      final values = [10.0, 20.0, 30.0, 30.0];
      final bb = computeBollingerBands(values, 3, 2.0);

      expect(bb.middle[0], isNull);
      expect(bb.middle[1], isNull);

      final expectedStd2 = math.sqrt(200.0 / 3.0);
      expect(bb.middle[2], closeTo(20.0, 1e-9));
      expect(bb.upper[2], closeTo(20.0 + 2.0 * expectedStd2, 1e-9));
      expect(bb.lower[2], closeTo(20.0 - 2.0 * expectedStd2, 1e-9));

      // Window [20, 30, 30]: mean = 80/3, variance = ((20/3)^2 + (10/3)^2 + (10/3)^2)/3 = 600/27 = 200/9
      final mean3 = 80.0 / 3.0;
      final expectedStd3 = math.sqrt(200.0 / 9.0);
      expect(bb.middle[3], closeTo(mean3, 1e-9));
      expect(bb.upper[3], closeTo(mean3 + 2.0 * expectedStd3, 1e-9));
      expect(bb.lower[3], closeTo(mean3 - 2.0 * expectedStd3, 1e-9));
    });
  });
}
