import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    _navigationTimer = Timer(
      const Duration(milliseconds: 2500),
      _navigateToWelcome,
    );
  }

  void _navigateToWelcome() {
    if (!mounted) return;

    context.go(AppRoutes.welcome);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/stocktech_logo.png',
              width: 76,
              height: 76,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                debugPrint('StockTech logo error: $error');

                return const SizedBox(width: 76, height: 76);
              },
            ),
            const SizedBox(height: 12),
            Text(
              'StockTech',
              style: AppTypography.heading1.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
