import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';

final latestMarketNewsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final response = await ref
      .watch(marketDioProvider)
      .get<Map<String, dynamic>>(
        '/news/latest',
        queryParameters: {'limit': 5},
      );
  return response.data ?? const <String, dynamic>{};
});

class MarketNewsSection extends ConsumerWidget {
  const MarketNewsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newsAsync = ref.watch(latestMarketNewsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Berita Indonesia Terbaru', style: AppTypography.heading2),
        const SizedBox(height: AppSpacing.md),
        newsAsync.when(
          loading: () => _buildContainer(
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
          error: (_, _) => _buildContainer(
            Text(
              'Berita pasar Indonesia sedang tidak dapat dimuat. StockTech '
              'tidak menampilkan judul berita simulasi.',
              style: AppTypography.bodySmall.copyWith(height: 1.5),
            ),
          ),
          data: (payload) {
            final rawArticles = payload['articles'];
            final articles = rawArticles is List
                ? rawArticles
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList(growable: false)
                : const <Map<String, dynamic>>[];

            if (articles.isEmpty) {
              return _buildContainer(
                Text(
                  'Belum ada berita pasar Indonesia terbaru dari penyedia saat ini.',
                  style: AppTypography.bodySmall.copyWith(height: 1.5),
                ),
              );
            }

            return _buildContainer(
              Column(
                children: [
                  for (int i = 0; i < articles.length; i++) ...[
                    if (i > 0)
                      const Divider(color: AppColors.border, height: 20),
                    _NewsItemRow(article: articles[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildContainer(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _NewsItemRow extends StatelessWidget {
  final Map<String, dynamic> article;

  const _NewsItemRow({required this.article});

  @override
  Widget build(BuildContext context) {
    final headline = article['headline']?.toString() ?? '';
    final publisher = article['publisher']?.toString() ?? 'Sumber Berita';
    final category = article['category']?.toString();
    final url = article['url']?.toString() ?? '';

    return InkWell(
      onTap: url.isEmpty
          ? null
          : () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text('Tautan sumber berita disalin ke clipboard.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (category != null && category.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text(
                category,
                style: AppTypography.label.copyWith(
                  color: AppColors.accentBlue,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Text(
            headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  publisher,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption,
                ),
              ),
              if (url.isNotEmpty)
                const Icon(
                  Icons.link_rounded,
                  size: 14,
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
