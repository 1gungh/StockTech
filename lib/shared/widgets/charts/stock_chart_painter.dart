import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../core/theme/app_colors.dart';
import 'chart_models.dart';
import 'indicators.dart';

/// CustomPainter rendering candlestick / OHLC / line / area price series,
/// technical indicator overlays, horizontal levels & zones, volume bars,
/// right-side price scale, bottom time scale, last-price marker, and crosshair.
class StockChartPainter extends CustomPainter {
  final List<OhlcvBar> bars;
  final int startIndex;
  final int endIndex; // exclusive
  final ChartType chartType;

  final List<double?>? ema20;
  final List<double?>? ema50;
  final List<double?>? sma20;
  final BollingerBandsResult? bollinger;

  final List<ChartLevel> levels;
  final List<ChartZone> zones;

  final int? crosshairIndex;
  final double? crosshairY;
  final bool isIntraday;

  static const double rightAxisWidth = 66.0;
  static const double bottomAxisHeight = 22.0;
  static const double panelGap = 8.0;
  static const double topPadding = 10.0;
  static const double leftPadding = 4.0;

  static const Color ema20Color = Color(0xFF38BDF8); // Sky blue
  static const Color ema50Color = Color(0xFFF59E0B); // Amber
  static const Color sma20Color = Color(0xFFC084FC); // Purple
  static const Color bbLineColor = Color(0xFF64748B); // Slate

  static const List<String> _idMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static final NumberFormat _priceIntFormatter = NumberFormat.decimalPattern(
    'id_ID',
  );

  StockChartPainter({
    required this.bars,
    required this.startIndex,
    required this.endIndex,
    required this.chartType,
    this.ema20,
    this.ema50,
    this.sma20,
    this.bollinger,
    this.levels = const [],
    this.zones = const [],
    this.crosshairIndex,
    this.crosshairY,
    this.isIntraday = false,
  });

  /// Compute the plot width available for candles given total canvas [width].
  static double plotWidthFor(double width) =>
      math.max(1.0, width - rightAxisWidth - leftPadding);

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || endIndex <= startIndex || size.width <= rightAxisWidth) {
      return;
    }

    final safeStart = startIndex.clamp(0, bars.length - 1);
    final safeEnd = endIndex.clamp(safeStart + 1, bars.length);
    final visibleCount = safeEnd - safeStart;

    final plotLeft = leftPadding;
    final plotRight = size.width - rightAxisWidth;
    final plotWidth = math.max(1.0, plotRight - plotLeft);

    final usableHeight = math.max(
      1.0,
      size.height - bottomAxisHeight - topPadding,
    );
    final priceHeight = usableHeight * 0.76;
    final volumeTop = topPadding + priceHeight + panelGap;
    final volumeHeight = math.max(
      1.0,
      usableHeight - priceHeight - panelGap,
    );

    final priceRect = Rect.fromLTWH(plotLeft, topPadding, plotWidth, priceHeight);
    final volumeRect = Rect.fromLTWH(plotLeft, volumeTop, plotWidth, volumeHeight);

    // 1. Compute visible price and volume bounds
    double minPrice = double.infinity;
    double maxPrice = double.negativeInfinity;
    double maxVolume = 0;

    for (int i = safeStart; i < safeEnd; i++) {
      final b = bars[i];
      if (b.low < minPrice) minPrice = b.low;
      if (b.high > maxPrice) maxPrice = b.high;
      if (b.volume > maxVolume) maxVolume = b.volume;

      _includeOptional(ema20, i, (v) {
        if (v < minPrice) minPrice = v;
        if (v > maxPrice) maxPrice = v;
      });
      _includeOptional(ema50, i, (v) {
        if (v < minPrice) minPrice = v;
        if (v > maxPrice) maxPrice = v;
      });
      _includeOptional(sma20, i, (v) {
        if (v < minPrice) minPrice = v;
        if (v > maxPrice) maxPrice = v;
      });
      if (bollinger != null) {
        _includeOptional(bollinger!.upper, i, (v) {
          if (v > maxPrice) maxPrice = v;
        });
        _includeOptional(bollinger!.lower, i, (v) {
          if (v < minPrice) minPrice = v;
        });
      }
    }

    // Include nearby trading-plan levels/zones within 35% of visible range
    final baseMid = (minPrice + maxPrice) / 2;
    final maxAllowance = baseMid * 0.35;
    for (final level in levels) {
      if ((level.price - baseMid).abs() <= maxAllowance) {
        if (level.price < minPrice) minPrice = level.price;
        if (level.price > maxPrice) maxPrice = level.price;
      }
    }
    for (final zone in zones) {
      if ((zone.low - baseMid).abs() <= maxAllowance &&
          (zone.high - baseMid).abs() <= maxAllowance) {
        if (zone.low < minPrice) minPrice = zone.low;
        if (zone.high > maxPrice) maxPrice = zone.high;
      }
    }

    final rawSpread = maxPrice - minPrice;
    final padding = rawSpread == 0
        ? math.max(maxPrice.abs() * 0.02, 1.0)
        : rawSpread * 0.08;
    minPrice -= padding;
    maxPrice += padding;
    final priceRange = math.max(maxPrice - minPrice, 1e-6);

    double priceToY(double price) {
      final norm = (price - minPrice) / priceRange;
      return priceRect.bottom - norm * priceRect.height;
    }

    final stepX = plotWidth / visibleCount;
    double indexToX(int index) {
      return priceRect.left + (index - safeStart + 0.5) * stepX;
    }

    // 2. Grid lines & right price scale
    _drawGridAndPriceAxis(
      canvas,
      size,
      priceRect,
      volumeRect,
      minPrice,
      maxPrice,
      priceToY,
    );

    // 3. Draw clipped price area content
    canvas.save();
    canvas.clipRect(priceRect);

    // 3a. Trading Plan Zones
    _drawZones(canvas, priceRect, priceToY);

    // 3b. Bollinger Bands shaded region & lines
    if (bollinger != null) {
      _drawBollinger(
        canvas,
        bollinger!,
        safeStart,
        safeEnd,
        indexToX,
        priceToY,
      );
    }

    // 3c. Price series
    switch (chartType) {
      case ChartType.candlestick:
        _drawCandlesticks(
          canvas,
          safeStart,
          safeEnd,
          stepX,
          indexToX,
          priceToY,
        );
        break;
      case ChartType.ohlc:
        _drawOhlcBars(
          canvas,
          safeStart,
          safeEnd,
          stepX,
          indexToX,
          priceToY,
        );
        break;
      case ChartType.line:
        _drawLineOrArea(
          canvas,
          priceRect,
          safeStart,
          safeEnd,
          indexToX,
          priceToY,
          filled: false,
        );
        break;
      case ChartType.area:
        _drawLineOrArea(
          canvas,
          priceRect,
          safeStart,
          safeEnd,
          indexToX,
          priceToY,
          filled: true,
        );
        break;
    }

    // 3d. Moving average overlays
    if (sma20 != null) {
      _drawOverlayLine(
        canvas,
        sma20!,
        safeStart,
        safeEnd,
        indexToX,
        priceToY,
        sma20Color,
      );
    }
    if (ema20 != null) {
      _drawOverlayLine(
        canvas,
        ema20!,
        safeStart,
        safeEnd,
        indexToX,
        priceToY,
        ema20Color,
      );
    }
    if (ema50 != null) {
      _drawOverlayLine(
        canvas,
        ema50!,
        safeStart,
        safeEnd,
        indexToX,
        priceToY,
        ema50Color,
      );
    }

    // 3e. Horizontal Trading Plan Levels (lines inside plot)
    _drawLevelLines(canvas, priceRect, priceToY);

    // 3f. Last-price horizontal dashed marker line
    final lastBar = bars.last;
    final lastY = priceToY(lastBar.close);
    if (lastY >= priceRect.top && lastY <= priceRect.bottom) {
      final lastColor = lastBar.isBullish
          ? AppColors.positive
          : AppColors.negative;
      _drawDashedLine(
        canvas,
        Offset(priceRect.left, lastY),
        Offset(priceRect.right, lastY),
        Paint()
          ..color = lastColor.withValues(alpha: 0.75)
          ..strokeWidth = 1.0,
        dashWidth: 4,
        dashSpace: 3,
      );
    }

    canvas.restore();

    // 4. Right-edge labels for zones, levels, and last price
    _drawZoneLabels(canvas, size, priceRect, priceToY);
    _drawLevelLabels(canvas, size, priceRect, priceToY);
    if (lastY >= priceRect.top && lastY <= priceRect.bottom) {
      final lastColor = lastBar.isBullish
          ? AppColors.positive
          : AppColors.negative;
      _drawAxisPill(
        canvas,
        text: _formatAxisPrice(lastBar.close),
        x: priceRect.right + 2,
        centerY: lastY,
        maxWidth: rightAxisWidth - 4,
        bgColor: lastColor,
        textColor: AppColors.background,
      );
    }

    // 5. Volume panel
    _drawVolume(
      canvas,
      volumeRect,
      safeStart,
      safeEnd,
      stepX,
      maxVolume,
      indexToX,
    );

    // 6. Bottom time scale
    _drawTimeAxis(
      canvas,
      size,
      priceRect,
      volumeRect,
      safeStart,
      safeEnd,
      indexToX,
    );

    // 7. Crosshair
    if (crosshairIndex != null &&
        crosshairIndex! >= safeStart &&
        crosshairIndex! < safeEnd) {
      _drawCrosshair(
        canvas,
        size,
        priceRect,
        volumeRect,
        crosshairIndex!,
        indexToX,
        priceToY,
      );
    }
  }

  void _includeOptional(
    List<double?>? series,
    int index,
    void Function(double) onValue,
  ) {
    if (series == null || index < 0 || index >= series.length) return;
    final val = series[index];
    if (val != null && val.isFinite) onValue(val);
  }

  void _drawGridAndPriceAxis(
    Canvas canvas,
    Size size,
    Rect priceRect,
    Rect volumeRect,
    double minPrice,
    double maxPrice,
    double Function(double) priceToY,
  ) {
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..strokeWidth = 0.7;

    const tickCount = 5;
    for (int i = 0; i < tickCount; i++) {
      final fraction = i / (tickCount - 1);
      final price = minPrice + (maxPrice - minPrice) * fraction;
      final y = priceToY(price);

      canvas.drawLine(
        Offset(priceRect.left, y),
        Offset(priceRect.right, y),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: _formatAxisPrice(price),
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rightAxisWidth - 6);

      tp.paint(
        canvas,
        Offset(priceRect.right + 5, (y - tp.height / 2).clamp(0, size.height)),
      );
    }

    // Separator between price & volume panels
    canvas.drawLine(
      Offset(priceRect.left, volumeRect.top - panelGap / 2),
      Offset(priceRect.right, volumeRect.top - panelGap / 2),
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.65)
        ..strokeWidth = 0.8,
    );

    // Right axis vertical divider
    canvas.drawLine(
      Offset(priceRect.right, priceRect.top),
      Offset(priceRect.right, volumeRect.bottom),
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.65)
        ..strokeWidth = 0.8,
    );
  }

  void _drawZones(
    Canvas canvas,
    Rect priceRect,
    double Function(double) priceToY,
  ) {
    for (final zone in zones) {
      final topY = priceToY(math.max(zone.low, zone.high));
      final bottomY = priceToY(math.min(zone.low, zone.high));
      final rect = Rect.fromLTRB(
        priceRect.left,
        topY,
        priceRect.right,
        math.max(bottomY, topY + 2.0),
      );
      canvas.drawRect(
        rect,
        Paint()..color = zone.color.withValues(alpha: 0.14),
      );
      final borderPaint = Paint()
        ..color = zone.color.withValues(alpha: 0.45)
        ..strokeWidth = 0.8;
      canvas.drawLine(
        Offset(priceRect.left, topY),
        Offset(priceRect.right, topY),
        borderPaint,
      );
      canvas.drawLine(
        Offset(priceRect.left, bottomY),
        Offset(priceRect.right, bottomY),
        borderPaint,
      );
    }
  }

  void _drawZoneLabels(
    Canvas canvas,
    Size size,
    Rect priceRect,
    double Function(double) priceToY,
  ) {
    for (final zone in zones) {
      final midY = priceToY((zone.low + zone.high) / 2);
      if (midY < priceRect.top || midY > priceRect.bottom) continue;
      _drawRightEdgeTag(
        canvas,
        text: zone.label,
        rightX: priceRect.right - 3,
        centerY: midY,
        color: zone.color,
      );
    }
  }

  void _drawLevelLines(
    Canvas canvas,
    Rect priceRect,
    double Function(double) priceToY,
  ) {
    for (final level in levels) {
      final y = priceToY(level.price);
      if (y < priceRect.top - 2 || y > priceRect.bottom + 2) continue;
      final paint = Paint()
        ..color = level.color.withValues(alpha: 0.9)
        ..strokeWidth = 1.2;

      if (level.dashed) {
        _drawDashedLine(
          canvas,
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          paint,
          dashWidth: 5,
          dashSpace: 3,
        );
      } else {
        canvas.drawLine(
          Offset(priceRect.left, y),
          Offset(priceRect.right, y),
          paint,
        );
      }
    }
  }

  void _drawLevelLabels(
    Canvas canvas,
    Size size,
    Rect priceRect,
    double Function(double) priceToY,
  ) {
    for (final level in levels) {
      final y = priceToY(level.price);
      if (y < priceRect.top || y > priceRect.bottom) continue;
      _drawRightEdgeTag(
        canvas,
        text: '${level.label} ${_formatAxisPrice(level.price)}',
        rightX: priceRect.right - 3,
        centerY: y,
        color: level.color,
      );
    }
  }

  void _drawRightEdgeTag(
    Canvas canvas, {
    required String text,
    required double rightX,
    required double centerY,
    required Color color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final padH = 4.0;
    final padV = 1.5;
    final w = tp.width + padH * 2;
    final h = tp.height + padV * 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rightX - w, centerY - h / 2, w, h),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = AppColors.background.withValues(alpha: 0.85),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
    tp.paint(canvas, Offset(rightX - w + padH, centerY - tp.height / 2));
  }

  void _drawCandlesticks(
    Canvas canvas,
    int start,
    int end,
    double stepX,
    double Function(int) indexToX,
    double Function(double) priceToY,
  ) {
    final bodyWidth = math.max(1.5, math.min(stepX * 0.68, 14.0));
    final halfW = bodyWidth / 2;

    for (int i = start; i < end; i++) {
      final bar = bars[i];
      final x = indexToX(i);
      final color = bar.isBullish ? AppColors.positive : AppColors.negative;

      final highY = priceToY(bar.high);
      final lowY = priceToY(bar.low);
      final openY = priceToY(bar.open);
      final closeY = priceToY(bar.close);

      // Wick
      canvas.drawLine(
        Offset(x, highY),
        Offset(x, lowY),
        Paint()
          ..color = color
          ..strokeWidth = math.max(1.0, math.min(1.5, stepX * 0.15)),
      );

      // Body
      final top = math.min(openY, closeY);
      final bottom = math.max(openY, closeY);
      final bodyHeight = math.max(1.2, bottom - top);

      canvas.drawRect(
        Rect.fromLTWH(x - halfW, top, bodyWidth, bodyHeight),
        Paint()..color = color,
      );
    }
  }

  void _drawOhlcBars(
    Canvas canvas,
    int start,
    int end,
    double stepX,
    double Function(int) indexToX,
    double Function(double) priceToY,
  ) {
    final tickWidth = math.max(2.0, math.min(stepX * 0.35, 7.0));
    final strokeWidth = math.max(1.2, math.min(2.0, stepX * 0.18));

    for (int i = start; i < end; i++) {
      final bar = bars[i];
      final x = indexToX(i);
      final color = bar.isBullish ? AppColors.positive : AppColors.negative;
      final paint = Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final highY = priceToY(bar.high);
      final lowY = priceToY(bar.low);
      final openY = priceToY(bar.open);
      final closeY = priceToY(bar.close);

      canvas.drawLine(Offset(x, highY), Offset(x, lowY), paint);
      canvas.drawLine(Offset(x - tickWidth, openY), Offset(x, openY), paint);
      canvas.drawLine(Offset(x, closeY), Offset(x + tickWidth, closeY), paint);
    }
  }

  void _drawLineOrArea(
    Canvas canvas,
    Rect priceRect,
    int start,
    int end,
    double Function(int) indexToX,
    double Function(double) priceToY, {
    required bool filled,
  }) {
    if (end - start < 1) return;

    final path = Path();
    for (int i = start; i < end; i++) {
      final x = indexToX(i);
      final y = priceToY(bars[i].close);
      if (i == start) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    if (filled && end - start >= 2) {
      final fillPath = Path.from(path)
        ..lineTo(indexToX(end - 1), priceRect.bottom)
        ..lineTo(indexToX(start), priceRect.bottom)
        ..close();

      canvas.drawPath(
        fillPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primaryLight.withValues(alpha: 0.32),
              AppColors.primaryLight.withValues(alpha: 0.02),
            ],
          ).createShader(priceRect),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primaryLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawOverlayLine(
    Canvas canvas,
    List<double?> series,
    int start,
    int end,
    double Function(int) indexToX,
    double Function(double) priceToY,
    Color color, {
    double strokeWidth = 1.3,
  }) {
    final path = Path();
    bool started = false;
    for (int i = start; i < end && i < series.length; i++) {
      final v = series[i];
      if (v == null || !v.isFinite) {
        started = false;
        continue;
      }
      final x = indexToX(i);
      final y = priceToY(v);
      if (!started) {
        path.moveTo(x, y);
        started = true;
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  void _drawBollinger(
    Canvas canvas,
    BollingerBandsResult bb,
    int start,
    int end,
    double Function(int) indexToX,
    double Function(double) priceToY,
  ) {
    // Shaded area between upper and lower
    final upperPoints = <Offset>[];
    final lowerPoints = <Offset>[];

    for (int i = start; i < end && i < bb.upper.length; i++) {
      final u = bb.upper[i];
      final l = bb.lower[i];
      if (u != null && l != null && u.isFinite && l.isFinite) {
        final x = indexToX(i);
        upperPoints.add(Offset(x, priceToY(u)));
        lowerPoints.add(Offset(x, priceToY(l)));
      }
    }

    if (upperPoints.length >= 2) {
      final bandPath = Path()..moveTo(upperPoints.first.dx, upperPoints.first.dy);
      for (int i = 1; i < upperPoints.length; i++) {
        bandPath.lineTo(upperPoints[i].dx, upperPoints[i].dy);
      }
      for (int i = lowerPoints.length - 1; i >= 0; i--) {
        bandPath.lineTo(lowerPoints[i].dx, lowerPoints[i].dy);
      }
      bandPath.close();

      canvas.drawPath(
        bandPath,
        Paint()..color = bbLineColor.withValues(alpha: 0.12),
      );
    }

    _drawOverlayLine(
      canvas,
      bb.upper,
      start,
      end,
      indexToX,
      priceToY,
      bbLineColor.withValues(alpha: 0.75),
      strokeWidth: 1.0,
    );
    _drawOverlayLine(
      canvas,
      bb.middle,
      start,
      end,
      indexToX,
      priceToY,
      bbLineColor.withValues(alpha: 0.55),
      strokeWidth: 0.9,
    );
    _drawOverlayLine(
      canvas,
      bb.lower,
      start,
      end,
      indexToX,
      priceToY,
      bbLineColor.withValues(alpha: 0.75),
      strokeWidth: 1.0,
    );
  }

  void _drawVolume(
    Canvas canvas,
    Rect volumeRect,
    int start,
    int end,
    double stepX,
    double maxVolume,
    double Function(int) indexToX,
  ) {
    if (maxVolume <= 0) return;

    final barWidth = math.max(1.2, math.min(stepX * 0.65, 12.0));
    final halfW = barWidth / 2;

    canvas.save();
    canvas.clipRect(volumeRect);

    for (int i = start; i < end; i++) {
      final bar = bars[i];
      if (bar.volume <= 0) continue;
      final h = (bar.volume / maxVolume) * volumeRect.height;
      final x = indexToX(i);
      final color = bar.isBullish
          ? AppColors.positive.withValues(alpha: 0.42)
          : AppColors.negative.withValues(alpha: 0.42);

      canvas.drawRect(
        Rect.fromLTWH(x - halfW, volumeRect.bottom - h, barWidth, h),
        Paint()..color = color,
      );
    }

    canvas.restore();

    // Small "VOL" label on right axis aligned with volume panel
    final tp = TextPainter(
      text: const TextSpan(
        text: 'VOL',
        style: TextStyle(
          color: AppColors.textMuted,
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(volumeRect.right + 5, volumeRect.top + 2));
  }

  void _drawTimeAxis(
    Canvas canvas,
    Size size,
    Rect priceRect,
    Rect volumeRect,
    int start,
    int end,
    double Function(int) indexToX,
  ) {
    final visibleCount = end - start;
    if (visibleCount <= 0) return;

    final labelCount = math.min(5, visibleCount);
    final y = volumeRect.bottom + 4;

    for (int k = 0; k < labelCount; k++) {
      final idx = labelCount == 1
          ? start
          : start + ((visibleCount - 1) * k / (labelCount - 1)).round();
      if (idx < start || idx >= end) continue;

      final x = indexToX(idx);
      final label = _formatTimeLabel(bars[idx].timestamp);

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final dx = (x - tp.width / 2)
          .clamp(
            priceRect.left,
            math.max(priceRect.left, priceRect.right - tp.width),
          )
          .toDouble();
      tp.paint(canvas, Offset(dx, y));
    }
  }

  void _drawCrosshair(
    Canvas canvas,
    Size size,
    Rect priceRect,
    Rect volumeRect,
    int index,
    double Function(int) indexToX,
    double Function(double) priceToY,
  ) {
    final bar = bars[index];
    final x = indexToX(index);
    final y = priceToY(bar.close).clamp(priceRect.top, priceRect.bottom);

    final linePaint = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.75)
      ..strokeWidth = 0.9;

    // Vertical line through price and volume panels
    _drawDashedLine(
      canvas,
      Offset(x, priceRect.top),
      Offset(x, volumeRect.bottom),
      linePaint,
      dashWidth: 3,
      dashSpace: 3,
    );

    // Horizontal line at selected candle's close
    _drawDashedLine(
      canvas,
      Offset(priceRect.left, y),
      Offset(priceRect.right, y),
      linePaint,
      dashWidth: 3,
      dashSpace: 3,
    );

    // Highlight dot
    canvas.drawCircle(
      Offset(x, y),
      3.5,
      Paint()..color = AppColors.primaryLight,
    );

    // Price pill on right axis
    _drawAxisPill(
      canvas,
      text: _formatAxisPrice(bar.close),
      x: priceRect.right + 2,
      centerY: y,
      maxWidth: rightAxisWidth - 4,
      bgColor: AppColors.surfaceElevated,
      textColor: AppColors.textPrimary,
      borderColor: AppColors.primaryLight,
    );

    // Timestamp pill on bottom axis
    final timeText = _formatTimeLabel(bar.timestamp);
    final tp = TextPainter(
      text: TextSpan(
        text: timeText,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillW = tp.width + 10;
    final pillH = tp.height + 4;
    final pillX = (x - pillW / 2)
        .clamp(
          priceRect.left,
          math.max(priceRect.left, priceRect.right - pillW),
        )
        .toDouble();
    final pillY = volumeRect.bottom + 2;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pillX, pillY, pillW, pillH),
      const Radius.circular(4),
    );
    canvas.drawRRect(rrect, Paint()..color = AppColors.surfaceElevated);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = AppColors.primaryLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    tp.paint(canvas, Offset(pillX + 5, pillY + 2));
  }

  void _drawAxisPill(
    Canvas canvas, {
    required String text,
    required double x,
    required double centerY,
    required double maxWidth,
    required Color bgColor,
    required Color textColor,
    Color? borderColor,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: textColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth - 6);

    final h = tp.height + 5;
    final w = math.min(maxWidth, tp.width + 8);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, centerY - h / 2, w, h),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, Paint()..color = bgColor);
    if (borderColor != null) {
      canvas.drawRRect(
        rect,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    tp.paint(canvas, Offset(x + 4, centerY - tp.height / 2));
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashWidth = 4,
    double dashSpace = 3,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance <= 0) return;

    final ux = dx / distance;
    final uy = dy / distance;
    double progress = 0;
    while (progress < distance) {
      final segEnd = math.min(progress + dashWidth, distance);
      canvas.drawLine(
        Offset(start.dx + ux * progress, start.dy + uy * progress),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      progress += dashWidth + dashSpace;
    }
  }

  String _formatAxisPrice(double value) {
    if (value.abs() >= 100) {
      return _priceIntFormatter.format(value.round());
    }
    return value.toStringAsFixed(2);
  }

  String _formatTimeLabel(DateTime dt) {
    final local = dt.toLocal();
    if (isIntraday) {
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final month = _idMonths[(local.month - 1).clamp(0, 11)];
    if (bars.isNotEmpty) {
      final spanDays =
          bars.last.timestamp.difference(bars.first.timestamp).inDays.abs();
      if (spanDays > 500) {
        final yy = (local.year % 100).toString().padLeft(2, '0');
        return '$month $yy';
      }
    }
    return '${local.day} $month';
  }

  @override
  bool shouldRepaint(covariant StockChartPainter oldDelegate) {
    return oldDelegate.bars != bars ||
        oldDelegate.startIndex != startIndex ||
        oldDelegate.endIndex != endIndex ||
        oldDelegate.chartType != chartType ||
        oldDelegate.ema20 != ema20 ||
        oldDelegate.ema50 != ema50 ||
        oldDelegate.sma20 != sma20 ||
        oldDelegate.bollinger != bollinger ||
        oldDelegate.levels != levels ||
        oldDelegate.zones != zones ||
        oldDelegate.crosshairIndex != crosshairIndex ||
        oldDelegate.crosshairY != crosshairY ||
        oldDelegate.isIntraday != isIntraday;
  }
}
