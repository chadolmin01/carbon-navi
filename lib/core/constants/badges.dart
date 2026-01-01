import 'package:flutter/material.dart';

/// 배지 정의
enum BadgeType {
  /// 첫 대중교통 이용
  firstTransit,

  /// 첫 경로 비교
  firstRouteCompare,

  /// 7일 연속 사용
  streak7Days,

  /// 30일 연속 사용
  streak30Days,

  /// CO₂ 10kg 절감
  co2Saver10,

  /// CO₂ 50kg 절감
  co2Saver50,

  /// 대중교통 10회 이용
  transitMaster10,

  /// 대중교통 50회 이용
  transitMaster50,

  /// 에코 점수 90점 달성
  ecoScore90,

  /// 1000 포인트 적립
  points1000,
}

/// 배지 정보
class Badge {
  final BadgeType type;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final int requirement;
  final String requirementUnit;

  const Badge({
    required this.type,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.requirement,
    required this.requirementUnit,
  });

  /// 배지 ID
  String get id => type.name;
}

/// 배지 정의 목록
class BadgeDefinitions {
  BadgeDefinitions._();

  static const List<Badge> all = [
    Badge(
      type: BadgeType.firstTransit,
      name: '첫 발걸음',
      description: '첫 대중교통 이용',
      icon: Icons.directions_transit,
      color: Color(0xFF4ECDC4),
      requirement: 1,
      requirementUnit: '회',
    ),
    Badge(
      type: BadgeType.firstRouteCompare,
      name: '비교왕',
      description: '첫 경로 비교 완료',
      icon: Icons.compare_arrows,
      color: Color(0xFF1A73E8),
      requirement: 1,
      requirementUnit: '회',
    ),
    Badge(
      type: BadgeType.streak7Days,
      name: '꾸준함의 시작',
      description: '7일 연속 앱 사용',
      icon: Icons.local_fire_department,
      color: Color(0xFFFF6B6B),
      requirement: 7,
      requirementUnit: '일',
    ),
    Badge(
      type: BadgeType.streak30Days,
      name: '습관의 힘',
      description: '30일 연속 앱 사용',
      icon: Icons.whatshot,
      color: Color(0xFFFF4500),
      requirement: 30,
      requirementUnit: '일',
    ),
    Badge(
      type: BadgeType.co2Saver10,
      name: '탄소 지킴이',
      description: 'CO₂ 10kg 절감',
      icon: Icons.eco,
      color: Color(0xFF10B981),
      requirement: 10,
      requirementUnit: 'kg',
    ),
    Badge(
      type: BadgeType.co2Saver50,
      name: '지구 수호자',
      description: 'CO₂ 50kg 절감',
      icon: Icons.public,
      color: Color(0xFF059669),
      requirement: 50,
      requirementUnit: 'kg',
    ),
    Badge(
      type: BadgeType.transitMaster10,
      name: '대중교통 러버',
      description: '대중교통 10회 이용',
      icon: Icons.commute,
      color: Color(0xFF14B8A6),
      requirement: 10,
      requirementUnit: '회',
    ),
    Badge(
      type: BadgeType.transitMaster50,
      name: '대중교통 마스터',
      description: '대중교통 50회 이용',
      icon: Icons.emoji_transportation,
      color: Color(0xFF0D9488),
      requirement: 50,
      requirementUnit: '회',
    ),
    Badge(
      type: BadgeType.ecoScore90,
      name: '에코 드라이버',
      description: '에코 점수 90점 달성',
      icon: Icons.stars,
      color: Color(0xFFFFD700),
      requirement: 90,
      requirementUnit: '점',
    ),
    Badge(
      type: BadgeType.points1000,
      name: '포인트 헌터',
      description: '1,000 포인트 적립',
      icon: Icons.monetization_on,
      color: Color(0xFF7C4DFF),
      requirement: 1000,
      requirementUnit: 'P',
    ),
  ];

  /// 배지 타입으로 배지 정보 가져오기
  static Badge getBadge(BadgeType type) {
    return all.firstWhere((b) => b.type == type);
  }
}

/// 사용자 배지 현황
class UserBadge {
  final BadgeType type;
  final bool isUnlocked;
  final int currentProgress;
  final DateTime? unlockedAt;

  const UserBadge({
    required this.type,
    this.isUnlocked = false,
    this.currentProgress = 0,
    this.unlockedAt,
  });

  /// 진행률 (0.0 ~ 1.0)
  double get progress {
    final badge = BadgeDefinitions.getBadge(type);
    return (currentProgress / badge.requirement).clamp(0.0, 1.0);
  }

  /// 진행률 퍼센트
  int get progressPercent => (progress * 100).toInt();

  UserBadge copyWith({
    bool? isUnlocked,
    int? currentProgress,
    DateTime? unlockedAt,
  }) {
    return UserBadge(
      type: type,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      currentProgress: currentProgress ?? this.currentProgress,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }
}
