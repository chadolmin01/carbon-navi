import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/insurance_calculator_service.dart';
import '../../../reward/presentation/providers/reward_provider.dart';
import '../../../reward/presentation/providers/ubi_provider.dart';

/// 대시보드 플로팅 패널 (하단에서 올라오는 형태)
class DashboardFloatingPanel extends ConsumerWidget {
  final VoidCallback onClose;
  final VoidCallback onFullDashboardTap;

  const DashboardFloatingPanel({
    super.key,
    required this.onClose,
    required this.onFullDashboardTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardState = ref.watch(rewardProvider);
    final ubiState = ref.watch(ubiProvider);
    final tier = UBITier.getTierByScore(ubiState.overallScore);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 420),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 헤더
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.accent],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.dashboard_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '내 환경 대시보드',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '이번 달 환경 기여 현황',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: onFullDashboardTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '자세히',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onClose,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // 요약 통계 (가로 4열)
              Row(
                children: [
                  _buildStatCard(
                    icon: Icons.eco,
                    value: '${rewardState.totalCO2SavedKg.toStringAsFixed(1)}',
                    unit: 'kg',
                    label: 'CO2 절감',
                    color: const Color(0xFF10B981),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.stars,
                    value: '${rewardState.totalPoints}',
                    unit: 'P',
                    label: '포인트',
                    color: const Color(0xFF6366F1),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.local_fire_department,
                    value: '${rewardState.currentStreak}',
                    unit: '일',
                    label: '연속',
                    color: const Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.military_tech,
                    value: '${rewardState.badges.length}',
                    unit: '개',
                    label: '배지',
                    color: const Color(0xFFEC4899),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // UBI & 환경 기여 (가로 2열)
              Row(
                children: [
                  // UBI 점수 미니 카드
                  Expanded(
                    child: _buildMiniUBICard(ubiState, tier),
                  ),
                  const SizedBox(width: 12),
                  // 환경 기여 미니 카드
                  Expanded(
                    child: _buildEcoImpactCard(rewardState),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 이번 달 트렌드 요약
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.trending_up, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        const Text(
                          '이번 달 트렌드',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildTrendBar(
                      label: '대중교통',
                      percent: _getTransportPercent(rewardState, true),
                      color: AppColors.accent,
                    ),
                    const SizedBox(height: 8),
                    _buildTrendBar(
                      label: '자가용',
                      percent: _getTransportPercent(rewardState, false),
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 하단 버튼
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticService.selection();
                        onFullDashboardTap();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.accent],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bar_chart, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              '전체 통계',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: onFullDashboardTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history, color: AppColors.primary, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              '활동 기록',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String unit,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 10,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniUBICard(UBIState ubiState, UBITier tier) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getTierColor(tier),
            _getTierColor(tier).withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(tier.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Text(
                tier.koreanName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${ubiState.overallScore}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 4, left: 2),
                child: Text(
                  '점',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEcoImpactCard(RewardState rewardState) {
    // 나무 환산 (20kg CO2 = 1그루)
    final trees = (rewardState.totalCO2SavedKg / 20).floor();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '환경 기여',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('🌳', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 6),
              Text(
                '$trees',
                style: const TextStyle(
                  color: Color(0xFF10B981),
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 4, left: 2),
                child: Text(
                  '그루',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendBar({
    required String label,
    required double percent,
    required Color color,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percent / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${percent.toStringAsFixed(0)}%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  double _getTransportPercent(RewardState rewardState, bool isTransit) {
    final trips = rewardState.recentTrips;
    if (trips.isEmpty) return 0;

    final count = trips.where((t) => t.isTransit == isTransit).length;
    return (count / trips.length) * 100;
  }

  Color _getTierColor(UBITier tier) {
    switch (tier.name) {
      case 'platinum':
        return const Color(0xFF1E40AF);
      case 'gold':
        return const Color(0xFFB45309);
      case 'silver':
        return const Color(0xFF475569);
      case 'bronze':
        return const Color(0xFF92400E);
      case 'standard':
        return const Color(0xFF4B5563);
      case 'basic':
        return const Color(0xFF6B7280);
      case 'starter':
        return const Color(0xFF78716C);
      case 'caution':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF6366F1);
    }
  }
}
