import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import '../providers/strategy_lab_providers.dart';
import '../widgets/backtesting_tab.dart';
import '../widgets/history_tab.dart';
import '../widgets/simulation_tab.dart';
import '../widgets/strategy_builder_tab.dart';
import '../widgets/template_tab.dart';

class StrategyLabPage extends ConsumerStatefulWidget {
  const StrategyLabPage({super.key});

  @override
  ConsumerState<StrategyLabPage> createState() => _StrategyLabPageState();
}

class _StrategyLabPageState extends ConsumerState<StrategyLabPage> {
  static const List<({String label, IconData outlinedIcon, IconData activeIcon})>
      _tabs = [
    (
      label: 'Builder',
      outlinedIcon: Icons.build_outlined,
      activeIcon: Icons.build,
    ),
    (
      label: 'Backtesting',
      outlinedIcon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart,
    ),
    (
      label: 'Simulasi',
      outlinedIcon: Icons.auto_graph_outlined,
      activeIcon: Icons.auto_graph,
    ),
    (
      label: 'Riwayat',
      outlinedIcon: Icons.history_outlined,
      activeIcon: Icons.history,
    ),
    (
      label: 'Template',
      outlinedIcon: Icons.dashboard_customize_outlined,
      activeIcon: Icons.dashboard_customize,
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(stockSearchQueryProvider.notifier).state = value.trim();
    });
  }

  void _selectStock(StockSearchResult stock) {
    _debounce?.cancel();
    ref.read(selectedStockProvider.notifier).state = stock;
    ref.read(stockSearchQueryProvider.notifier).state = '';
    ref.read(backtestRunProvider.notifier).reset();
    ref.read(simulationRunProvider.notifier).reset();
    _searchController.clear();
    FocusScope.of(context).unfocus();
  }

  void _clearSelectedStock() {
    _debounce?.cancel();
    ref.read(selectedStockProvider.notifier).state = null;
    ref.read(stockSearchQueryProvider.notifier).state = '';
    ref.read(backtestRunProvider.notifier).reset();
    ref.read(simulationRunProvider.notifier).reset();
    _searchController.clear();
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('Panduan Strategy Lab', style: AppTypography.heading3),
          content: const Text(
            'Cari dan pilih emiten terlebih dahulu, susun indikator serta aturan entry/exit di Builder, lalu uji performa historis pada Backtesting atau proyeksikan distribusi skenario pada Simulasi.',
            style: AppTypography.bodySmall,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Mengerti',
                style: TextStyle(color: AppColors.primaryLight),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: AppSpacing.sm),
            _buildStockSelector(),
            const SizedBox(height: AppSpacing.md),
            _buildTabBar(),
            const SizedBox(height: AppSpacing.xs),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.pageHorizontal,
        right: AppSpacing.pageHorizontal,
        top: AppSpacing.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Strategy Lab',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Bangun, uji, dan simulasi strategi trading dengan data historis BEI.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          GestureDetector(
            onTap: _showHelpDialog,
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.help_outline,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockSelector() {
    final selectedStock = ref.watch(selectedStockProvider);
    final query = ref.watch(stockSearchQueryProvider);

    if (selectedStock != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  selectedStock.symbol,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedStock.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (selectedStock.sector != null ||
                        selectedStock.board != null)
                      Text(
                        [
                          if (selectedStock.sector != null)
                            selectedStock.sector!,
                          if (selectedStock.board != null) selectedStock.board!,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption,
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                key: const Key('clear_selected_stock_button'),
                onPressed: _clearSelectedStock,
                icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                label: const Text('Ganti'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryLight,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final searchAsync = query.isEmpty
        ? null
        : ref.watch(stockSearchResultsProvider(query));

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('strategy_stock_search_field'),
              controller: _searchController,
              style: AppTypography.body,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Cari kode atau nama emiten...',
                hintStyle: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(stockSearchQueryProvider.notifier).state =
                              '';
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.inputBackground,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.4,
                  ),
                ),
              ),
            ),
            if (searchAsync != null) ...[
              const SizedBox(height: AppSpacing.sm),
              searchAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Text('Mencari emiten...', style: AppTypography.caption),
                    ],
                  ),
                ),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Text(
                    error.toString(),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.negative,
                    ),
                  ),
                ),
                data: (results) {
                  if (results.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: Text(
                        'Emiten tidak ditemukan untuk "$query".',
                        style: AppTypography.caption,
                      ),
                    );
                  }

                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 210),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: results.length,
                      separatorBuilder: (_, _) =>
                          const Divider(color: AppColors.border, height: 1),
                      itemBuilder: (context, index) {
                        final item = results[index];
                        final statusText =
                            item.tradingStatus ?? item.listingStatus;
                        return InkWell(
                          onTap: () => _selectStock(item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            item.symbol,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          if (item.board != null) ...[
                                            const SizedBox(width: 6),
                                            _MiniTag(
                                              text: item.board!,
                                              color: AppColors.textSecondary,
                                            ),
                                          ],
                                          if (statusText != null) ...[
                                            const SizedBox(width: 6),
                                            _MiniTag(
                                              text: statusText,
                                              color: AppColors.accentBlue,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodySmall,
                                      ),
                                      if (item.sector != null)
                                        Text(
                                          item.sector!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.caption,
                                        ),
                                    ],
                                  ),
                                ),
                                if (item.dataAvailable != null)
                                  _MiniTag(
                                    text: item.dataAvailable!
                                        ? 'Data tersedia'
                                        : 'Data terbatas',
                                    color: item.dataAvailable!
                                        ? AppColors.positive
                                        : AppColors.warning,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final activeIndex = ref.watch(strategyLabTabProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageHorizontal,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int index = 0; index < _tabs.length; index++) ...[
              if (index > 0) const SizedBox(width: AppSpacing.sm),
              _buildTabItem(
                index: index,
                label: _tabs[index].label,
                icon: activeIndex == index
                    ? _tabs[index].activeIcon
                    : _tabs[index].outlinedIcon,
                isSelected: activeIndex == index,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required int index,
    required String label,
    required IconData icon,
    required bool isSelected,
  }) {
    final foregroundColor = isSelected ? AppColors.white : AppColors.textMuted;

    return GestureDetector(
      onTap: () {
        ref.read(strategyLabTabProvider.notifier).state = index;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: foregroundColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    final activeIndex = ref.watch(strategyLabTabProvider);

    return IndexedStack(
      index: activeIndex,
      children: const [
        StrategyBuilderTab(),
        BacktestingTab(),
        SimulationTab(),
        HistoryTab(),
        TemplateTab(),
      ],
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String text;
  final Color color;

  const _MiniTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
