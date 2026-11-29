import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/datasources/watchlist_remote_data_source.dart';

class WatchlistPage extends ConsumerWidget {
  const WatchlistPage({super.key});

  static final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final _percent = NumberFormat.decimalPatternDigits(
    locale: 'id_ID',
    decimalDigits: 2,
  );

  Future<void> _addStock(BuildContext context, WidgetRef ref) async {
    final ticker = await showDialog<String>(
      context: context,
      builder: (context) => const _AddStockDialog(),
    );
    if (ticker == null || ticker.trim().isEmpty || !context.mounted) return;

    try {
      await ref.read(watchlistDataSourceProvider).add(ticker);
      ref.invalidate(watchlistItemsProvider);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Gagal menambah saham. Periksa kode dan koneksi.');
      }
    }
  }

  Future<void> _removeStock(
    BuildContext context,
    WidgetRef ref,
    String symbol,
  ) async {
    try {
      await ref.read(watchlistDataSourceProvider).remove(symbol);
      ref.invalidate(watchlistItemsProvider);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Gagal menghapus $symbol dari watchlist.');
      }
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(watchlistItemsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryLight,
          onRefresh: () => ref.refresh(watchlistItemsProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.lg,
              AppSpacing.pageHorizontal,
              AppSpacing.xxl,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Watchlist', style: AppTypography.heading1),
                  ),
                  IconButton.filled(
                    onPressed: () => _addStock(context, ref),
                    tooltip: 'Tambah saham',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              items.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _buildError(context, ref, error),
                data: (stocks) => stocks.isEmpty
                    ? _buildEmpty(context, ref)
                    : _buildItems(context, ref, stocks),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItems(
    BuildContext context,
    WidgetRef ref,
    List<WatchlistStock> stocks,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var index = 0; index < stocks.length; index++) ...[
            _WatchlistRow(
              stock: stocks[index],
              onTap: () => context.push(AppRoutes.stock(stocks[index].symbol)),
              onRemove: () => _removeStock(context, ref, stocks[index].symbol),
            ),
            if (index < stocks.length - 1)
              const Divider(
                height: 1,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, WidgetRef ref) {
    return _StateCard(
      icon: Icons.bookmark_border_rounded,
      title: 'Watchlist masih kosong',
      message: 'Tambahkan saham untuk memantau perubahan harganya.',
      action: FilledButton.icon(
        onPressed: () => _addStock(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah saham'),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    final requiresLogin = error.toString().contains('Silakan masuk');
    return _StateCard(
      icon: requiresLogin ? Icons.lock_outline : Icons.cloud_off_outlined,
      title: requiresLogin ? 'Masuk untuk melihat watchlist' : 'Gagal memuat',
      message: requiresLogin
          ? 'Watchlist tersimpan pada akunmu.'
          : 'Periksa koneksi dan coba muat ulang data.',
      action: requiresLogin
          ? FilledButton(
              onPressed: () => context.go(AppRoutes.login),
              child: const Text('Masuk'),
            )
          : OutlinedButton(
              onPressed: () => ref.invalidate(watchlistItemsProvider),
              child: const Text('Coba lagi'),
            ),
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  final WatchlistStock stock;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _WatchlistRow({
    required this.stock,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final change = stock.changePct;
    final color = change == null
        ? AppColors.textSecondary
        : change >= 0
        ? AppColors.positive
        : AppColors.negative;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: .18),
        child: Text(
          stock.symbol.length > 2
              ? stock.symbol.substring(0, 2)
              : stock.symbol,
          style: const TextStyle(
            color: AppColors.primaryLight,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(stock.symbol, style: AppTypography.heading3),
      subtitle: Text(
        stock.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                stock.last == null
                    ? '—'
                    : WatchlistPage._currency.format(stock.last),
                style: AppTypography.body.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                change == null
                    ? 'Perubahan tidak tersedia'
                    : '${change >= 0 ? '+' : ''}${WatchlistPage._percent.format(change)}%',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          PopupMenuButton<String>(
            tooltip: 'Aksi ${stock.symbol}',
            onSelected: (_) => onRemove(),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'remove',
                child: Text('Hapus dari watchlist'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget action;

  const _StateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: AppColors.primaryLight),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: AppTypography.heading3),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          action,
        ],
      ),
    );
  }
}

class _AddStockDialog extends StatefulWidget {
  const _AddStockDialog();

  @override
  State<_AddStockDialog> createState() => _AddStockDialogState();
}

class _AddStockDialogState extends State<_AddStockDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Tambah saham'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          labelText: 'Kode saham',
          hintText: 'Contoh: BBCA',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final symbol = _controller.text.trim();
            if (symbol.isNotEmpty) Navigator.pop(context, symbol);
          },
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
