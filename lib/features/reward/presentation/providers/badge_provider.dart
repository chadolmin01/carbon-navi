import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/badges.dart';

/// 배지 상태
class BadgeState {
  final List<UserBadge> badges;
  final bool isLoading;

  const BadgeState({
    this.badges = const [],
    this.isLoading = true,
  });

  BadgeState copyWith({
    List<UserBadge>? badges,
    bool? isLoading,
  }) {
    return BadgeState(
      badges: badges ?? this.badges,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  /// 획득한 배지 목록
  List<UserBadge> get unlockedBadges =>
      badges.where((b) => b.isUnlocked).toList();

  /// 미획득 배지 목록
  List<UserBadge> get lockedBadges =>
      badges.where((b) => !b.isUnlocked).toList();

  /// 전체 배지 수
  int get totalBadges => badges.length;

  /// 획득한 배지 수
  int get unlockedCount => unlockedBadges.length;
}

/// 배지 Provider
class BadgeNotifier extends StateNotifier<BadgeState> {
  BadgeNotifier() : super(const BadgeState()) {
    _loadBadges();
  }

  /// SharedPreferences에서 배지 로드
  Future<void> _loadBadges() async {
    final prefs = await SharedPreferences.getInstance();

    // 모든 배지 타입에 대해 사용자 배지 생성
    final badges = BadgeType.values.map((type) {
      final isUnlocked = prefs.getBool('badge_${type.name}_unlocked') ?? false;
      final progress = prefs.getInt('badge_${type.name}_progress') ?? 0;
      final unlockedAtMillis = prefs.getInt('badge_${type.name}_unlocked_at');

      return UserBadge(
        type: type,
        isUnlocked: isUnlocked,
        currentProgress: progress,
        unlockedAt: unlockedAtMillis != null
            ? DateTime.fromMillisecondsSinceEpoch(unlockedAtMillis)
            : null,
      );
    }).toList();

    // Mock 데이터: 몇 개의 배지를 기본으로 획득 상태로 설정
    final mockBadges = badges.map((badge) {
      switch (badge.type) {
        case BadgeType.firstTransit:
          return badge.copyWith(isUnlocked: true, currentProgress: 1, unlockedAt: DateTime.now().subtract(const Duration(days: 5)));
        case BadgeType.firstRouteCompare:
          return badge.copyWith(isUnlocked: true, currentProgress: 1, unlockedAt: DateTime.now().subtract(const Duration(days: 3)));
        case BadgeType.streak7Days:
          return badge.copyWith(currentProgress: 5); // 5일째
        case BadgeType.co2Saver10:
          return badge.copyWith(currentProgress: 7); // 7kg
        case BadgeType.transitMaster10:
          return badge.copyWith(currentProgress: 4); // 4회
        case BadgeType.points1000:
          return badge.copyWith(currentProgress: 650); // 650P
        default:
          return badge;
      }
    }).toList();

    state = state.copyWith(
      badges: mockBadges,
      isLoading: false,
    );
  }

  /// 배지 저장
  Future<void> _saveBadge(UserBadge badge) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('badge_${badge.type.name}_unlocked', badge.isUnlocked);
    await prefs.setInt('badge_${badge.type.name}_progress', badge.currentProgress);
    if (badge.unlockedAt != null) {
      await prefs.setInt('badge_${badge.type.name}_unlocked_at', badge.unlockedAt!.millisecondsSinceEpoch);
    }
  }

  /// 배지 진행도 업데이트
  Future<bool> updateProgress(BadgeType type, int progress) async {
    final index = state.badges.indexWhere((b) => b.type == type);
    if (index == -1) return false;

    final badge = state.badges[index];
    final badgeDef = BadgeDefinitions.getBadge(type);

    // 이미 획득한 배지는 업데이트하지 않음
    if (badge.isUnlocked) return false;

    final newProgress = progress;
    final isNowUnlocked = newProgress >= badgeDef.requirement;

    final updatedBadge = badge.copyWith(
      currentProgress: newProgress,
      isUnlocked: isNowUnlocked,
      unlockedAt: isNowUnlocked ? DateTime.now() : null,
    );

    final newBadges = List<UserBadge>.from(state.badges);
    newBadges[index] = updatedBadge;
    state = state.copyWith(badges: newBadges);

    await _saveBadge(updatedBadge);

    return isNowUnlocked; // 새로 획득했으면 true 반환
  }

  /// 진행도 증가
  Future<bool> incrementProgress(BadgeType type, {int amount = 1}) async {
    final badge = state.badges.firstWhere(
      (b) => b.type == type,
      orElse: () => UserBadge(type: type),
    );
    return updateProgress(type, badge.currentProgress + amount);
  }

  /// 배지 직접 획득
  Future<void> unlockBadge(BadgeType type) async {
    final badgeDef = BadgeDefinitions.getBadge(type);
    await updateProgress(type, badgeDef.requirement);
  }

  /// 배지 데이터 새로고침
  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _loadBadges();
  }
}

/// Badge StateNotifierProvider
final badgeProvider = StateNotifierProvider<BadgeNotifier, BadgeState>((ref) {
  return BadgeNotifier();
});

/// 특정 배지 Provider
final userBadgeProvider = Provider.family<UserBadge?, BadgeType>((ref, type) {
  final badges = ref.watch(badgeProvider).badges;
  try {
    return badges.firstWhere((b) => b.type == type);
  } catch (_) {
    return null;
  }
});

/// 획득한 배지 목록 Provider
final unlockedBadgesProvider = Provider<List<UserBadge>>((ref) {
  return ref.watch(badgeProvider).unlockedBadges;
});

/// 배지 획득률 Provider
final badgeCompletionRateProvider = Provider<double>((ref) {
  final state = ref.watch(badgeProvider);
  if (state.totalBadges == 0) return 0;
  return state.unlockedCount / state.totalBadges;
});
