import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class DashboardHeader extends StatelessWidget {
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationTap;
  final String initials;

  const DashboardHeader({
    super.key,
    required this.onProfileTap,
    required this.onNotificationTap,
    this.initials = 'IN',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          key: const Key('home_profile_avatar'),
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF31D6CF), Color(0xFF7169FF)],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTypography.heading3.copyWith(
                color: AppColors.background,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/stocktech_logo.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.primaryLight,
                    size: 34,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'StockTech',
                  style: AppTypography.heading3.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: onNotificationTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          icon: const Icon(Icons.notifications_none_rounded, size: 21),
        ),
      ],
    );
  }
}
