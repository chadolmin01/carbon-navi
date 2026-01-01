import 'package:flutter/material.dart';

import '../../core/constants/badges.dart';
import '../../core/theme/app_theme.dart';

/// 배지 카드 위젯
class BadgeCard extends StatelessWidget {
  final UserBadge userBadge;
  final VoidCallback? onTap;
  final bool showProgress;

  const BadgeCard({
    super.key,
    required this.userBadge,
    this.onTap,
    this.showProgress = true,
  });

  @override
  Widget build(BuildContext context) {
    final badge = BadgeDefinitions.getBadge(userBadge.type);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: userBadge.isUnlocked
              ? badge.color.withValues(alpha: 0.1)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: userBadge.isUnlocked
              ? Border.all(color: badge.color.withValues(alpha: 0.3), width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 배지 아이콘
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: userBadge.isUnlocked
                    ? badge.color
                    : Colors.grey[300],
                shape: BoxShape.circle,
              ),
              child: Icon(
                badge.icon,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(height: 6),

            // 배지 이름
            Text(
              badge.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: userBadge.isUnlocked
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // 진행률 또는 잠금 상태
            if (showProgress && !userBadge.isUnlocked) ...[
              const SizedBox(height: 4),
              SizedBox(
                height: 4,
                child: LinearProgressIndicator(
                  value: userBadge.progress,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(badge.color),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${userBadge.currentProgress}/${badge.requirement}',
                style: TextStyle(
                  fontSize: 9,
                  color: AppColors.textTertiary,
                ),
              ),
            ],

            if (userBadge.isUnlocked) ...[
              const SizedBox(height: 2),
              Icon(
                Icons.check_circle,
                color: badge.color,
                size: 14,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 배지 미니 아이콘 (홈 화면용)
class BadgeMiniIcon extends StatelessWidget {
  final UserBadge userBadge;
  final double size;

  const BadgeMiniIcon({
    super.key,
    required this.userBadge,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final badge = BadgeDefinitions.getBadge(userBadge.type);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: userBadge.isUnlocked ? badge.color : Colors.grey[300],
        shape: BoxShape.circle,
        boxShadow: userBadge.isUnlocked
            ? [
                BoxShadow(
                  color: badge.color.withValues(alpha: 0.3),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Icon(
        badge.icon,
        color: Colors.white,
        size: size * 0.5,
      ),
    );
  }
}

/// 배지 리스트 (가로 스크롤)
class BadgeHorizontalList extends StatelessWidget {
  final List<UserBadge> badges;
  final String? title;
  final VoidCallback? onViewAll;

  const BadgeHorizontalList({
    super.key,
    required this.badges,
    this.title,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title!,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (onViewAll != null)
                  TextButton(
                    onPressed: onViewAll,
                    child: const Text('전체보기'),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: 130,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: badges.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(right: index < badges.length - 1 ? 12 : 0),
                child: SizedBox(
                  width: 100,
                  child: BadgeCard(
                    userBadge: badges[index],
                    showProgress: true,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 획득한 배지 그리드
class UnlockedBadgesGrid extends StatelessWidget {
  final List<UserBadge> badges;

  const UnlockedBadgesGrid({
    super.key,
    required this.badges,
  });

  @override
  Widget build(BuildContext context) {
    final unlockedBadges = badges.where((b) => b.isUnlocked).toList();

    if (unlockedBadges.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 48,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: 12),
            Text(
              '아직 획득한 배지가 없어요',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '활동을 시작해서 배지를 모아보세요!',
              style: TextStyle(
                color: AppColors.textTertiary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: unlockedBadges.map((badge) {
        return BadgeMiniIcon(userBadge: badge);
      }).toList(),
    );
  }
}
