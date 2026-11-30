import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/models/strategy_models.dart';
import '../providers/strategy_lab_providers.dart';
import 'strategy_lab_shared.dart';

class TemplateTab extends ConsumerWidget {
  const TemplateTab({super.key});

  static const List<({String? key, String label})> _categories = [
    (key: null, label: 'Semua'),
    (key: 'TREND', label: 'Trend'),
    (key: 'MEAN_REVERSION', label: 'Mean Reversion'),
    (key: 'MOMENTUM', label: 'Momentum'),
    (key: 'BREAKOUT', label: 'Breakout'),
    (key: 'VOLATILITY', label: 'Volatilitas'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(strategyTemplatesProvider);
    final selectedCategory = ref.watch(selectedTemplateCategoryProvider);

    return templatesAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.pageHorizontal),
        child: StrategyLoadingCard(message: 'Memuat template strategi...'),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
        child: StrategyErrorCard(
          title: 'Gagal Memuat Template',
          message: error.toString(),
          onRetry: () => ref.invalidate(strategyTemplatesProvider),
        ),
      ),
      data: (templates) {
        final filtered = selectedCategory == null
            ? templates
            : templates
                .where((t) => t.category.toUpperCase() == selectedCategory)
                .toList(growable: false);

        return ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.md,
          ),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final cat in _categories) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(cat.label),
                        selected: selectedCategory == cat.key,
                        onSelected: (_) {
                          ref
                              .read(selectedTemplateCategoryProvider.notifier)
                              .state = cat.key;
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceElevated,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selectedCategory == cat.key
                              ? AppColors.white
                              : AppColors.textSecondary,
                        ),
                        side: BorderSide(
                          color: selectedCategory == cat.key
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Tidak ada template pada kategori ini.',
                  style: AppTypography.bodySmall,
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final template in filtered) ...[
                _TemplateCard(
                  template: template,
                  onUse: () {
                    ref
                        .read(strategyBuilderProvider.notifier)
                        .loadFromTemplate(template);
                    ref.read(strategyLabTabProvider.notifier).state = 0;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Template "${template.name}" dimuat ke Builder.',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final StrategyTemplateItem template;
  final VoidCallback onUse;

  const _TemplateCard({required this.template, required this.onUse});

  @override
  Widget build(BuildContext context) {
    final parsed = template.toBuilderConfig();
    final entrySummary = parsed.entry.conditions
        .map((c) => c.readableSummary)
        .join(' ${parsed.entry.logic.apiValue} ');
    final exitSummary = parsed.exit.conditions
        .map((c) => c.readableSummary)
        .join(' ${parsed.exit.logic.apiValue} ');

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
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Badge(
                text: template.categoryLabel,
                background: AppColors.primary.withValues(alpha: 0.18),
                foreground: AppColors.primaryLight,
              ),
              _Badge(
                text: template.difficultyLabel,
                background: AppColors.surfaceElevated,
                foreground: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(template.name, style: AppTypography.heading3),
          if (template.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(template.description, style: AppTypography.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aturan Entry: ${entrySummary.isEmpty ? '—' : entrySummary}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aturan Exit: ${exitSummary.isEmpty ? '—' : exitSummary}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onUse,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Text('Gunakan'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Badge({
    required this.text,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
