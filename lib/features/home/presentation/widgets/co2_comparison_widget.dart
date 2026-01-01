import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// CO2 비교 위젯 - 자동차 vs 대중교통 막대 그래프
class CO2ComparisonWidget extends StatefulWidget {
  final double carCO2Kg;
  final double transitCO2Kg;
  final bool showAnimation;

  const CO2ComparisonWidget({
    super.key,
    required this.carCO2Kg,
    required this.transitCO2Kg,
    this.showAnimation = true,
  });

  @override
  State<CO2ComparisonWidget> createState() => _CO2ComparisonWidgetState();
}

class _CO2ComparisonWidgetState extends State<CO2ComparisonWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    if (widget.showAnimation) {
      _animController.forward();
    } else {
      _animController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final savedKg = widget.carCO2Kg - widget.transitCO2Kg;
    final savedPercent = widget.carCO2Kg > 0
        ? (savedKg / widget.carCO2Kg * 100)
        : 0.0;
    final maxCO2 = widget.carCO2Kg > widget.transitCO2Kg
        ? widget.carCO2Kg
        : widget.transitCO2Kg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.eco,
                color: AppColors.success,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'CO₂ 배출 비교',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (savedKg > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.arrow_downward,
                        color: AppColors.success,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${savedPercent.toStringAsFixed(0)}% 절감',
                        style: TextStyle(
                          color: AppColors.success,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // 자동차 막대
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return _buildCO2Bar(
                label: '자동차',
                icon: Icons.directions_car,
                co2Kg: widget.carCO2Kg,
                maxCO2: maxCO2,
                color: AppColors.error,
                animValue: _animController.value,
              );
            },
          ),

          const SizedBox(height: 12),

          // 대중교통 막대
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return _buildCO2Bar(
                label: '대중교통',
                icon: Icons.directions_transit,
                co2Kg: widget.transitCO2Kg,
                maxCO2: maxCO2,
                color: AppColors.success,
                animValue: _animController.value,
              );
            },
          ),

          const SizedBox(height: 16),

          // 절감 효과 요약
          if (savedKg > 0)
            _buildSavingsInfo(savedKg),
        ],
      ),
    );
  }

  Widget _buildCO2Bar({
    required String label,
    required IconData icon,
    required double co2Kg,
    required double maxCO2,
    required Color color,
    required double animValue,
  }) {
    final barWidth = maxCO2 > 0 ? (co2Kg / maxCO2) : 0.0;

    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              // 배경
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              // 막대
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                height: 24,
                width: double.infinity,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: barWidth * animValue,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color,
                          color.withValues(alpha: 0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 8),
                    child: barWidth > 0.3
                        ? Text(
                            '${(co2Kg * animValue).toStringAsFixed(2)}kg',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              // 작은 막대일 때 외부 라벨
              if (barWidth <= 0.3)
                Positioned(
                  left: barWidth * MediaQuery.of(context).size.width * 0.4 + 8,
                  top: 4,
                  child: Text(
                    '${(co2Kg * animValue).toStringAsFixed(2)}kg',
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSavingsInfo(double savedKg) {
    // 환산 계산
    final treesEquivalent = savedKg / 22 * 12; // 월간 나무 환산
    final fuelLiters = savedKg / 2.31;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: 0.1),
            AppColors.accent.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSavingItem(
              icon: '🌳',
              value: treesEquivalent.toStringAsFixed(1),
              unit: '그루',
              label: '나무 심기',
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: AppColors.divider,
          ),
          Expanded(
            child: _buildSavingItem(
              icon: '⛽',
              value: fuelLiters.toStringAsFixed(2),
              unit: 'L',
              label: '연료 절약',
            ),
          ),
          Container(
            width: 1,
            height: 40,
            color: AppColors.divider,
          ),
          Expanded(
            child: _buildSavingItem(
              icon: '💰',
              value: (savedKg * 100).toStringAsFixed(0),
              unit: 'P',
              label: '포인트',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingItem({
    required String icon,
    required String value,
    required String unit,
    required String label,
  }) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: double.tryParse(value) ?? 0),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOutCubic,
          builder: (context, animValue, child) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  animValue.toStringAsFixed(unit == 'P' ? 0 : (unit == 'L' ? 2 : 1)),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: AppColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

/// 간단한 CO2 비교 인라인 위젯 (경로 카드 내부용)
class CO2ComparisonMini extends StatelessWidget {
  final double carCO2Kg;
  final double transitCO2Kg;

  const CO2ComparisonMini({
    super.key,
    required this.carCO2Kg,
    required this.transitCO2Kg,
  });

  @override
  Widget build(BuildContext context) {
    final savedKg = carCO2Kg - transitCO2Kg;
    final savedPercent = carCO2Kg > 0 ? (savedKg / carCO2Kg * 100) : 0.0;

    if (savedKg <= 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: 0.15),
            AppColors.accent.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.eco,
            color: AppColors.success,
            size: 14,
          ),
          const SizedBox(width: 4),
          Text(
            '자동차 대비 ${savedPercent.toStringAsFixed(0)}% 절감',
            style: TextStyle(
              color: AppColors.success,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
