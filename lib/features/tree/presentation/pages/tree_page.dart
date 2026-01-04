import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../driving/presentation/providers/driver_grade_provider.dart';
import '../../../reward/presentation/providers/mission_provider.dart';
import '../providers/tree_provider.dart';
import '../providers/decoration_provider.dart';

/// 나무 키우기 페이지
class TreePage extends ConsumerStatefulWidget {
  const TreePage({super.key});

  @override
  ConsumerState<TreePage> createState() => _TreePageState();
}

class _TreePageState extends ConsumerState<TreePage>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _rotateController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final treeState = ref.watch(treeProvider);
    final missionState = ref.watch(missionProvider);
    final driverState = ref.watch(driverGradeProvider);
    final decorState = ref.watch(decorationProvider);

    // 배경 색상 적용
    final bgColors = decorState.equippedBackground.colors;

    return Scaffold(
      backgroundColor: bgColors[0],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // 헤더
              _buildHeader(treeState),

              // 나무 메인 영역
              _buildTreeSection(treeState, decorState),

              // 통계 카드들
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildStatsRow(treeState),
                    const SizedBox(height: 16),
                    // UBI 연계 카드
                    _buildUBIConnectionCard(driverState, treeState),
                    const SizedBox(height: 16),
                    // 오늘의 미션
                    _buildDailyMissionCard(missionState),
                    const SizedBox(height: 16),
                    _buildActivityCard(treeState),
                    const SizedBox(height: 16),
                    _buildAchievementsCard(treeState),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TreeState treeState) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFF10B981), const Color(0xFF059669)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.park, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '내 환경 나무',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  '${treeState.stageName} (${treeState.stageIndex + 1}/${TreeStages.totalStages})',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // 3가지 아이템 카운터
          Row(
            children: [
              _buildItemBadge('💧', '${treeState.waterDrops}', const Color(0xFF3B82F6)),
              const SizedBox(width: 6),
              _buildItemBadge('🌿', '${treeState.fertilizer}', const Color(0xFF10B981)),
              const SizedBox(width: 6),
              _buildItemBadge('☀️', '${treeState.sunlight.toInt()}%', const Color(0xFFF59E0B)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemBadge(String emoji, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeSection(TreeState treeState, DecorationState decorState) {
    final potColor = decorState.equippedPot.color;
    final hasEffect = decorState.equippedEffect != EffectType.none;
    final isNightBg = decorState.equippedBackground == BackgroundType.night;
    final textColor = isNightBg ? Colors.white : const Color(0xFF10B981);
    final subTextColor = isNightBg ? Colors.white70 : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: decorState.equippedBackground.colors,
        ),
      ),
      child: Column(
        children: [
          // 메인 나무 원형
          Stack(
            alignment: Alignment.center,
            children: [
              // 효과: 반짝이
              if (decorState.equippedEffect == EffectType.sparkle)
                ...List.generate(8, (i) => _buildSparkle(i)),

              // 효과: 반딧불
              if (decorState.equippedEffect == EffectType.firefly)
                ...List.generate(6, (i) => _buildFirefly(i)),

              // 효과: 무지개
              if (decorState.equippedEffect == EffectType.rainbow)
                _buildRainbowArc(),

              // 회전하는 외곽 게이지 (현재 단계 내 진행률)
              AnimatedBuilder(
                animation: _rotateController,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _rotateController.value * 2 * math.pi,
                    child: CustomPaint(
                      size: const Size(260, 260),
                      painter: _ProgressRingPainter(
                        progress: treeState.progressPercent / 100,
                        backgroundColor: isNightBg
                            ? Colors.white24
                            : const Color(0xFFD1FAE5),
                        progressColor: const Color(0xFF10B981),
                      ),
                    ),
                  );
                },
              ),

              // 펄스 애니메이션 원
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: Container(
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: isNightBg
                              ? [Colors.indigo.shade900, Colors.indigo.shade800]
                              : [Colors.white, const Color(0xFFD1FAE5)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: hasEffect
                                ? const Color(0xFFF59E0B).withValues(alpha: 0.3)
                                : const Color(0xFF10B981).withValues(alpha: 0.2),
                            blurRadius: hasEffect ? 40 : 30,
                            spreadRadius: hasEffect ? 8 : 5,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // 나무 이모지 & 정보
              GestureDetector(
                onTap: () => _onTreeTap(treeState),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      treeState.stageEmoji,
                      style: const TextStyle(fontSize: 80),
                    ),
                    // 화분 표시
                    Container(
                      width: 60,
                      height: 24,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            potColor,
                            potColor.withValues(alpha: 0.7),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                          bottomLeft: Radius.circular(12),
                          bottomRight: Radius.circular(12),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: potColor.withValues(alpha: 0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${treeState.progressPercent.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    Text(
                      treeState.stageName,
                      style: TextStyle(
                        fontSize: 14,
                        color: subTextColor,
                      ),
                    ),
                    // 보너스 표시
                    if (treeState.pointMultiplier > 1.0) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '보너스 x${treeState.pointMultiplier.toStringAsFixed(1)}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3가지 성장 아이템 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 물주기 버튼
                _buildActionButton(
                  emoji: '💧',
                  label: '물주기',
                  subLabel: '+5%',
                  count: treeState.waterDrops,
                  color: const Color(0xFF3B82F6),
                  enabled: treeState.waterDrops > 0,
                  onTap: () {
                    HapticService.medium();
                    ref.read(treeProvider.notifier).waterTree();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('💧 물을 주었어요! +5% 성장'),
                        backgroundColor: Color(0xFF3B82F6),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                // 비료 버튼
                _buildActionButton(
                  emoji: '🌿',
                  label: '비료주기',
                  subLabel: '+10%',
                  count: treeState.fertilizer,
                  color: const Color(0xFF10B981),
                  enabled: treeState.fertilizer > 0,
                  onTap: () {
                    HapticService.medium();
                    ref.read(treeProvider.notifier).useFertilizer();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('🌿 비료를 주었어요! +10% 성장'),
                        backgroundColor: Color(0xFF10B981),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                // 햇볕 게이지
                _buildSunlightGauge(treeState.sunlight),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 다음 단계 안내 및 혜택 정보
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.arrow_upward, size: 16, color: Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    Text(
                      '다음 단계까지 ${treeState.expToNextStage.toStringAsFixed(0)} EXP',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 현재 단계 혜택
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildBenefitChip('💧', '물 x${treeState.waterBonus.toStringAsFixed(1)}'),
                    _buildBenefitChip('🌿', '비료 x${treeState.fertilizerBonus.toStringAsFixed(1)}'),
                    _buildBenefitChip('🎁', '출석 +${treeState.dailyWaterDropReward}💧'),
                  ],
                ),
                const SizedBox(height: 10),
                // 구매하러 가기 버튼
                GestureDetector(
                  onTap: () {
                    HapticService.selection();
                    context.push('/reward-shop');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shopping_bag, size: 14, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          '아이템 구매하기',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_ios, size: 10, color: Colors.white70),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(TreeState treeState) {
    return Row(
      children: [
        _buildStatCard(
          icon: Icons.eco,
          value: treeState.totalCO2Saved.toStringAsFixed(1),
          unit: 'kg',
          label: 'CO₂ 절감',
          color: const Color(0xFF10B981),
        ),
        const SizedBox(width: 10),
        _buildStatCard(
          icon: Icons.directions_transit,
          value: '${treeState.transitTrips}',
          unit: '회',
          label: '대중교통',
          color: const Color(0xFF3B82F6),
        ),
        const SizedBox(width: 10),
        _buildStatCard(
          icon: Icons.local_fire_department,
          value: '${treeState.consecutiveDays}',
          unit: '일',
          label: '연속',
          color: const Color(0xFFF59E0B),
        ),
      ],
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                Text(
                  unit,
                  style: TextStyle(
                    fontSize: 11,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyMissionCard(MissionState missionState) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.task_alt, color: Color(0xFF3B82F6), size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                '오늘의 미션',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${missionState.completedCount}/${missionState.totalCount} 완료',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 미션 목록
          ...missionState.missions.take(3).map((mission) => _buildMissionItem(mission)),
          if (missionState.missions.length > 3) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                '+${missionState.missions.length - 3}개 더보기',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMissionItem(UserMission mission) {
    final def = mission.definition;
    final isCompleted = mission.isCompleted;
    final isClaimed = mission.isRewardClaimed;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCompleted
            ? const Color(0xFF10B981).withValues(alpha: 0.05)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCompleted
              ? const Color(0xFF10B981).withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          // 체크 아이콘
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCompleted ? const Color(0xFF10B981) : const Color(0xFFE2E8F0),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCompleted ? Icons.check : Icons.circle_outlined,
              size: 16,
              color: isCompleted ? Colors.white : const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(width: 12),

          // 미션 정보
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  def.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isCompleted ? const Color(0xFF10B981) : const Color(0xFF1E293B),
                    decoration: isClaimed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                if (!isCompleted)
                  // 진행 바
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: mission.progress,
                            backgroundColor: const Color(0xFFE2E8F0),
                            valueColor: const AlwaysStoppedAnimation(Color(0xFF3B82F6)),
                            minHeight: 4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${mission.currentCount}/${def.targetCount}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // 보상
          GestureDetector(
            onTap: isCompleted && !isClaimed ? () => _claimMissionReward(mission) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isClaimed
                    ? const Color(0xFFE2E8F0)
                    : isCompleted
                        ? const Color(0xFF10B981)
                        : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isClaimed ? '완료' : def.rewardText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isClaimed
                      ? const Color(0xFF94A3B8)
                      : isCompleted
                          ? Colors.white
                          : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _claimMissionReward(UserMission mission) {
    HapticService.success();
    final def = mission.definition;

    // 보상 지급
    if (def.waterDropReward > 0) {
      ref.read(treeProvider.notifier).addWaterDrops(def.waterDropReward);
    }
    if (def.fertilizerReward > 0) {
      ref.read(treeProvider.notifier).addFertilizer(def.fertilizerReward);
    }

    // 미션 완료 처리
    ref.read(missionProvider.notifier).claimReward(mission.type);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${def.rewardText} 보상을 받았어요!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildActivityCard(TreeState treeState) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.show_chart, color: Color(0xFF6366F1), size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                '이번 주 활동',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 활동 바 차트
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildDayBar('월', 0.6, true),
              _buildDayBar('화', 0.8, true),
              _buildDayBar('수', 0.4, true),
              _buildDayBar('목', 0.9, true),
              _buildDayBar('금', 0.7, true),
              _buildDayBar('토', 0.5, false),
              _buildDayBar('일', 0.3, false),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayBar(String day, double height, bool isTransit) {
    return Column(
      children: [
        Container(
          width: 28,
          height: 60 * height,
          decoration: BoxDecoration(
            color: isTransit
                ? const Color(0xFF10B981)
                : const Color(0xFF94A3B8).withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          day,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildAchievementsCard(TreeState treeState) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.emoji_events, color: Color(0xFFF59E0B), size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                '달성한 업적',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              Text(
                '${treeState.achievements.length}개',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFFF59E0B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...treeState.achievements.map((a) => _buildAchievementChip(a)),
              _buildAchievementChip('연속 7일', locked: true),
              _buildAchievementChip('탄소 마스터', locked: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementChip(String label, {bool locked = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: locked
            ? const Color(0xFFF1F5F9)
            : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: locked
              ? const Color(0xFFE2E8F0)
              : const Color(0xFFF59E0B).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!locked) const Text('⭐ ', style: TextStyle(fontSize: 12)),
          if (locked) const Text('🔒 ', style: TextStyle(fontSize: 12)),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: locked ? const Color(0xFF94A3B8) : const Color(0xFF92400E),
            ),
          ),
        ],
      ),
    );
  }

  void _onTreeTap(TreeState treeState) {
    HapticService.light();
    // 나무 터치 시 간단한 피드백
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${treeState.stageEmoji} ${treeState.stageName}가 자라고 있어요!'),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildActionButton({
    required String emoji,
    required String label,
    required String subLabel,
    required int count,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: enabled
              ? LinearGradient(
                  colors: [color, color.withValues(alpha: 0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: enabled ? null : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: enabled ? 0.3 : 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: enabled ? Colors.white : const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: enabled ? Colors.white : const Color(0xFF94A3B8),
              ),
            ),
            Text(
              subLabel,
              style: TextStyle(
                fontSize: 9,
                color: enabled ? Colors.white.withValues(alpha: 0.8) : const Color(0xFFCBD5E1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitChip(String emoji, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD1FAE5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(0xFF059669),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunlightGauge(double sunlight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFF59E0B), const Color(0xFFEAB308)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('☀️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              SizedBox(
                width: 40,
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: sunlight / 100,
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            '햇볕',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          Text(
            '${sunlight.toInt()}%',
            style: TextStyle(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  /// UBI 연계 카드 (운전자 등급 & 보험 혜택)
  Widget _buildUBIConnectionCard(DriverState driverState, TreeState treeState) {
    final gradeInfo = driverState.gradeInfo;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1E40AF).withValues(alpha: 0.1),
            const Color(0xFF3B82F6).withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield, color: Color(0xFF3B82F6), size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                'UBI 보험 연계',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: gradeInfo.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(gradeInfo.emoji, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      gradeInfo.name,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: gradeInfo.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 연계 정보
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // 첫 번째 줄: 나무 → 보험 연결
                Row(
                  children: [
                    // 나무 단계
                    Expanded(
                      child: Row(
                        children: [
                          Text(treeState.stageEmoji, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  treeState.stageName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                Text(
                                  'x${treeState.pointMultiplier.toStringAsFixed(1)} 포인트',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 화살표
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 14,
                        color: Color(0xFF10B981),
                      ),
                    ),
                    // 보험 혜택
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.savings, size: 16, color: Color(0xFF10B981)),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${gradeInfo.insuranceDiscount.toInt()}% 할인',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '월 ${(driverState.estimatedMonthlyDiscount / 1000).toStringAsFixed(0)}천원 절약',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 12),

                // 두 번째 줄: 에코 운전 보너스 설명
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('☀️', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 4),
                          Text(
                            '+${gradeInfo.sunlightBonus.toInt()}% 햇볕',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '에코 운전 시 햇볕 보너스가 적용됩니다',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 팁
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Text('💡', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '나무를 키울수록 보험료 할인율이 높아져요!',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.brown[700],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 효과: 반짝이 위젯
  Widget _buildSparkle(int index) {
    final random = math.Random(index);
    final angle = random.nextDouble() * 2 * math.pi;
    final distance = 100.0 + random.nextDouble() * 40;
    final size = 4.0 + random.nextDouble() * 4;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final opacity = (math.sin(_pulseController.value * math.pi * 2 + index) + 1) / 2;
        return Transform.translate(
          offset: Offset(
            math.cos(angle) * distance,
            math.sin(angle) * distance,
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: opacity * 0.8),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: opacity * 0.5),
                  blurRadius: 6,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 효과: 반딧불 위젯
  Widget _buildFirefly(int index) {
    final random = math.Random(index * 3);
    final startAngle = random.nextDouble() * 2 * math.pi;
    final distance = 80.0 + random.nextDouble() * 50;

    return AnimatedBuilder(
      animation: _rotateController,
      builder: (context, child) {
        final angle = startAngle + _rotateController.value * math.pi * 2 * (index.isEven ? 1 : -1);
        final opacity = (math.sin(_rotateController.value * math.pi * 4 + index) + 1) / 2;
        return Transform.translate(
          offset: Offset(
            math.cos(angle) * distance,
            math.sin(angle) * distance * 0.6,
          ),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF84CC16).withValues(alpha: opacity * 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF84CC16).withValues(alpha: opacity * 0.6),
                  blurRadius: 10,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 효과: 무지개 아크
  Widget _buildRainbowArc() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Opacity(
          opacity: 0.3 + _pulseController.value * 0.2,
          child: CustomPaint(
            size: const Size(280, 140),
            painter: _RainbowPainter(),
          ),
        );
      },
    );
  }
}

/// 무지개 페인터
class _RainbowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue,
      Colors.indigo,
      Colors.purple,
    ];

    for (int i = 0; i < colors.length; i++) {
      final paint = Paint()
        ..color = colors[i].withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;

      final radius = size.width / 2 - (i * 6);
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(size.width / 2, size.height),
          radius: radius,
        ),
        math.pi,
        math.pi,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 원형 진행률 페인터
class _ProgressRingPainter extends CustomPainter {
  final double progress;
  final Color backgroundColor;
  final Color progressColor;

  _ProgressRingPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeWidth = 8.0;

    // 배경 원
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // 진행률 원
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    // 점들 (장식)
    final dotPaint = Paint()
      ..color = progressColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final dotRadius = i % 3 == 0 ? 4.0 : 2.0;
      final x = center.dx + (radius + 15) * math.cos(angle);
      final y = center.dy + (radius + 15) * math.sin(angle);
      canvas.drawCircle(Offset(x, y), dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
