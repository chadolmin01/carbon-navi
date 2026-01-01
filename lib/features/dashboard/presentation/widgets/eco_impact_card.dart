import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// 환경 기여 시각화 카드
class EcoImpactCard extends StatefulWidget {
  final double totalCO2SavedKg;

  const EcoImpactCard({
    super.key,
    required this.totalCO2SavedKg,
  });

  @override
  State<EcoImpactCard> createState() => _EcoImpactCardState();
}

class _EcoImpactCardState extends State<EcoImpactCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 2000),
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
    // 환산 계산
    // 나무 1그루가 연간 약 22kg CO2 흡수
    final treesEquivalent = widget.totalCO2SavedKg / 22 * 12; // 월간 기준
    // 휘발유 1리터 연소 시 약 2.31kg CO2 배출
    final fuelLiters = widget.totalCO2SavedKg / 2.31;
    // 자동차 km당 약 0.12kg CO2 배출 (한국 평균)
    final carKm = widget.totalCO2SavedKg / 0.12;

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.public,
                  color: AppColors.success,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '환경 기여 효과',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '당신의 노력이 만든 변화',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return Column(
                children: [
                  _buildImpactRow(
                    icon: '🌳',
                    value: treesEquivalent * _animController.value,
                    unit: '그루',
                    description: '나무 심기와 같아요',
                    color: const Color(0xFF4CAF50),
                  ),
                  const SizedBox(height: 16),
                  _buildImpactRow(
                    icon: '⛽',
                    value: fuelLiters * _animController.value,
                    unit: '리터',
                    description: '휘발유 절약',
                    color: const Color(0xFFFF9800),
                  ),
                  const SizedBox(height: 16),
                  _buildImpactRow(
                    icon: '🚗',
                    value: carKm * _animController.value,
                    unit: 'km',
                    description: '자동차 주행 절감',
                    color: const Color(0xFF2196F3),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          // 시각적 나무 표현
          _buildTreeVisualization(treesEquivalent),
        ],
      ),
    );
  }

  Widget _buildImpactRow({
    required String icon,
    required double value,
    required String unit,
    required String description,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: value),
                      duration: const Duration(milliseconds: 1500),
                      curve: Curves.easeOutCubic,
                      builder: (context, animValue, child) {
                        return Text(
                          animValue.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 4),
                    Text(
                      unit,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: color.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeVisualization(double trees) {
    final treeCount = trees.clamp(0, 10).toInt();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF87CEEB).withValues(alpha: 0.3), // 하늘
            const Color(0xFF90EE90).withValues(alpha: 0.3), // 잔디
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            '내가 심은 나무 숲 🌲',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                treeCount > 0 ? treeCount : 1,
                (index) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 500 + index * 100),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            '🌳',
                            style: TextStyle(
                              fontSize: 28 + (index % 3) * 4.0,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
          if (trees > 10)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '+${(trees - 10).toStringAsFixed(0)}그루 더!',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
