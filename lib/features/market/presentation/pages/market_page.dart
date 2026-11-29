import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

import '../../domain/entities/stock.dart';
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

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stocks = ref.watch(filteredStocksProvider);
    final query = ref.watch(stockSearchQueryProvider);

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
              _buildHeader(ref),

              const SizedBox(height: AppSpacing.lg),

              StockSearchField(
                onChanged: (value) {
                  _searchDebounce?.cancel();
                  _searchDebounce = Timer(
                    const Duration(milliseconds: 350),
                    () {
                      if (mounted) {
                        ref.read(stockSearchQueryProvider.notifier).state =
                            value;
                      }
                    },
                  );
                },
              ),

              const SizedBox(height: AppSpacing.lg),

              _buildListHeader(stocks),

              const SizedBox(height: AppSpacing.md),

              Expanded(
                child: stocks.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return _buildEmptyState(query);
                    }

                    return RefreshIndicator(
                      color: AppColors.primaryLight,
                      backgroundColor: AppColors.surface,

                      // Refresh stock data
                      onRefresh: () {
                        return ref
                            .refresh(stocksProvider.future)
                            .then<void>((_) {});
                      },

                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) {
                          return const SizedBox(height: AppSpacing.md);
                        },
                        itemBuilder: (context, index) {
                          final stock = items[index];

                          return StockCard(
                            stock: stock,
                            onTap: () {
                              context.push(AppRoutes.stock(stock.symbol));
                            },
                          );
                        },
                      ),
                    );
                  },
                  loading: () {
                    return const Center(child: CircularProgressIndicator());
                  },
                  error: (error, stackTrace) {
                    return _buildErrorState(ref);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(WidgetRef ref) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pasar Saham',
                style: AppTypography.heading1.copyWith(fontSize: 25),
              ),
              const SizedBox(height: 5),
              Text(
                'Cari emiten BEI dan lihat data pasar yang tersedia.',
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Muat ulang data',
          onPressed: () {
            ref.invalidate(stocksProvider);
          },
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

  Widget _buildListHeader(AsyncValue<List<Stock>> stocks) {
    final count = stocks.valueOrNull?.length;

    return Row(
      children: [
        Expanded(
          child: Text('Daftar Saham Terpantau', style: AppTypography.heading3),
        ),
        Text(
          count == null
              ? 'Memuat...'
              : '$count ${count == 1 ? 'hasil' : 'saham'}',
          style: AppTypography.caption.copyWith(
            color: AppColors.primaryLight,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
                ? 'Coba muat ulang data.'
                : 'Periksa kembali kode atau nama perusahaan.',
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(WidgetRef ref) {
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
              'Periksa koneksi internet dan server StockTech.',
              style: AppTypography.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                ref.invalidate(stocksProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
