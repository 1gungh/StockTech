import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stocktech/core/theme/app_colors.dart';
import 'package:stocktech/core/theme/app_theme.dart';

void main() {
  group('StockTech Design System', () {
    testWidgets('renders application theme correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(child: Text('StockTech Design System')),
          ),
        ),
      );

      expect(find.text('StockTech Design System'), findsOneWidget);

      final context = tester.element(find.text('StockTech Design System'));

      expect(Theme.of(context).scaffoldBackgroundColor, AppColors.background);
    });
  });
}
