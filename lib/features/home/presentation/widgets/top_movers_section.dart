import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';

class TopMoversSection extends ConsumerStatefulWidget {
  const TopMoversSection({super.key});

  @override
  ConsumerState<TopMoversSection> createState() => _TopMoversSectionState();
}

class _TopMoversSectionState extends ConsumerState<TopMoversSection> {
  static const _categories = [
    ('Gainers', 'gainers'),
    ('Losers', 'losers'),
    ('Volume', 'volume'),
  ];

  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final _percent = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 2,
  );

  String _category = 'gainers';

  @override
  Widget build(BuildContext context) {
    final movers = ref.watch(marketMoversProvider(_category));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.bar_chart_rounded,
              color: AppColors.primaryLight,
              size: 25,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Top Movers', style: AppTypography.heading2)),
            TextButton(
              onPressed: () => context.go(AppRoutes.market),
              child: const Row(
                children: [
                  Text('Lihat semua'),
                  Icon(Icons.chevron_right_rounded, size: 19),
                ],
              ),
            ),
          ],
        ),
        Text(
          'Perubahan harga saham BEI yang dipantau StockTech.',
          style: AppTypography.caption,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final (label, category) in _categories)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: _buildTab(label, category),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        movers.when(
          loading: () => const SizedBox(
            height: 110,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _buildMessage(
            'Data pergerakan saham belum tersedia.',
            onRetry: () => ref.invalidate(marketMoversProvider(_category)),
          ),
          data: (response) {
            final rawItems = response['items'];
            final items = rawItems is List
                ? rawItems.whereType<Map>().toList(growable: false)
                : const <Map>[];
            if (items.isEmpty) return _buildMessage('Belum ada data movers.');

            final metadata = response['metadata'];
            final isStale = metadata is Map && metadata['freshness'] == 'stale';
            final source = metadata is Map
                ? metadata['source']?.toString()
                : null;
            final retrievedAt = metadata is Map
                ? DateTime.tryParse(metadata['retrieved_at']?.toString() ?? '')
                : null;
            return Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  for (var index = 0; index < items.length; index++) ...[
                    _buildMover(items[index]),
                    if (index < items.length - 1)
                      const Divider(
                        height: 1,
                        indent: AppSpacing.md,
                        endIndent: AppSpacing.md,
                      ),
                  ],
                  if (isStale)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: Text(
                        'Data yang ditampilkan berasal dari cache lama.',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  if (source != null || retrievedAt != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          [
                            ?source,
                            if (retrievedAt != null)
                              DateFormat(
                                'd MMM yyyy, HH:mm',
                                'id_ID',
                              ).format(retrievedAt.toLocal()),
                          ].join(' • '),
                          style: AppTypography.caption.copyWith(fontSize: 9),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTab(String label, String category) {
    final selected = _category == category;
    return InkWell(
      onTap: () => setState(() => _category = category),
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.primaryLight, AppColors.primary],
                )
              : null,
          color: selected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.white : AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildMover(Map item) {
    final symbol = item['symbol']?.toString() ?? '';
    final name = item['name']?.toString() ?? symbol;
    final price = _asDouble(item['last']);
    final change = _asDouble(item['change_pct']);
    final color = change == null
        ? AppColors.textSecondary
        : change >= 0
        ? AppColors.positive
        : AppColors.negative;
    final sparkline = item['sparkline'] is List
        ? (item['sparkline'] as List)
              .whereType<num>()
              .map((value) => value.toDouble())
              .toList(growable: false)
        : const <double>[];
    final badgeColors = [
      AppColors.primary,
      const Color(0xFF1689E8),
      const Color(0xFFD63883),
      const Color(0xFF16A886),
    ];
    final badgeColor =
        badgeColors[(symbol.hashCode & 0x7fffffff) % badgeColors.length];

    return InkWell(
      onTap: symbol.isEmpty
          ? null
          : () => context.push(AppRoutes.stock(symbol)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(
                    color: badgeColor.withValues(alpha: .3),
                    blurRadius: 12,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                symbol.length > 2 ? symbol.substring(0, 2) : symbol,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(symbol, style: AppTypography.heading3),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 34,
                child: sparkline.length > 1
                    ? _MiniSparkline(values: sparkline, color: color)
                    : const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(width: 1, height: 34, color: AppColors.border),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      price == null ? '—' : _currency.format(price),
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    change == null
                        ? '—'
                        : '${change >= 0 ? '+' : ''}${_percent.format(change)}%',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(String message, {VoidCallback? onRetry}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }

  double? _asDouble(dynamic value) => value is num ? value.toDouble() : null;
}

class _MiniSparkline extends StatelessWidget {
  final List<double> values;
  final Color color;

  const _MiniSparkline({required this.values, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _MiniSparklinePainter(values: values, color: color),
    );
  }
}

class _MiniSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  const _MiniSparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final range = high - low;
    final path = Path();

    for (var index = 0; index < values.length; index++) {
      final x = size.width * index / (values.length - 1);
      final normalized = range == 0 ? .5 : (values[index] - low) / range;
      final y = size.height - (normalized * (size.height - 4)) - 2;
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.values != values;
}
