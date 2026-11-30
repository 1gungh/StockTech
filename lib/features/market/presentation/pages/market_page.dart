import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

import '../providers/market_providers.dart';
import '../widgets/stock_card.dart';
import '../widgets/stock_search_field.dart';

class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends ConsumerState<MarketPage> {
  Timer? _searchDebounce;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 280) {
      ref.read(stockUniverseControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockUniverseControllerProvider);
    final controller = ref.read(stockUniverseControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.xl,
            AppSpacing.pageHorizontal,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(state, controller),
              const SizedBox(height: AppSpacing.md),
              StockSearchField(
                onChanged: (value) {
                  _searchDebounce?.cancel();
                  _searchDebounce = Timer(
                    const Duration(milliseconds: 300),
                    () {
                      if (mounted) {
                        controller.setQuery(value);
                      }
                    },
                  );
                },
              ),
              if (state.boards.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _buildBoardFilterRow(state, controller),
              ],
              if (state.sectors.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _buildSectorFilterRow(state, controller),
              ],
              const SizedBox(height: AppSpacing.md),
              _buildListHeader(state),
              const SizedBox(height: AppSpacing.sm),
              Expanded(child: _buildBody(state, controller)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    StockUniverseState state,
    StockUniverseController controller,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pasar Saham BEI',
                style: AppTypography.heading1.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 4),
              Text(
                state.total > 0
                    ? 'Jelajahi ${state.total} emiten terdaftar di Bursa Efek Indonesia.'
                    : 'Jelajahi seluruh emiten aktif Bursa Efek Indonesia.',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Muat ulang data',
          onPressed: controller.loadInitial,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primaryLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }

  Widget _buildBoardFilterRow(
    StockUniverseState state,
    StockUniverseController controller,
  ) {
    final options = <String?>[null, ...state.boards];
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final board = options[index];
          final selected = state.selectedBoard == board;
          final label = board == null ? 'Semua Papan' : 'Papan $board';
          return _FilterPill(
            label: label,
            selected: selected,
            onTap: () => controller.setBoard(board),
          );
        },
      ),
    );
  }

  Widget _buildSectorFilterRow(
    StockUniverseState state,
    StockUniverseController controller,
  ) {
    final options = <String?>[null, ...state.sectors];
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final sector = options[index];
          final selected = state.selectedSector == sector;
          return _FilterPill(
            label: sector ?? 'Semua Sektor',
            selected: selected,
            compact: true,
            onTap: () => controller.setSector(sector),
          );
        },
      ),
    );
  }

  Widget _buildListHeader(StockUniverseState state) {
    return Row(
      children: [
        Expanded(
          child: Text('Daftar Emiten BEI', style: AppTypography.heading3),
        ),
        Text(
          state.isLoading && state.items.isEmpty
              ? 'Memuat...'
              : 'Menampilkan ${state.items.length} dari ${state.total} saham',
          style: AppTypography.caption.copyWith(
            color: AppColors.primaryLight,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    StockUniverseState state,
    StockUniverseController controller,
  ) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.items.isEmpty) {
      return _buildErrorState(state.error!, controller);
    }

    if (state.items.isEmpty) {
      return _buildEmptyState(state.query);
    }

    return RefreshIndicator(
      color: AppColors.primaryLight,
      backgroundColor: AppColors.surface,
      onRefresh: controller.loadInitial,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: state.isLoadingMore
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : OutlinedButton.icon(
                        onPressed: controller.loadMore,
                        icon: const Icon(Icons.expand_more_rounded),
                        label: const Text('Muat lebih banyak saham'),
                      ),
              ),
            );
          }

          final stock = state.items[index];
          return StockCard(
            stock: stock,
            onTap: () {
              context.push(AppRoutes.stock(stock.symbol));
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(String query) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 42,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            query.isEmpty ? 'Belum ada data saham.' : 'Saham tidak ditemukan.',
            style: AppTypography.heading3,
          ),
          const SizedBox(height: 6),
          Text(
            query.isEmpty
                ? 'Coba ubah filter sektor/papan atau muat ulang.'
                : 'Periksa kembali kode atau nama perusahaan.',
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    String message,
    StockUniverseController controller,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppColors.negative,
            ),
            const SizedBox(height: 14),
            Text(
              'Tidak dapat memuat data saham',
              style: AppTypography.heading3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            Text(
              message,
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: controller.loadInitial,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 6 : 7,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? AppColors.primaryLight : AppColors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: selected ? AppColors.white : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
