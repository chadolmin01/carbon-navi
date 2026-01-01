import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../shared/services/mock_route_service.dart';
import '../../../reward/presentation/providers/reward_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

/// 좌측 플로팅 메뉴 버튼
class FloatingMenuButton extends StatefulWidget {
  final VoidCallback onRewardTap;
  final VoidCallback onSettingsTap;
  final VoidCallback? onDashboardTap;
  final VoidCallback? onMenuToggle;
  final bool isPanelOpen; // 패널이 열려있는지 여부

  const FloatingMenuButton({
    super.key,
    required this.onRewardTap,
    required this.onSettingsTap,
    this.onDashboardTap,
    this.onMenuToggle,
    this.isPanelOpen = false,
  });

  @override
  State<FloatingMenuButton> createState() => _FloatingMenuButtonState();
}

class _FloatingMenuButtonState extends State<FloatingMenuButton>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _animController;
  late Animation<double> _expandAnimation;
  late Animation<double> _rotateAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _expandAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _rotateAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticService.selection();

    // 패널이 열려있으면 패널만 닫고 메뉴는 열지 않음
    if (widget.isPanelOpen) {
      widget.onMenuToggle?.call();
      return;
    }

    // 메뉴 닫을 때 패널들도 닫기
    if (_isExpanded) {
      widget.onMenuToggle?.call();
    }
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animController.forward();
      } else {
        _animController.reverse();
      }
    });
  }

  void _onMenuItemTap(VoidCallback callback) {
    HapticService.light();
    // 메뉴 아이템 클릭 시 메뉴만 접기 (패널 닫기 안 함)
    setState(() {
      _isExpanded = false;
      _animController.reverse();
    });
    callback();
  }

  void _closePanelOnly() {
    HapticService.selection();
    // 패널만 닫기 (메뉴는 열지 않음)
    widget.onMenuToggle?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 확장 메뉴 아이템들
        ScaleTransition(
          scale: _expandAnimation,
          alignment: Alignment.bottomLeft,
          child: FadeTransition(
            opacity: _expandAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 설정 버튼
                _FloatingMenuItem(
                  icon: Icons.settings_outlined,
                  label: '설정',
                  onTap: () => _onMenuItemTap(widget.onSettingsTap),
                  delay: 0.2,
                  animation: _expandAnimation,
                ),
                const SizedBox(height: 8),
                // 대시보드 버튼
                _FloatingMenuItem(
                  icon: Icons.dashboard_rounded,
                  label: '대시보드',
                  onTap: () => _onMenuItemTap(widget.onDashboardTap ?? () {}),
                  delay: 0.1,
                  animation: _expandAnimation,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 8),
                // 리워드 버튼
                _FloatingMenuItem(
                  icon: Icons.stars_rounded,
                  label: '리워드',
                  onTap: () => _onMenuItemTap(widget.onRewardTap),
                  delay: 0.0,
                  animation: _expandAnimation,
                  isPrimary: true,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),

        // 메인 토글 버튼 (패널 열려있으면 닫기 버튼으로 표시)
        GestureDetector(
          onTap: widget.isPanelOpen ? _closePanelOnly : _toggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: (_isExpanded || widget.isPanelOpen) ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: (_isExpanded || widget.isPanelOpen)
                      ? AppColors.primary.withValues(alpha: 0.4)
                      : Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: widget.isPanelOpen
                ? const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 24,
                  )
                : RotationTransition(
                    turns: _rotateAnimation,
                    child: Icon(
                      _isExpanded ? Icons.close : Icons.menu,
                      color: _isExpanded ? Colors.white : AppColors.primary,
                      size: 24,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _FloatingMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double delay;
  final Animation<double> animation;
  final bool isPrimary;
  final Color? color;

  const _FloatingMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.delay,
    required this.animation,
    this.isPrimary = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary ? AppColors.primary : (color != null ? color! : Colors.white);
    final fgColor = isPrimary || color != null ? Colors.white : AppColors.primary;
    final textColor = isPrimary || color != null ? Colors.white : AppColors.textPrimary;

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-0.5, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      )),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: (isPrimary || color != null)
                    ? bgColor.withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: fgColor,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 리워드 플로팅 패널
class RewardFloatingPanel extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onShopTap;
  final VoidCallback onFullRewardTap;

  const RewardFloatingPanel({
    super.key,
    required this.onClose,
    required this.onShopTap,
    required this.onFullRewardTap,
  });

  @override
  ConsumerState<RewardFloatingPanel> createState() => _RewardFloatingPanelState();
}

class _RewardFloatingPanelState extends ConsumerState<RewardFloatingPanel> {
  bool _showBadges = false;
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    final rewardState = ref.watch(rewardProvider);

    return Container(
      width: 340,
      constraints: const BoxConstraints(maxHeight: 520),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 10),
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
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.stars_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '내 리워드',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onFullRewardTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '전체보기',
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

              // 포인트 카드
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.darkGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '보유 포인트',
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.trending_up, size: 12, color: AppColors.accent),
                              const SizedBox(width: 4),
                              Text(
                                'Lv.${(rewardState.totalPoints / 500).floor() + 1}',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: rewardState.totalPoints),
                          duration: const Duration(milliseconds: 800),
                          builder: (context, value, child) {
                            return Text(
                              '$value',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                              ),
                            );
                          },
                        ),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4, left: 4),
                          child: Text(
                            'P',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // 다음 레벨까지
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '다음 레벨까지',
                              style: TextStyle(color: Colors.white54, fontSize: 10),
                            ),
                            Text(
                              '${500 - (rewardState.totalPoints % 500)}P',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // 레벨 프로그레스 바
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (rewardState.totalPoints % 500) / 500,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildMiniStat('이번 달', '+${rewardState.monthlyEarnedPoints}P'),
                        const SizedBox(width: 12),
                        _buildMiniStat('CO₂ 절감', '${rewardState.totalCO2SavedKg.toStringAsFixed(1)}kg'),
                        const SizedBox(width: 12),
                        _buildMiniStat('연속', '${rewardState.currentStreak}일'),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 배지 섹션 (확장 가능)
              _buildExpandableSection(
                title: '획득 배지',
                icon: Icons.military_tech,
                isExpanded: _showBadges,
                onToggle: () => setState(() => _showBadges = !_showBadges),
                trailing: '${rewardState.badges.length}개',
                child: _buildBadgesContent(rewardState.badges),
              ),

              const SizedBox(height: 8),

              // 히스토리 섹션 (확장 가능)
              _buildExpandableSection(
                title: '최근 활동',
                icon: Icons.history,
                isExpanded: _showHistory,
                onToggle: () => setState(() => _showHistory = !_showHistory),
                trailing: '${rewardState.recentTrips.length}건',
                child: _buildHistoryContent(rewardState.recentTrips),
              ),

              const SizedBox(height: 16),

              // 버튼 그룹
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.onShopTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.storefront, color: Colors.white, size: 18),
                            const SizedBox(width: 6),
                            const Text(
                              '포인트샵',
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
                      onTap: widget.onFullRewardTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.emoji_events, color: AppColors.primary, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              '랭킹보기',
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

  Widget _buildBadgesContent(List<EcoBadge> badges) {
    if (badges.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: Text(
            '아직 획득한 배지가 없어요',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: badges.take(6).map((badge) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getBadgeIcon(badge.type),
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                Text(
                  badge.name,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _getBadgeIcon(String type) {
    switch (type) {
      case 'eco_starter':
        return Icons.eco;
      case 'co2_saver':
        return Icons.cloud_outlined;
      case 'streak':
        return Icons.local_fire_department;
      case 'distance':
        return Icons.route;
      default:
        return Icons.stars;
    }
  }

  Widget _buildHistoryContent(List<MockTripHistory> trips) {
    if (trips.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: Text(
            '최근 주행 기록이 없어요',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        children: trips.take(3).map((trip) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.directions_car,
                    size: 18,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${trip.distanceKm.toStringAsFixed(1)}km 주행',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${trip.co2Kg.toStringAsFixed(2)}kg CO₂ 절감',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '+${trip.points}P',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMiniStat(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 10),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 설정 플로팅 패널
class SettingsFloatingPanel extends ConsumerStatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onFullSettingsTap;

  const SettingsFloatingPanel({
    super.key,
    required this.onClose,
    required this.onFullSettingsTap,
  });

  @override
  ConsumerState<SettingsFloatingPanel> createState() => _SettingsFloatingPanelState();
}

class _SettingsFloatingPanelState extends ConsumerState<SettingsFloatingPanel> {
  bool _showVehicleInfo = false;
  bool _showCO2Goal = false;
  bool _showNotifications = true;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);

    return Container(
      width: 340,
      constraints: const BoxConstraints(maxHeight: 520),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 10),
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
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.settings, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '빠른 설정',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onFullSettingsTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '전체설정',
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

              // 사용자 프로필 카드
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settings.userName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            settings.userEmail,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.eco, size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            'ECO',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 차량 정보 섹션 (확장 가능)
              _buildExpandableSection(
                title: '차량 정보',
                icon: Icons.directions_car,
                isExpanded: _showVehicleInfo,
                onToggle: () => setState(() => _showVehicleInfo = !_showVehicleInfo),
                trailing: settings.vehicleModel,
                child: _buildVehicleInfoContent(settings),
              ),

              const SizedBox(height: 8),

              // CO2 목표 섹션 (확장 가능)
              _buildExpandableSection(
                title: 'CO₂ 절감 목표',
                icon: Icons.track_changes,
                isExpanded: _showCO2Goal,
                onToggle: () => setState(() => _showCO2Goal = !_showCO2Goal),
                trailing: '${settings.monthlyCO2Goal.toInt()}kg/월',
                child: _buildCO2GoalContent(settings, settingsNotifier),
              ),

              const SizedBox(height: 8),

              // 알림 설정 섹션 (확장 가능)
              _buildExpandableSection(
                title: '알림 설정',
                icon: Icons.notifications_outlined,
                isExpanded: _showNotifications,
                onToggle: () => setState(() => _showNotifications = !_showNotifications),
                trailing: settings.pushNotifications ? 'ON' : 'OFF',
                child: _buildNotificationContent(settings, settingsNotifier),
              ),

              const SizedBox(height: 16),

              // 빠른 액션 버튼들
              Row(
                children: [
                  Expanded(
                    child: _buildQuickAction(
                      icon: Icons.help_outline,
                      label: '도움말',
                      onTap: () {},
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildQuickAction(
                      icon: Icons.info_outline,
                      label: '앱 정보',
                      onTap: () {},
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildQuickAction(
                      icon: Icons.feedback_outlined,
                      label: '피드백',
                      onTap: () {},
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

  Widget _buildVehicleInfoContent(UserSettings settings) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            _buildInfoRow(Icons.directions_car, '차량 모델', settings.vehicleModel),
            const Divider(height: 16),
            _buildInfoRow(Icons.local_gas_station, '연료 타입', settings.fuelTypeName),
            const Divider(height: 16),
            _buildInfoRow(Icons.straighten, '차량 크기', settings.vehicleSizeName),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCO2GoalContent(UserSettings settings, SettingsNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '월간 CO₂ 절감 목표',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${settings.monthlyCO2Goal.toInt()}kg',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: AppColors.surfaceVariant,
                thumbColor: AppColors.primary,
                overlayColor: AppColors.primary.withValues(alpha: 0.2),
                trackHeight: 4,
              ),
              child: Slider(
                value: settings.monthlyCO2Goal,
                min: 5,
                max: 50,
                divisions: 9,
                onChanged: (value) {
                  notifier.setMonthlyCO2Goal(value);
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('5kg', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                Text('50kg', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.eco, size: 16, color: AppColors.success),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '목표 달성 시 보너스 포인트 2배!',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationContent(UserSettings settings, SettingsNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            _buildToggleItem(
              icon: Icons.notifications_active_outlined,
              label: '푸시 알림',
              description: '주행 리마인더, 리워드 알림',
              value: settings.pushNotifications,
              onChanged: (v) => notifier.setPushNotifications(v),
            ),
            const Divider(height: 16),
            _buildToggleItem(
              icon: Icons.tips_and_updates_outlined,
              label: '에코 드라이빙 팁',
              description: '실시간 주행 피드백',
              value: settings.ecoDrivingTips,
              onChanged: (v) => notifier.setEcoDrivingTips(v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem({
    required IconData icon,
    required String label,
    required String description,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: value ? AppColors.primary : AppColors.textSecondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Transform.scale(
          scale: 0.8,
          child: Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticService.light();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
