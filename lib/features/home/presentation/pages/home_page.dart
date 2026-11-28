import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

import '../widgets/ai_sentiment_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/market_news_section.dart';
import '../widgets/market_summary_card.dart';
import '../widgets/stock_search_bar.dart';
import '../widgets/top_movers_section.dart';

class HomePage extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.lg,
            AppSpacing.pageHorizontal,
            AppSpacing.xxxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DashboardHeader(
                onProfileTap: () {
                  context.push(AppRoutes.profile);
                },
                onNotificationTap: () {
                  _showComingSoon(context);
                },
              ),

              const SizedBox(height: AppSpacing.xl),

              StockSearchBar(
                onTap: () {
                  context.go(AppRoutes.market);
                },
              ),

              const SizedBox(height: AppSpacing.sectionGap),

              const MarketSummaryCard(),

              const SizedBox(height: AppSpacing.sectionGap),

              const TopMoversSection(),

              const SizedBox(height: AppSpacing.sectionGap),

              AiSentimentCard(
                onTap: () {
                  context.go(AppRoutes.aiAnalysis);
                },
              ),

              const SizedBox(height: AppSpacing.sectionGap),

              const MarketNewsSection(),

              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }
}
