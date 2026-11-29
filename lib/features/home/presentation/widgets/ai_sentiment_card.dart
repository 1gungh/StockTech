import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../market/presentation/providers/market_providers.dart';

class AiSentimentCard extends ConsumerWidget {
  final VoidCallback onTap;

  const AiSentimentCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentiment = ref.watch(marketSentimentProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.primaryLight,
              size: 25,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Sentimen Pasar AI', style: AppTypography.heading2),
            ),
            TextButton.icon(
              onPressed: () => _showExplanation(context, sentiment),
              icon: const Icon(Icons.info_outline_rounded, size: 17),
              label: const Text('Penjelasan'),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withValues(alpha: .15),
                shape: const StadiumBorder(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        sentiment.when(
          loading: () => const _SentimentState(
            message: 'Menghitung sentimen berdasarkan data pasar...',
            loading: true,
          ),
          error: (_, _) => _SentimentState(
            message:
                'Data sentimen belum tersedia. Coba muat ulang untuk mengambil data terbaru.',
            onRetry: () => ref.invalidate(marketSentimentProvider),
          ),
          data: (data) => _buildResult(data),
        ),
      ],
    );
  }

  Widget _buildResult(Map<String, dynamic> data) {
    final classification =
        data['classification']?.toString() ?? 'Tidak tersedia';
    final score = data['score'] is num ? (data['score'] as num).toInt() : null;
    final narrative = data['explanation']?.toString();
    final evidence = data['evidence'] is List
        ? (data['evidence'] as List).whereType<String>().toList(growable: false)
        : const <String>[];
    final color = classification.toLowerCase() == 'bullish'
        ? AppColors.positive
        : classification.toLowerCase() == 'bearish'
        ? AppColors.negative
        : AppColors.warning;
    final label = switch (classification.toLowerCase()) {
      'bullish' => 'Bullish',
      'bearish' => 'Bearish',
      'netral' => 'Netral',
      _ => classification,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF20294E), AppColors.surface, Color(0xFF142E38)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderHighlight.withValues(alpha: .4)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gauge = SizedBox(
            width: 140,
            height: 150,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 126,
                  height: 88,
                  child: CustomPaint(
                    painter: _SentimentGaugePainter(
                      score: score ?? 0,
                      color: color,
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          score?.toString() ?? '—',
                          style: AppTypography.heading1.copyWith(
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: color.withValues(alpha: .35)),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          );
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Pasar cenderung ${label.toLowerCase()}',
                style: AppTypography.heading3,
              ),
              const SizedBox(height: AppSpacing.xs),
              if (narrative != null && narrative.isNotEmpty)
                Text(
                  narrative,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(height: 1.5),
                ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in evidence.take(2))
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: color,
                        size: 16,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          item,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                'Breadth dari ${data['breadth_sample_count'] ?? 0} saham terpantau '
                '(bukan seluruh BEI).',
                style: AppTypography.caption.copyWith(fontSize: 9),
              ),
              if (data['timestamp'] != null)
                Text(
                  'Dianalisis ${_formatTimestamp(data['timestamp'])} • ${data['source'] ?? 'Sumber tidak diketahui'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(fontSize: 9),
                ),
            ],
          );

          if (constraints.maxWidth < 390) {
            return Column(
              children: [
                Row(
                  children: [
                    gauge,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.smart_toy_outlined, size: 17),
                    label: const Text('Tanya AI tentang pasar'),
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              gauge,
              const SizedBox(height: 150, child: VerticalDivider(width: 1)),
              const SizedBox(width: AppSpacing.lg),
              Expanded(child: details),
            ],
          );
        },
      ),
    );
  }

  String _formatTimestamp(dynamic value) {
    if (value is! String) return value.toString();
    final date = DateTime.tryParse(value);
    return date == null
        ? value
        : DateFormat('d MMM, HH:mm', 'id_ID').format(date.toLocal());
  }

  void _showExplanation(
    BuildContext context,
    AsyncValue<Map<String, dynamic>> sentiment,
  ) {
    final data = sentiment.valueOrNull;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Tentang skor sentimen'),
        content: Text(
          data == null
              ? 'Sentimen dihitung dari perubahan penutupan IHSG dan breadth saham yang dipantau StockTech. Arus dana asing tidak tersedia dari sumber data ini.'
              : 'Skor ${data['score'] ?? '—'}/100 merupakan indikator ringkas dari perubahan IHSG dan breadth ${data['breadth_sample_count'] ?? 0} saham yang dipantau. Ini bukan cakupan seluruh saham BEI. Net foreign flow tidak disediakan Yahoo Finance. Data bersifat historis/delayed dan bukan rekomendasi investasi.',
          style: AppTypography.bodySmall.copyWith(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}

class _SentimentGaugePainter extends CustomPainter {
  final int score;
  final Color color;

  const _SentimentGaugePainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height * 2 - stroke,
    );
    final background = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final foreground = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF10C977), Color(0xFF38E58A)],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const startAngle = 3.141592653589793;
    const sweepAngle = 3.141592653589793;
    canvas.drawArc(rect, startAngle, sweepAngle, false, background);
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle * (score.clamp(0, 100) / 100),
      false,
      foreground,
    );
  }

  @override
  bool shouldRepaint(covariant _SentimentGaugePainter oldDelegate) =>
      oldDelegate.score != score || oldDelegate.color != color;
}

class _SentimentState extends StatelessWidget {
  final String message;
  final bool loading;
  final VoidCallback? onRetry;

  const _SentimentState({
    required this.message,
    this.loading = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (loading) const CircularProgressIndicator(),
          if (loading) const SizedBox(height: AppSpacing.md),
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
