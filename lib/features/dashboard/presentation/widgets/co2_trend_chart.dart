import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/mock_route_service.dart';

/// CO2 절감 트렌드 차트 위젯
class CO2TrendChart extends StatefulWidget {
  final List<MockMonthlyStats> monthlyStats;
  final bool showWeekly;

  const CO2TrendChart({
    super.key,
    required this.monthlyStats,
    required this.showWeekly,
  });

  @override
  State<CO2TrendChart> createState() => _CO2TrendChartState();
}

class _CO2TrendChartState extends State<CO2TrendChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  int? touchedIndex;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.showWeekly ? _generateWeeklyData() : _generateMonthlyData();
    final maxY = data.isEmpty ? 10.0 : data.map((e) => e.y).reduce((a, b) => a > b ? a : b) * 1.3;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxY / 4,
              getDrawingHorizontalLine: (value) {
                return FlLine(
                  color: AppColors.divider,
                  strokeWidth: 1,
                  dashArray: [5, 5],
                );
              },
            ),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    return _buildBottomTitle(value.toInt());
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: maxY / 4,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      '${value.toStringAsFixed(0)}kg',
                      style: TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 10,
                      ),
                    );
                  },
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            borderData: FlBorderData(show: false),
            minX: 0,
            maxX: (data.length - 1).toDouble(),
            minY: 0,
            maxY: maxY,
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (touchedSpot) => AppColors.primary,
                tooltipRoundedRadius: 12,
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    return LineTooltipItem(
                      '${spot.y.toStringAsFixed(1)}kg',
                      const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }).toList();
                },
              ),
              touchCallback: (event, response) {
                if (response?.lineBarSpots != null && response!.lineBarSpots!.isNotEmpty) {
                  setState(() {
                    touchedIndex = response.lineBarSpots!.first.spotIndex;
                  });
                } else {
                  setState(() {
                    touchedIndex = null;
                  });
                }
              },
              handleBuiltInTouches: true,
            ),
            lineBarsData: [
              // 실제 데이터 라인
              LineChartBarData(
                spots: data
                    .asMap()
                    .entries
                    .map((e) => FlSpot(
                          e.key.toDouble(),
                          e.value.y * _animController.value,
                        ))
                    .toList(),
                isCurved: true,
                curveSmoothness: 0.3,
                color: AppColors.accent,
                barWidth: 3,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) {
                    final isTouch = index == touchedIndex;
                    return FlDotCirclePainter(
                      radius: isTouch ? 6 : 4,
                      color: Colors.white,
                      strokeWidth: 2,
                      strokeColor: AppColors.accent,
                    );
                  },
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.accent.withValues(alpha: 0.3),
                      AppColors.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // 목표선 (점선)
              LineChartBarData(
                spots: List.generate(
                  data.length,
                  (index) => FlSpot(index.toDouble(), maxY * 0.7),
                ),
                isCurved: false,
                color: AppColors.textTertiary.withValues(alpha: 0.5),
                barWidth: 1,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
                dashArray: [5, 5],
              ),
            ],
          ),
          duration: const Duration(milliseconds: 300),
        );
      },
    );
  }

  Widget _buildBottomTitle(int index) {
    String text;

    if (widget.showWeekly) {
      final days = ['월', '화', '수', '목', '금', '토', '일'];
      if (index >= 0 && index < days.length) {
        text = days[index];
      } else {
        text = '';
      }
    } else {
      final stats = widget.monthlyStats;
      if (index >= 0 && index < stats.length) {
        text = '${stats[index].month.month}월';
      } else {
        text = '';
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  List<_ChartPoint> _generateWeeklyData() {
    // 주간 데이터 (최근 7일)
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(7, (index) {
      final base = 2.0 + (random + index * 1000) % 8;
      return _ChartPoint(y: base);
    });
  }

  List<_ChartPoint> _generateMonthlyData() {
    // 월간 데이터
    if (widget.monthlyStats.isEmpty) {
      return List.generate(6, (index) => _ChartPoint(y: 5.0 + index * 2));
    }

    return widget.monthlyStats.map((stat) {
      return _ChartPoint(y: stat.totalCO2SavedKg);
    }).toList();
  }
}

class _ChartPoint {
  final double y;

  _ChartPoint({required this.y});
}
