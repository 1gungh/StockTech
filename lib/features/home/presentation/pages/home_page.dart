import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

import '../widgets/ai_sentiment_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/ai_insights_section.dart';
import '../widgets/market_news_section.dart';
import '../widgets/market_summary_card.dart';
import '../widgets/stock_search_bar.dart';
import '../widgets/top_movers_section.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../market/presentation/providers/market_providers.dart';
import '../../../profile/domain/entities/user_profile.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur ini sedang dalam pengembangan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authControllerProvider).user;
    final initials = computeAvatarInitials(authUser?.displayName);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryLight,
          onRefresh: () async {
            await Future.wait([
              ref.refresh(marketSummaryProvider.future),
              ref.refresh(marketSentimentProvider.future),
              ref.refresh(marketMoversProvider('gainers').future),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.md,
              AppSpacing.pageHorizontal,
              AppSpacing.xxxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DashboardHeader(
                  initials: initials,
                  onProfileTap: () {
                    context.push(AppRoutes.profile);
                  },
                  onNotificationTap: () {
                    _showComingSoon(context);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                StockSearchBar(
                  onTap: () {
                    context.go(AppRoutes.market);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                const MarketSummaryCard(),
                const SizedBox(height: AppSpacing.xl),
                const TopMoversSection(),
                const SizedBox(height: AppSpacing.xl),
                AiSentimentCard(
                  onTap: () {
                    context.go(AppRoutes.aiAnalysis);
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                const AiInsightsSection(),
                const SizedBox(height: AppSpacing.xl),
                const MarketNewsSection(),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
