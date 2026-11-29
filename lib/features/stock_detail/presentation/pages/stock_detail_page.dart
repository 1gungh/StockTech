import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

import '../../../market/domain/entities/stock.dart';
import '../../../market/data/models/stock_model.dart';
import '../providers/stock_detail_providers.dart';

class StockDetailPage extends ConsumerWidget {
  final String ticker;

  const StockDetailPage({super.key, required this.ticker});

  static final _priceFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final _numberFormatter = NumberFormat.decimalPattern('id_ID');

  static final _compactCurrencyFormatter = NumberFormat.compactCurrency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 2,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stockInfo = ref.watch(stockInfoProvider(ticker));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: Text('Detail Saham', style: AppTypography.heading3),
      ),
      body: stockInfo.when(
        data: (data) => _buildContent(
          context,
          ref,
          StockModel.fromJson(data).toEntity(),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _buildError(ref),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, Stock stock) {
    return RefreshIndicator(
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.refresh(stockInfoProvider(ticker).future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.md,
          AppSpacing.pageHorizontal,
          AppSpacing.xxxl,
        ),
        children: [
          _buildStockHeader(stock),

          const SizedBox(height: AppSpacing.lg),

          _buildPriceCard(stock),

          const SizedBox(height: AppSpacing.xxl),

          _buildSectionTitle(
            'Ringkasan Saham',
            'Informasi perdagangan dan kapitalisasi.',
          ),

          const SizedBox(height: AppSpacing.md),

          _buildMetrics(stock),

          const SizedBox(height: AppSpacing.xxl),

          _buildSectionTitle('Informasi Perusahaan', 'Profil dasar emiten.'),

          const SizedBox(height: AppSpacing.md),

          _buildCompanyInformation(stock),

          const SizedBox(height: AppSpacing.xxl),

          _buildSectionTitle('Indeks Saham', 'Indeks yang diikuti perusahaan.'),

          const SizedBox(height: AppSpacing.md),

          _buildIndexes(stock),

          const SizedBox(height: AppSpacing.xxl),

          _buildHistoricalChart(ref, stock),

          const SizedBox(height: AppSpacing.xxl),

          _buildAiAnalysis(ref, stock),

          const SizedBox(height: AppSpacing.lg),

          _buildDataDisclaimer(),
        ],
      ),
    );
  }

  Widget _buildStockHeader(Stock stock) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: AppColors.borderHighlight.withValues(alpha: 0.4),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            stock.symbol,
            style: const TextStyle(
              color: AppColors.primaryLight,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(width: AppSpacing.md),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stock.symbol,
                style: AppTypography.heading1.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Text(
                stock.name,
                style: AppTypography.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              Text(
                stock.sector ?? 'Sektor tidak tersedia',
                style: AppTypography.caption.copyWith(
                  color: AppColors.primaryLight,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceCard(Stock stock) {
    final change = stock.changePct;

    final isPositive = change != null && change > 0;
    final isNegative = change != null && change < 0;

    final indicatorColor = isPositive
        ? AppColors.positive
        : isNegative
        ? AppColors.negative
        : AppColors.textSecondary;

    final indicatorBackground = isPositive
        ? AppColors.positiveBackground
        : isNegative
        ? AppColors.negativeBackground
        : AppColors.surfaceElevated;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceElevated, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.borderHighlight.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Harga Terakhir', style: AppTypography.bodySmall),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.warningBackground,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: const Text(
                  'DATA PROVIDER',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            stock.last == null
                ? 'Tidak tersedia'
                : _priceFormatter.format(stock.last),
            style: AppTypography.heading1.copyWith(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: indicatorBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPositive
                      ? Icons.trending_up_rounded
                      : isNegative
                      ? Icons.trending_down_rounded
                      : Icons.remove_rounded,
                  color: indicatorColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatChange(change),
                  style: TextStyle(
                    color: indicatorColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics(Stock stock) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Market Cap',
                value: stock.marketCap == null
                    ? 'Tidak tersedia'
                    : _compactCurrencyFormatter.format(stock.marketCap),
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _MetricCard(
                label: 'Saham Beredar',
                value: stock.sharesOutstanding == null
                    ? 'Tidak tersedia'
                    : _numberFormatter.format(stock.sharesOutstanding),
                icon: Icons.pie_chart_outline_rounded,
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Papan Pencatatan',
                value: stock.board ?? 'Tidak tersedia',
                icon: Icons.business_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _MetricCard(
                label: 'Tanggal Listing',
                value: stock.listingDate == null
                    ? 'Tidak tersedia'
                    : _formatDate(stock.listingDate!),
                icon: Icons.calendar_today_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompanyInformation(Stock stock) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _InformationRow(label: 'Nama perusahaan', value: stock.name),
          _buildDivider(),
          _InformationRow(label: 'Kode saham', value: stock.symbol),
          _buildDivider(),
          _InformationRow(label: 'Sektor', value: stock.sector ?? '-'),
          _buildDivider(),
          _InformationRow(label: 'Subsektor', value: stock.subsector ?? '-'),
          _buildDivider(),
          _InformationRow(label: 'Papan', value: stock.board ?? '-'),
        ],
      ),
    );
  }

  Widget _buildIndexes(Stock stock) {
    if (stock.indexes.isEmpty) {
      return Text(
        'Informasi indeks belum tersedia.',
        style: AppTypography.bodySmall,
      );
    }

    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: stock.indexes.map((index) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: AppColors.borderHighlight.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            index,
            style: const TextStyle(
              color: AppColors.primaryLight,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoricalChart(WidgetRef ref, Stock stock) {
    final period = ref.watch(stockHistoryPeriodProvider(stock.symbol));
    final history = ref.watch(
      stockHistoryProvider((symbol: stock.symbol, period: period)),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Grafik Harga', style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final option in const [
                ('1B', '1mo'),
                ('3B', '3mo'),
                ('6B', '6mo'),
                ('1T', '1y'),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: InkWell(
                      onTap: () =>
                          ref
                                  .read(
                                    stockHistoryPeriodProvider(stock.symbol)
                                        .notifier,
                                  )
                                  .state =
                              option.$2,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: period == option.$2
                              ? AppColors.primary
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          option.$1,
                          style: AppTypography.caption.copyWith(
                            color: period == option.$2
                                ? AppColors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          history.when(
            loading: () => const SizedBox(
              height: 190,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _DataUnavailable(
              message: 'Data historis tidak dapat dimuat.',
              onRetry: () => ref.invalidate(
                stockHistoryProvider((symbol: stock.symbol, period: period)),
              ),
            ),
            data: (response) {
              final rawBars = response['bars'];
              final bars = rawBars is List
                  ? rawBars.whereType<Map>().toList(growable: false)
                  : const <Map>[];
              final closes = bars
                  .map((bar) => _asDouble(bar['close']))
                  .whereType<double>()
                  .toList(growable: false);
              final metadata = response['metadata'];
              final stale = metadata is Map && metadata['freshness'] == 'stale';
              final source = metadata is Map
                  ? metadata['source']?.toString()
                  : null;
              final retrievedAt = metadata is Map
                  ? DateTime.tryParse(
                      metadata['retrieved_at']?.toString() ?? '',
                    )
                  : null;
              if (closes.length < 2) {
                return const _DataUnavailable(
                  message: 'Belum cukup data untuk menggambar grafik.',
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 190, child: _buildPriceChart(closes)),
                  if (source != null || retrievedAt != null)
                    Text(
                      [
                        if (source != null) 'Sumber: $source',
                        if (retrievedAt != null)
                          'Diambil ${DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(retrievedAt.toLocal())}',
                        if (stale) 'Cache lama',
                      ].join(' • '),
                      style: AppTypography.caption.copyWith(
                        color: stale
                            ? AppColors.warning
                            : AppColors.textSecondary,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPriceChart(List<double> closes) {
    final minPrice = closes.reduce((a, b) => a < b ? a : b);
    final maxPrice = closes.reduce((a, b) => a > b ? a : b);
    final spread = maxPrice - minPrice;
    final padding = spread == 0 ? maxPrice.abs() * .01 : spread * .12;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: closes.length - 1.0,
        minY: minPrice - padding,
        maxY: maxPrice + padding,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: spread > 0 ? spread / 3 : null,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 0.7),
        ),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: true),
        lineBarsData: [
          LineChartBarData(
            spots: List.generate(
              closes.length,
              (index) => FlSpot(index.toDouble(), closes[index]),
            ),
            isCurved: true,
            color: AppColors.primaryLight,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary.withValues(alpha: .24),
                  AppColors.primary.withValues(alpha: .01),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiAnalysis(WidgetRef ref, Stock stock) {
    final analysis = ref.watch(stockAnalysisProvider(stock.symbol));
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.surfaceElevated, AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.borderHighlight.withValues(alpha: .45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primaryLight,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text('Analisis AI', style: AppTypography.heading3),
              ),
              IconButton(
                onPressed: () =>
                    ref.invalidate(stockAnalysisProvider(stock.symbol)),
                tooltip: 'Muat ulang analisis',
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          analysis.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => _DataUnavailable(
              message: 'Analisis belum tersedia. Coba muat ulang nanti.',
              onRetry: () =>
                  ref.invalidate(stockAnalysisProvider(stock.symbol)),
            ),
            data: (response) {
              final quant = response['quantitative'];
              if (quant is! Map) {
                return const _DataUnavailable(
                  message: 'Hasil analisis kuantitatif tidak tersedia.',
                );
              }
              final indicators = quant['indicators'] is Map
                  ? Map<String, dynamic>.from(quant['indicators'] as Map)
                  : const <String, dynamic>{};
              final levels = quant['levels'] is Map
                  ? Map<String, dynamic>.from(quant['levels'] as Map)
                  : const <String, dynamic>{};
              final risk = quant['risk'] is Map
                  ? Map<String, dynamic>.from(quant['risk'] as Map)
                  : const <String, dynamic>{};
              final explanation = response['ai_explanation'];
              final narrative = explanation is Map
                  ? explanation['explanation']?.toString()
                  : null;
              final direction =
                  quant['direction']?.toString() ?? 'Tidak tersedia';
              final color = direction == 'Bullish'
                  ? AppColors.positive
                  : direction == 'Bearish'
                  ? AppColors.negative
                  : AppColors.warning;
              final evidence = quant['evidence'] is List
                  ? (quant['evidence'] as List).whereType<String>().toList(
                      growable: false,
                    )
                  : const <String>[];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    direction,
                    style: AppTypography.heading1.copyWith(
                      color: color,
                      fontSize: 28,
                    ),
                  ),
                  Text(
                    'Skor teknikal ${quant['score'] ?? '—'}/100',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _AnalysisMetric(
                        label: 'RSI (14)',
                        value: _formatMetric(indicators['rsi14']),
                      ),
                      _AnalysisMetric(
                        label: 'Support',
                        value: _formatPrice(levels['support']),
                      ),
                      _AnalysisMetric(
                        label: 'Resistance',
                        value: _formatPrice(levels['resistance']),
                      ),
                      _AnalysisMetric(
                        label: 'Risiko',
                        value: risk['risk_level']?.toString() ?? '—',
                      ),
                    ],
                  ),
                  if (evidence.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text('Alasan', style: AppTypography.heading3),
                    const SizedBox(height: AppSpacing.sm),
                    for (final reason in evidence)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: AppColors.positive,
                              size: 17,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                reason,
                                style: AppTypography.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (narrative != null && narrative.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      narrative,
                      style: AppTypography.bodySmall.copyWith(height: 1.5),
                    ),
                  ],
                  if (quant['invalidation'] != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      quant['invalidation'].toString(),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Data historis bukan data real-time. Analisis bersifat edukatif, '
                    'bukan jaminan hasil investasi.',
                    style: AppTypography.caption,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static double? _asDouble(dynamic value) =>
      value is num ? value.toDouble() : null;

  String _formatMetric(dynamic value) {
    final number = _asDouble(value);
    if (number == null) return '—';
    return NumberFormat.decimalPatternDigits(
      locale: 'id_ID',
      decimalDigits: 2,
    ).format(number);
  }

  String _formatPrice(dynamic value) {
    final number = _asDouble(value);
    return number == null ? '—' : _priceFormatter.format(number);
  }

  Widget _buildDataDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningBackground.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Harga mengikuti data terakhir yang disediakan '
              'oleh provider. Data ini tidak dijamin real-time.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.heading2),
        const SizedBox(height: 5),
        Text(subtitle, style: AppTypography.bodySmall),
      ],
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 20, color: AppColors.border);
  }

  Widget _buildError(WidgetRef ref) {
    return _MessageState(
      icon: Icons.cloud_off_rounded,
      title: 'Gagal memuat detail saham',
      message: 'Periksa koneksi internet dan server StockTech.',
      actionLabel: 'Coba lagi',
      onAction: () => ref.invalidate(stockInfoProvider(ticker)),
    );
  }

  String _formatChange(double? change) {
    if (change == null) {
      return 'Perubahan tidak tersedia';
    }

    final formatted = NumberFormat.decimalPatternDigits(
      locale: 'id_ID',
      decimalDigits: 2,
    ).format(change.abs());

    final prefix = change > 0
        ? '+'
        : change < 0
        ? '-'
        : '';

    return '$prefix$formatted%';
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day-$month-$year';
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 105),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppColors.primaryLight),
          const SizedBox(height: 11),
          Text(label, style: AppTypography.caption),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InformationRow extends StatelessWidget {
  final String label;
  final String value;

  const _InformationRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label, style: AppTypography.bodySmall)),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnalysisMetric extends StatelessWidget {
  final String label;
  final String value;

  const _AnalysisMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 105),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DataUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _DataUnavailable({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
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
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.textMuted, size: 44),
            const SizedBox(height: 16),
            Text(
              title,
              style: AppTypography.heading3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
