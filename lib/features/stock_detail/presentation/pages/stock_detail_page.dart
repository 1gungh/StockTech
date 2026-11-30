import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/charts/charts.dart';
import '../../../market/data/models/stock_model.dart';
import '../../../market/domain/entities/stock.dart';
import '../../../trading_plan/presentation/providers/trading_plan_providers.dart';
import '../../../watchlist/data/datasources/watchlist_remote_data_source.dart';
import '../providers/stock_detail_providers.dart';
import '../widgets/stock_detail_tab_views.dart';

class StockDetailPage extends ConsumerStatefulWidget {
  final String ticker;

  const StockDetailPage({super.key, required this.ticker});

  @override
  ConsumerState<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends ConsumerState<StockDetailPage> {
  static const List<String> _tabs = [
    'Overview',
    'AI',
    'Fundamental',
    'Teknikal',
    'Berita',
  ];

  int _selectedTabIndex = 0;
  bool _isUpdatingWatchlist = false;

  String get _normalizedTicker => widget.ticker.trim().toUpperCase();

  Future<void> _toggleWatchlist(bool isSaved) async {
    if (_isUpdatingWatchlist) return;
    setState(() => _isUpdatingWatchlist = true);
    try {
      final dataSource = ref.read(watchlistDataSourceProvider);
      if (isSaved) {
        await dataSource.remove(_normalizedTicker);
      } else {
        await dataSource.add(_normalizedTicker);
      }
      ref.invalidate(watchlistItemsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isSaved
                ? '$_normalizedTicker dihapus dari watchlist'
                : '$_normalizedTicker ditambahkan ke watchlist',
          ),
        ),
      );
    } on StateError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message.isNotEmpty
                ? e.message
                : 'Silakan masuk untuk menggunakan watchlist.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui watchlist. Coba lagi nanti.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingWatchlist = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final stockInfo = ref.watch(stockInfoProvider(widget.ticker));
    final watchlistAsync = ref.watch(watchlistItemsProvider);
    final isSaved =
        watchlistAsync.valueOrNull?.any(
          (item) => item.symbol.toUpperCase() == _normalizedTicker,
        ) ??
        false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
        title: Text('Analisis Saham', style: AppTypography.heading3),
        actions: [
          IconButton(
            key: const Key('stock_detail_watchlist_button'),
            onPressed: _isUpdatingWatchlist
                ? null
                : () => _toggleWatchlist(isSaved),
            tooltip: isSaved ? 'Hapus dari watchlist' : 'Simpan ke watchlist',
            icon: _isUpdatingWatchlist
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    isSaved ? Icons.star_rounded : Icons.star_border_rounded,
                    color: isSaved
                        ? AppColors.warning
                        : AppColors.textSecondary,
                  ),
          ),
        ],
      ),
      body: stockInfo.when(
        data: (data) =>
            _buildContent(StockModel.fromJson(data).toEntity(), data),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _buildError(),
      ),
    );
  }

  Widget _buildContent(Stock stock, Map<String, dynamic> rawInfo) {
    return RefreshIndicator(
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        final range = ref.read(stockChartRangeProvider(stock.symbol));
        final horizon = ref.read(tradingPlanHorizonProvider(stock.symbol));
        ref.invalidate(
          stockOhlcvProvider((symbol: stock.symbol, range: range)),
        );
        ref.invalidate(
          tradingPlanProvider((symbol: stock.symbol, horizon: horizon)),
        );
        ref.invalidate(stockAnalysisProvider(stock.symbol));
        ref.invalidate(stockNewsProvider(stock.symbol));
        ref.invalidate(stockDisclosuresProvider(stock.symbol));
        await ref.refresh(stockInfoProvider(widget.ticker).future).then((_) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.md,
          AppSpacing.pageHorizontal,
          AppSpacing.xxxl,
        ),
        children: [
          _buildIdentityHeader(stock, rawInfo),
          const SizedBox(height: AppSpacing.lg),
          _buildChartSection(stock),
          const SizedBox(height: AppSpacing.lg),
          _buildTabBar(),
          const SizedBox(height: AppSpacing.lg),
          _buildSelectedTabContent(stock, rawInfo),
        ],
      ),
    );
  }

  Widget _buildIdentityHeader(Stock stock, Map<String, dynamic> rawInfo) {
    final change = stock.changePct;
    final changeAmount = StockDetailFormatters.asDouble(rawInfo['change']);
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
      padding: const EdgeInsets.all(AppSpacing.lg),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: AppColors.borderHighlight.withValues(alpha: 0.45),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  stock.symbol,
                  style: const TextStyle(
                    color: AppColors.primaryLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          stock.symbol,
                          style: AppTypography.heading1.copyWith(fontSize: 22),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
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
                    const SizedBox(height: 3),
                    Text(
                      stock.name,
                      style: AppTypography.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((stock.sector != null && stock.sector!.isNotEmpty) ||
              stock.indexes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (stock.sector != null && stock.sector!.isNotEmpty)
                  _HeaderChip(
                    label: stock.sector!,
                    color: AppColors.accentBlue,
                  ),
                for (final idx in stock.indexes.take(4))
                  _HeaderChip(
                    label: idx,
                    color: AppColors.primaryLight,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Harga Terakhir', style: AppTypography.caption),
                    const SizedBox(height: 4),
                    Text(
                      stock.last == null
                          ? 'Tidak tersedia'
                          : StockDetailFormatters.price.format(stock.last),
                      style: AppTypography.heading1.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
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
                    const SizedBox(width: 5),
                    Text(
                      _formatDailyChange(change, changeAmount),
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
        ],
      ),
    );
  }

  Widget _buildChartSection(Stock stock) {
    final range = ref.watch(stockChartRangeProvider(stock.symbol));
    final ohlcv = ref.watch(
      stockOhlcvProvider((symbol: stock.symbol, range: range)),
    );
    final horizon = ref.watch(tradingPlanHorizonProvider(stock.symbol));
    final tradingPlan = ref.watch(
      tradingPlanProvider((symbol: stock.symbol, horizon: horizon)),
    );
    final overlayState = ref.watch(tradingPlanOverlayProvider(stock.symbol));

    final planData = tradingPlan.valueOrNull;
    final levels = planData != null
        ? overlayState.buildLevels(planData)
        : const <ChartLevel>[];
    final zones = planData != null
        ? overlayState.buildZones(planData)
        : const <ChartZone>[];

    final ohlcvData = ohlcv.valueOrNull;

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
          Row(
            children: [
              Expanded(
                child: Text('Grafik Harga', style: AppTypography.heading3),
              ),
              if (ohlcvData != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ohlcvData.isStale
                        ? AppColors.warningBackground
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(
                      color: ohlcvData.isStale
                          ? AppColors.warning.withValues(alpha: 0.5)
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    ohlcvData.dataStatusLabel,
                    style: AppTypography.label.copyWith(
                      color: ohlcvData.isStale
                          ? AppColors.warning
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in ChartRange.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => ref
                          .read(stockChartRangeProvider(stock.symbol).notifier)
                          .state = option,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: range == option
                              ? AppColors.primary
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: range == option
                                ? AppColors.primaryLight
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          option.apiValue,
                          style: AppTypography.caption.copyWith(
                            color: range == option
                                ? AppColors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ohlcv.when(
            loading: () => const SizedBox(
              height: 290,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) {
              if (error is ChartIntervalUnavailableException) {
                return _ChartUnavailable(message: error.message);
              }
              return _ChartUnavailable(
                message: 'Data historis tidak dapat dimuat.',
                onRetry: () => ref.invalidate(
                  stockOhlcvProvider((symbol: stock.symbol, range: range)),
                ),
              );
            },
            data: (response) {
              if (response.bars.length < 2) {
                return const _ChartUnavailable(
                  message: 'Belum cukup data untuk menggambar grafik.',
                );
              }

              final metaParts = <String>[
                if (response.source != null) 'Sumber: ${response.source}',
                'Interval: ${response.interval}',
                if (response.retrievedAt != null)
                  'Diambil ${StockDetailFormatters.formatDateTime(response.retrievedAt!)}',
                if (response.isStale) 'Cache lama',
              ];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StockChart(
                    bars: response.bars,
                    levels: levels,
                    zones: zones,
                    symbol: stock.symbol,
                    isIntraday: range.isIntraday,
                  ),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      metaParts.join(' • '),
                      style: AppTypography.caption.copyWith(
                        color: response.isStale
                            ? AppColors.warning
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < _tabs.length; i++)
            Padding(
              padding: EdgeInsets.only(right: i == _tabs.length - 1 ? 0 : 8),
              child: InkWell(
                key: Key('stock_tab_$i'),
                onTap: () => setState(() => _selectedTabIndex = i),
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedTabIndex == i
                        ? AppColors.primary
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(
                      color: _selectedTabIndex == i
                          ? AppColors.primaryLight
                          : AppColors.border,
                    ),
                  ),
                  child: Text(
                    _tabs[i],
                    style: AppTypography.bodySmall.copyWith(
                      color: _selectedTabIndex == i
                          ? AppColors.white
                          : AppColors.textSecondary,
                      fontWeight: _selectedTabIndex == i
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedTabContent(Stock stock, Map<String, dynamic> rawInfo) {
    switch (_selectedTabIndex) {
      case 0:
        return StockOverviewTab(stock: stock, rawInfo: rawInfo);
      case 1:
        return StockAiTab(stock: stock);
      case 2:
        return StockFundamentalTab(stock: stock, rawInfo: rawInfo);
      case 3:
        return StockTechnicalTab(stock: stock);
      case 4:
        return StockNewsTab(stock: stock);
      default:
        return StockOverviewTab(stock: stock, rawInfo: rawInfo);
    }
  }

  Widget _buildError() {
    return _MessageState(
      icon: Icons.cloud_off_rounded,
      title: 'Gagal memuat detail saham',
      message: 'Periksa koneksi internet dan server StockTech.',
      actionLabel: 'Coba lagi',
      onAction: () => ref.invalidate(stockInfoProvider(widget.ticker)),
    );
  }

  String _formatDailyChange(double? changePct, double? changeAmount) {
    if (changePct == null) {
      return 'Perubahan tidak tersedia';
    }
    final formattedPct = StockDetailFormatters.decimal2.format(changePct.abs());
    final prefix = changePct > 0
        ? '+'
        : changePct < 0
        ? '-'
        : '';
    if (changeAmount != null) {
      final absAmt = StockDetailFormatters.integer.format(
        changeAmount.abs().round(),
      );
      return '$prefix$absAmt ($prefix$formattedPct%)';
    }
    return '$prefix$formattedPct%';
  }
}

class _HeaderChip extends StatelessWidget {
  final String label;
  final Color color;

  const _HeaderChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTypography.label.copyWith(color: color),
      ),
    );
  }
}

class _ChartUnavailable extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _ChartUnavailable({required this.message, this.onRetry});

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
