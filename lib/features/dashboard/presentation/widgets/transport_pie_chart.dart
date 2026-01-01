import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/mock_route_service.dart';

/// 교통수단 비율 파이 차트
class TransportPieChart extends StatefulWidget {
  final List<MockMonthlyStats> monthlyStats;

  const TransportPieChart({
    super.key,
    required this.monthlyStats,
  });

  @override
  State<TransportPieChart> createState() => _TransportPieChartState();
}

class _TransportPieChartState extends State<TransportPieChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  int touchedIndex = -1;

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
    // 통계 계산
    int totalTransit = 0;
    int totalCar = 0;

    for (final stat in widget.monthlyStats) {
      totalTransit += stat.transitTripCount;
      totalCar += stat.carTripCount;
    }

    final total = totalTransit + totalCar;
    final transitPercent = total > 0 ? (totalTransit / total * 100) : 50.0;
    final carPercent = total > 0 ? (totalCar / total * 100) : 50.0;

    // 도보/자전거 추정 (대중교통의 30%)
    final walkBikePercent = transitPercent * 0.3;
    final adjustedTransitPercent = transitPercent * 0.7;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '교통수단 이용 비율',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '최근 ${widget.monthlyStats.length}개월 기준',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              // 파이 차트
              Expanded(
                flex: 3,
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (context, child) {
                    return SizedBox(
                      height: 180,
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (event, response) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  touchedIndex = -1;
                                  return;
                                }
                                touchedIndex = response.touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          sectionsSpace: 3,
                          centerSpaceRadius: 40,
                          sections: _buildSections(
                            carPercent,
                            adjustedTransitPercent,
                            walkBikePercent,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 범례
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLegendItem(
                      color: AppColors.primary,
                      label: '자동차',
                      percent: carPercent,
                      isSelected: touchedIndex == 0,
                    ),
                    const SizedBox(height: 12),
                    _buildLegendItem(
                      color: AppColors.accent,
                      label: '대중교통',
                      percent: adjustedTransitPercent,
                      isSelected: touchedIndex == 1,
                    ),
                    const SizedBox(height: 12),
                    _buildLegendItem(
                      color: AppColors.success,
                      label: '도보/자전거',
                      percent: walkBikePercent,
                      isSelected: touchedIndex == 2,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // CO2 배출 비교
          _buildCO2Comparison(carPercent, adjustedTransitPercent, walkBikePercent),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildSections(
    double carPercent,
    double transitPercent,
    double walkBikePercent,
  ) {
    final animValue = _animController.value;

    return [
      // 자동차
      PieChartSectionData(
        value: carPercent * animValue,
        color: AppColors.primary,
        radius: touchedIndex == 0 ? 65 : 55,
        title: touchedIndex == 0 ? '${carPercent.toStringAsFixed(0)}%' : '',
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        badgeWidget: touchedIndex == 0
            ? _buildBadge(Icons.directions_car, AppColors.primary)
            : null,
        badgePositionPercentageOffset: 1.3,
      ),
      // 대중교통
      PieChartSectionData(
        value: transitPercent * animValue,
        color: AppColors.accent,
        radius: touchedIndex == 1 ? 65 : 55,
        title: touchedIndex == 1 ? '${transitPercent.toStringAsFixed(0)}%' : '',
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        badgeWidget: touchedIndex == 1
            ? _buildBadge(Icons.directions_transit, AppColors.accent)
            : null,
        badgePositionPercentageOffset: 1.3,
      ),
      // 도보/자전거
      PieChartSectionData(
        value: walkBikePercent * animValue,
        color: AppColors.success,
        radius: touchedIndex == 2 ? 65 : 55,
        title: touchedIndex == 2 ? '${walkBikePercent.toStringAsFixed(0)}%' : '',
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        badgeWidget: touchedIndex == 2
            ? _buildBadge(Icons.directions_walk, AppColors.success)
            : null,
        badgePositionPercentageOffset: 1.3,
      ),
    ];
  }

  Widget _buildBadge(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required double percent,
    required bool isSelected,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? color.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: isSelected
            ? Border.all(color: color.withValues(alpha: 0.3))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? color : AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${percent.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? color : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCO2Comparison(
    double carPercent,
    double transitPercent,
    double walkBikePercent,
  ) {
    // CO2 배출량 추정 (상대적)
    // 자동차: 120g/km, 대중교통: 30g/km, 도보/자전거: 0g/km
    final carCO2 = carPercent * 120;
    final transitCO2 = transitPercent * 30;
    final walkCO2 = walkBikePercent * 0;
    final totalCO2 = carCO2 + transitCO2 + walkCO2;

    // 친환경 비율 (자동차 제외)
    final ecoPercent = transitPercent + walkBikePercent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                const Text(
                  '친환경 이동 비율',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: ecoPercent),
                  duration: const Duration(milliseconds: 1500),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Text(
                      '${value.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: AppColors.divider,
          ),
          Expanded(
            child: Column(
              children: [
                const Text(
                  'CO₂ 절감 기여도',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: totalCO2 > 0 ? ((12000 - totalCO2) / 12000 * 100) : 0),
                  duration: const Duration(milliseconds: 1500),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Text(
                      '${value.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
