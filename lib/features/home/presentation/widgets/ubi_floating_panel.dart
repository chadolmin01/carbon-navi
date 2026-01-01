import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/insurance_calculator_service.dart';
import '../../../reward/presentation/providers/ubi_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

/// UBI 플로팅 패널 (하단에서 올라오는 형태)
class UBIFloatingPanel extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onFullUBITap;

  const UBIFloatingPanel({
    super.key,
    required this.onClose,
    required this.onFullUBITap,
  });

  @override
  ConsumerState<UBIFloatingPanel> createState() => _UBIFloatingPanelState();
}

class _UBIFloatingPanelState extends ConsumerState<UBIFloatingPanel> {
  bool _showDiscountDetails = false;

  @override
  Widget build(BuildContext context) {
    final ubiState = ref.watch(ubiProvider);
    final settings = ref.watch(settingsProvider);
    final tier = UBITier.getTierByScore(ubiState.overallScore);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 480),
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
                      color: _getTierColor(tier).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(tier.icon, style: const TextStyle(fontSize: 22)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'UBI 보험',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${settings.vehicleModel} · ${settings.vehiclePlateNumber ?? ""}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onFullUBITap,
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
                    onTap: widget.onClose,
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

              // 점수 & 할인 카드 (가로 2열)
              Row(
                children: [
                  // 종합점수 카드
                  Expanded(
                    child: _buildScoreCard(ubiState, tier),
                  ),
                  const SizedBox(width: 12),
                  // 할인율 카드
                  Expanded(
                    child: _buildDiscountCard(ubiState, tier),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 세부 점수 (가로 3열)
              Row(
                children: [
                  Expanded(
                    child: _buildMiniScoreChip(
                      '안전',
                      ubiState.safetyScore,
                      Icons.shield_outlined,
                      const Color(0xFF3B82F6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniScoreChip(
                      '친환경',
                      ubiState.ecoScore,
                      Icons.eco_outlined,
                      const Color(0xFF10B981),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildMiniScoreChip(
                      '일관성',
                      ubiState.consistencyScore,
                      Icons.trending_up,
                      const Color(0xFF8B5CF6),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 할인 상세 (확장 가능)
              _buildExpandableSection(
                title: '할인 상세',
                icon: Icons.receipt_long_outlined,
                isExpanded: _showDiscountDetails,
                onToggle: () => setState(() => _showDiscountDetails = !_showDiscountDetails),
                trailing: '${ubiState.insuranceCalc?.discountItems.where((i) => i.isApplied).length ?? 0}개 적용',
                child: _buildDiscountDetailsContent(ubiState),
              ),

              const SizedBox(height: 16),

              // 빠른 통계 (가로 4열)
              Row(
                children: [
                  _buildQuickStat('주행', '${ubiState.recentTrips.length}회', Icons.route),
                  const SizedBox(width: 8),
                  _buildQuickStat('연속', '${ubiState.streakDays}일', Icons.local_fire_department),
                  const SizedBox(width: 8),
                  _buildQuickStat('절감', '${ubiState.totalCo2SavedKg.toStringAsFixed(0)}kg', Icons.eco),
                  const SizedBox(width: 8),
                  _buildQuickStat('포인트', '${ubiState.totalPoints}P', Icons.stars),
                ],
              ),

              const SizedBox(height: 16),

              // 하단 버튼
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.onFullUBITap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_getTierColor(tier), _getTierColor(tier).withValues(alpha: 0.8)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.analytics_outlined, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              '상세 분석',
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
                      onTap: () {
                        // 주행 기록 페이지로 이동
                        widget.onFullUBITap();
                      },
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
                              '주행기록',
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

  Widget _buildScoreCard(UBIState ubiState, UBITier tier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getTierColor(tier),
            _getTierColor(tier).withValues(alpha: 0.7),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tier.koreanName,
                  style: const TextStyle(
                    color: Colors.white,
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
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: ubiState.overallScore),
                duration: const Duration(milliseconds: 800),
                builder: (context, value, child) {
                  return Text(
                    '$value',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 6, left: 2),
                child: Text(
                  '점',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Text(
            '종합 점수',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountCard(UBIState ubiState, UBITier tier) {
    final discount = ubiState.totalDiscountRate;
    final savings = ubiState.insuranceCalc?.savingsAmount ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937),
        borderRadius: BorderRadius.circular(16),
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
                  '할인 적용중',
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
              Text(
                discount > 0 ? '-${discount.toStringAsFixed(0)}' : '${discount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Color(0xFF10B981),
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 6, left: 2),
                child: Text(
                  '%',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(
            '월 ${(savings / 10000).toStringAsFixed(1)}만원 절감',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniScoreChip(String label, int score, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: color.withValues(alpha: 0.8),
                  ),
                ),
                Text(
                  '$score',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required String trailing,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              HapticService.selection();
              onToggle();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    trailing,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: child,
            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscountDetailsContent(UBIState ubiState) {
    if (ubiState.insuranceCalc == null) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Center(child: Text('할인 정보를 불러오는 중...')),
      );
    }

    final items = ubiState.insuranceCalc!.discountItems;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: items.map((item) {
          final isApplied = item.isApplied;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isApplied
                  ? const Color(0xFF10B981).withValues(alpha: 0.1)
                  : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isApplied
                    ? const Color(0xFF10B981).withValues(alpha: 0.3)
                    : const Color(0xFFD1D5DB),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isApplied ? Icons.check_circle : Icons.lock_outline,
                  size: 14,
                  color: isApplied ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 6),
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isApplied ? const Color(0xFF065F46) : const Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  item.rate > 0 ? '+${item.rate.toStringAsFixed(0)}%' : '${item.rate.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isApplied ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _getTierColor(UBITier tier) {
    // 가시성 개선된 색상
    switch (tier.name) {
      case 'platinum':
        return const Color(0xFF1E40AF); // 진한 파란색
      case 'gold':
        return const Color(0xFFB45309); // 진한 골드
      case 'silver':
        return const Color(0xFF475569); // 진한 실버
      case 'bronze':
        return const Color(0xFF92400E); // 진한 브론즈
      case 'standard':
        return const Color(0xFF4B5563); // 그레이
      case 'basic':
        return const Color(0xFF6B7280); // 라이트 그레이
      case 'starter':
        return const Color(0xFF78716C); // 웜 그레이
      case 'caution':
        return const Color(0xFFDC2626); // 레드
      default:
        return const Color(0xFF6366F1); // 기본 인디고
    }
  }
}
