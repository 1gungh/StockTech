import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import 'chart_models.dart';
import 'indicators.dart';
import 'stock_chart_painter.dart';

/// Interactive financial chart widget supporting Candlestick, OHLC, Line, and Area
/// views, client-side EMA/SMA/Bollinger overlays, horizontal Trading Plan levels &
/// zones, volume panel, pan/pinch-zoom, crosshair tooltip, double-tap reset, and
/// landscape-friendly fullscreen mode.
class StockChart extends StatefulWidget {
  final List<OhlcvBar> bars;
  final ChartType initialChartType;
  final List<ChartLevel> levels;
  final List<ChartZone> zones;
  final String? symbol;
  final bool isIntraday;
  final bool showToolbar;
  final bool isFullscreen;
  final double chartHeight;
  final VoidCallback? onFullscreenTap;

  const StockChart({
    super.key,
    required this.bars,
    this.initialChartType = ChartType.candlestick,
    this.levels = const [],
    this.zones = const [],
    this.symbol,
    this.isIntraday = false,
    this.showToolbar = true,
    this.isFullscreen = false,
    this.chartHeight = 290,
    this.onFullscreenTap,
  });

  @override
  State<StockChart> createState() => _StockChartState();
}

class _StockChartState extends State<StockChart> {
  static const int _minVisibleBars = 12;
  static const int _defaultVisibleBars = 65;

  static final NumberFormat _priceFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final NumberFormat _pctFormatter = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 2,
  );
  static final NumberFormat _compactVolFormatter = NumberFormat.compact(
    locale: 'id_ID',
  );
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

  late ChartType _chartType;
  bool _showEma20 = false;
  bool _showEma50 = false;
  bool _showSma20 = false;
  bool _showBollinger = false;

  // Viewport in bar indices: [start, end)
  double _visibleCount = _defaultVisibleBars.toDouble();
  double _endIndexDouble = 0;

  // Gesture tracking
  double _scaleStartVisibleCount = _defaultVisibleBars.toDouble();
  double _scaleStartEndIndex = 0;
  double _scaleStartFocalX = 0;

  // Crosshair state
  int? _crosshairIndex;
  double? _crosshairY;

  // Cached indicator series for current bars
  List<double?>? _ema20Cache;
  List<double?>? _ema50Cache;
  List<double?>? _sma20Cache;
  BollingerBandsResult? _bbCache;

  @override
  void initState() {
    super.initState();
    _chartType = widget.initialChartType;
    _resetViewport();
    _recomputeIndicators();
  }

  @override
  void didUpdateWidget(covariant StockChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bars != widget.bars) {
      _resetViewport();
      _recomputeIndicators();
    }
  }

  void _resetViewport() {
    final len = widget.bars.length;
    if (len == 0) {
      _visibleCount = 0;
      _endIndexDouble = 0;
      _crosshairIndex = null;
      _crosshairY = null;
      return;
    }
    _visibleCount = math.min(len, _defaultVisibleBars).toDouble();
    _endIndexDouble = len.toDouble();
    _crosshairIndex = null;
    _crosshairY = null;
  }

  void _recomputeIndicators() {
    if (widget.bars.isEmpty) {
      _ema20Cache = null;
      _ema50Cache = null;
      _sma20Cache = null;
      _bbCache = null;
      return;
    }
    final closes = widget.bars.map((b) => b.close).toList(growable: false);
    _ema20Cache = computeEma(closes, 20);
    _ema50Cache = computeEma(closes, 50);
    _sma20Cache = computeSma(closes, 20);
    _bbCache = computeBollingerBands(closes, 20, 2.0);
  }

  int get _effectiveEndIndex {
    if (widget.bars.isEmpty) return 0;
    return _endIndexDouble.round().clamp(1, widget.bars.length);
  }

  int get _effectiveStartIndex {
    if (widget.bars.isEmpty) return 0;
    final count = _visibleCount
        .round()
        .clamp(math.min(_minVisibleBars, widget.bars.length), widget.bars.length)
        .toInt();
    return (_effectiveEndIndex - count)
        .clamp(0, widget.bars.length - 1)
        .toInt();
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _scaleStartVisibleCount = _visibleCount;
    _scaleStartEndIndex = _endIndexDouble;
    _scaleStartFocalX = details.localFocalPoint.dx;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details, double canvasWidth) {
    if (widget.bars.isEmpty) return;

    final plotWidth = StockChartPainter.plotWidthFor(canvasWidth);
    final totalBars = widget.bars.length.toDouble();
    final minBars = math.min(_minVisibleBars, widget.bars.length).toDouble();

    setState(() {
      if ((details.scale - 1.0).abs() > 0.01) {
        // Pinch zoom around focal point
        final newVisible = (_scaleStartVisibleCount / details.scale).clamp(
          minBars,
          totalBars,
        );
        final focalFraction = ((details.localFocalPoint.dx -
                    StockChartPainter.leftPadding) /
                plotWidth)
            .clamp(0.0, 1.0);
        final oldStart = _scaleStartEndIndex - _scaleStartVisibleCount;
        final anchorIndex = oldStart + focalFraction * _scaleStartVisibleCount;
        final newEnd = (anchorIndex + (1.0 - focalFraction) * newVisible).clamp(
          newVisible,
          totalBars,
        );
        _visibleCount = newVisible;
        _endIndexDouble = newEnd;
      } else {
        // Horizontal pan
        final dx = details.localFocalPoint.dx - _scaleStartFocalX;
        final barsPerPixel = _scaleStartVisibleCount / plotWidth;
        final shiftedEnd = (_scaleStartEndIndex - dx * barsPerPixel).clamp(
          _visibleCount,
          totalBars,
        );
        _endIndexDouble = shiftedEnd;
      }
      _crosshairIndex = null;
      _crosshairY = null;
    });
  }

  void _updateCrosshair(Offset localPosition, double canvasWidth) {
    if (widget.bars.isEmpty) return;
    final start = _effectiveStartIndex;
    final end = _effectiveEndIndex;
    final visible = end - start;
    if (visible <= 0) return;

    final plotWidth = StockChartPainter.plotWidthFor(canvasWidth);
    final relX = (localPosition.dx - StockChartPainter.leftPadding).clamp(
      0.0,
      plotWidth,
    );
    final offsetIdx = ((relX / plotWidth) * visible).floor().clamp(
      0,
      visible - 1,
    );

    setState(() {
      _crosshairIndex = start + offsetIdx;
      _crosshairY = localPosition.dy;
    });
  }

  void _openFullscreen() {
    if (widget.onFullscreenTap != null) {
      widget.onFullscreenTap!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => StockChartFullscreenPage(
          symbol: widget.symbol,
          bars: widget.bars,
          initialChartType: _chartType,
          levels: widget.levels,
          zones: widget.zones,
          isIntraday: widget.isIntraday,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bars.isEmpty) {
      return SizedBox(
        height: widget.chartHeight,
        child: Center(
          child: Text(
            'Data grafik belum tersedia.',
            style: AppTypography.bodySmall,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, outerConstraints) {
        final hasBoundedHeight = outerConstraints.hasBoundedHeight;

        final canvasWidget = LayoutBuilder(
          builder: (context, canvasConstraints) {
            final width = canvasConstraints.maxWidth;
            final start = _effectiveStartIndex;
            final end = _effectiveEndIndex;
            final selectedBar = _crosshairIndex != null &&
                    _crosshairIndex! >= 0 &&
                    _crosshairIndex! < widget.bars.length
                ? widget.bars[_crosshairIndex!]
                : null;
            final prevBar = _crosshairIndex != null && _crosshairIndex! > 0
                ? widget.bars[_crosshairIndex! - 1]
                : null;
            final crosshairOnLeft = _crosshairIndex != null &&
                (_crosshairIndex! - start) < ((end - start) / 2);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: _handleScaleStart,
              onScaleUpdate: (d) => _handleScaleUpdate(d, width),
              onLongPressStart: (d) => _updateCrosshair(d.localPosition, width),
              onLongPressMoveUpdate: (d) =>
                  _updateCrosshair(d.localPosition, width),
              onTapUp: (d) {
                if (_crosshairIndex != null) {
                  setState(() {
                    _crosshairIndex = null;
                    _crosshairY = null;
                  });
                } else {
                  _updateCrosshair(d.localPosition, width);
                }
              },
              onDoubleTap: () => setState(_resetViewport),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: StockChartPainter(
                        bars: widget.bars,
                        startIndex: start,
                        endIndex: end,
                        chartType: _chartType,
                        ema20: _showEma20 ? _ema20Cache : null,
                        ema50: _showEma50 ? _ema50Cache : null,
                        sma20: _showSma20 ? _sma20Cache : null,
                        bollinger: _showBollinger ? _bbCache : null,
                        levels: widget.levels,
                        zones: widget.zones,
                        crosshairIndex: _crosshairIndex,
                        crosshairY: _crosshairY,
                        isIntraday: widget.isIntraday,
                      ),
                    ),
                  ),
                  if (selectedBar != null)
                    Positioned(
                      top: 6,
                      left: crosshairOnLeft ? null : 8,
                      right: crosshairOnLeft
                          ? StockChartPainter.rightAxisWidth + 8
                          : null,
                      child: _CrosshairTooltip(
                        bar: selectedBar,
                        previousBar: prevBar,
                        isIntraday: widget.isIntraday,
                      ),
                    ),
                ],
              ),
            );
          },
        );

        return Column(
          mainAxisSize: hasBoundedHeight ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showToolbar) ...[
              _buildToolbar(),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (hasBoundedHeight)
              Expanded(child: canvasWidget)
            else
              SizedBox(height: widget.chartHeight, child: canvasWidget),
          ],
        );
      },
    );
  }

  Widget _buildToolbar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Chart type selector + fullscreen button
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final type in ChartType.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _ToolbarChip(
                          label: type.label,
                          selected: _chartType == type,
                          onTap: () => setState(() => _chartType = type),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (!widget.isFullscreen)
              InkWell(
                onTap: _openFullscreen,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.fullscreen_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        // Row 2: Technical indicator overlay chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _IndicatorChip(
                label: 'EMA 20',
                color: StockChartPainter.ema20Color,
                selected: _showEma20,
                onTap: () => setState(() => _showEma20 = !_showEma20),
              ),
              const SizedBox(width: 6),
              _IndicatorChip(
                label: 'EMA 50',
                color: StockChartPainter.ema50Color,
                selected: _showEma50,
                onTap: () => setState(() => _showEma50 = !_showEma50),
              ),
              const SizedBox(width: 6),
              _IndicatorChip(
                label: 'SMA 20',
                color: StockChartPainter.sma20Color,
                selected: _showSma20,
                onTap: () => setState(() => _showSma20 = !_showSma20),
              ),
              const SizedBox(width: 6),
              _IndicatorChip(
                label: 'BB(20,2)',
                color: StockChartPainter.bbLineColor,
                selected: _showBollinger,
                onTap: () => setState(() => _showBollinger = !_showBollinger),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToolbarChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.label.copyWith(
            color: selected ? AppColors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _IndicatorChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _IndicatorChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.inputBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.label.copyWith(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrosshairTooltip extends StatelessWidget {
  final OhlcvBar bar;
  final OhlcvBar? previousBar;
  final bool isIntraday;

  const _CrosshairTooltip({
    required this.bar,
    required this.previousBar,
    required this.isIntraday,
  });

  @override
  Widget build(BuildContext context) {
    final baseClose = previousBar?.close ?? bar.open;
    final change = bar.close - baseClose;
    final changePct = baseClose != 0 ? (change / baseClose) * 100 : 0.0;
    final isUp = change >= 0;
    final changeColor = isUp ? AppColors.positive : AppColors.negative;
    final sign = change > 0 ? '+' : '';

    final local = bar.timestamp.toLocal();
    final month = _StockChartState._idMonths[(local.month - 1).clamp(0, 11)];
    final timeStr = isIntraday
        ? '${local.day} $month ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}'
        : '${local.day} $month ${local.year}';

    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.borderHighlight.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              timeStr,
              style: AppTypography.label.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            _row('O', _StockChartState._priceFormatter.format(bar.open)),
            _row('H', _StockChartState._priceFormatter.format(bar.high)),
            _row('L', _StockChartState._priceFormatter.format(bar.low)),
            _row('C', _StockChartState._priceFormatter.format(bar.close)),
            _row(
              'Chg',
              '$sign${_StockChartState._pctFormatter.format(changePct)}%',
              valueColor: changeColor,
            ),
            _row('Vol', _StockChartState._compactVolFormatter.format(bar.volume)),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 26,
            child: Text(k, style: AppTypography.caption.copyWith(fontSize: 10)),
          ),
          Text(
            v,
            style: AppTypography.label.copyWith(
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Landscape-friendly fullscreen route for [StockChart].
class StockChartFullscreenPage extends StatefulWidget {
  final String? symbol;
  final List<OhlcvBar> bars;
  final ChartType initialChartType;
  final List<ChartLevel> levels;
  final List<ChartZone> zones;
  final bool isIntraday;

  const StockChartFullscreenPage({
    super.key,
    required this.symbol,
    required this.bars,
    required this.initialChartType,
    required this.levels,
    required this.zones,
    required this.isIntraday,
  });

  @override
  State<StockChartFullscreenPage> createState() =>
      _StockChartFullscreenPageState();
}

class _StockChartFullscreenPageState extends State<StockChartFullscreenPage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(
          widget.symbol != null
              ? 'Grafik ${widget.symbol}'
              : 'Grafik Layar Penuh',
          style: AppTypography.heading3,
        ),
        actions: [
          IconButton(
            tooltip: 'Tutup layar penuh',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.fullscreen_exit_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: StockChart(
            bars: widget.bars,
            initialChartType: widget.initialChartType,
            levels: widget.levels,
            zones: widget.zones,
            symbol: widget.symbol,
            isIntraday: widget.isIntraday,
            isFullscreen: true,
          ),
        ),
      ),
    );
  }
}
