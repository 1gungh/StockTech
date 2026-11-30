import 'dart:math' as math;

/// Pure client-side technical indicator calculations for chart display overlays.
/// These are visual overlays derived solely from the displayed OHLCV bars.

/// Simple Moving Average over [period] bars.
/// Returns a list of the same length as [values], with `null` for indices
/// where fewer than [period] data points are available.
List<double?> computeSma(List<double> values, int period) {
  if (values.isEmpty) return const [];
  if (period <= 0) {
    return List<double?>.filled(values.length, null, growable: false);
  }

  final result = List<double?>.filled(values.length, null, growable: false);
  if (values.length < period) return result;

  double windowSum = 0;
  for (int i = 0; i < values.length; i++) {
    windowSum += values[i];
    if (i >= period) {
      windowSum -= values[i - period];
    }
    if (i >= period - 1) {
      result[i] = windowSum / period;
    }
  }
  return result;
}

/// Exponential Moving Average over [period] bars.
/// Seeded with the SMA of the first [period] bars, then updated using
/// multiplier `2 / (period + 1)`.
/// Returns a list of the same length as [values], with `null` for indices
/// `< period - 1`.
List<double?> computeEma(List<double> values, int period) {
  if (values.isEmpty) return const [];
  if (period <= 0) {
    return List<double?>.filled(values.length, null, growable: false);
  }

  final result = List<double?>.filled(values.length, null, growable: false);
  if (values.length < period) return result;

  double initialSum = 0;
  for (int i = 0; i < period; i++) {
    initialSum += values[i];
  }
  double ema = initialSum / period;
  result[period - 1] = ema;

  final multiplier = 2.0 / (period + 1);
  for (int i = period; i < values.length; i++) {
    ema = (values[i] - ema) * multiplier + ema;
    result[i] = ema;
  }
  return result;
}

/// Result container for Bollinger Bands (upper, middle SMA, lower).
class BollingerBandsResult {
  final List<double?> upper;
  final List<double?> middle;
  final List<double?> lower;

  const BollingerBandsResult({
    required this.upper,
    required this.middle,
    required this.lower,
  });
}

/// Bollinger Bands with SMA([period]) as the middle band and
/// `middle +/- k * stddev` (population standard deviation over the window).
BollingerBandsResult computeBollingerBands(
  List<double> values,
  int period,
  double k,
) {
  if (values.isEmpty) {
    return const BollingerBandsResult(upper: [], middle: [], lower: []);
  }
  if (period <= 0) {
    final nulls = List<double?>.filled(values.length, null, growable: false);
    return BollingerBandsResult(upper: nulls, middle: nulls, lower: nulls);
  }

  final middle = computeSma(values, period);
  final upper = List<double?>.filled(values.length, null, growable: false);
  final lower = List<double?>.filled(values.length, null, growable: false);

  if (values.length < period) {
    return BollingerBandsResult(upper: upper, middle: middle, lower: lower);
  }

  for (int i = period - 1; i < values.length; i++) {
    final mean = middle[i]!;
    double sumSq = 0;
    for (int j = i - period + 1; j <= i; j++) {
      final diff = values[j] - mean;
      sumSq += diff * diff;
    }
    final stdDev = math.sqrt(sumSq / period);
    upper[i] = mean + k * stdDev;
    lower[i] = mean - k * stdDev;
  }

  return BollingerBandsResult(upper: upper, middle: middle, lower: lower);
}
