import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class MarketChart extends StatefulWidget {
  const MarketChart({super.key});

  @override
  State<MarketChart> createState() => _MarketChartState();
}

class _MarketChartState extends State<MarketChart> {
  static const _periods = ['1D', '1W', '1M', '3M', '1Y'];

  static const Map<String, List<double>> _chartData = {
    '1D': [30, 34, 31, 39, 36, 44, 41, 48, 45, 55, 51, 59],
    '1W': [35, 32, 39, 36, 44, 41, 47, 43, 52, 49, 58, 62],
    '1M': [25, 30, 28, 37, 34, 42, 39, 48, 45, 54, 51, 62],
    '3M': [20, 27, 24, 34, 31, 39, 36, 46, 43, 53, 49, 63],
    '1Y': [18, 24, 22, 31, 28, 39, 35, 46, 42, 54, 50, 65],
  };

  String _selectedPeriod = '1D';

  @override
  Widget build(BuildContext context) {
    final values = _chartData[_selectedPeriod]!;

    return Column(
      children: [
        _buildPeriodSelector(),

        const SizedBox(height: 16),

        SizedBox(
          height: 115,
          width: double.infinity,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: values.length - 1.0,
              minY: values.reduce((a, b) => a < b ? a : b) - 8,
              maxY: values.reduce((a, b) => a > b ? a : b) + 8,
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineTouchData: const LineTouchData(enabled: false),
              lineBarsData: [
                LineChartBarData(
                  spots: List.generate(
                    values.length,
                    (index) => FlSpot(index.toDouble(), values[index]),
                  ),
                  isCurved: true,
                  curveSmoothness: 0.25,
                  color: AppColors.positive,
                  barWidth: 2.5,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.positive.withValues(alpha: 0.22),
                        AppColors.positive.withValues(alpha: 0.01),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('09:00', style: AppTypography.caption),
            Text('12:00', style: AppTypography.caption),
            Text('15:00', style: AppTypography.caption),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      children: _periods.map((period) {
        final isSelected = _selectedPeriod == period;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedPeriod = period;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 5),
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                period,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.primaryLight
                      : AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
