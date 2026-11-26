import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class BenefitItem extends StatelessWidget {
  final String title;

  const BenefitItem({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, color: AppColors.positive, size: 19),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: AppTypography.body.copyWith(fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }
}
