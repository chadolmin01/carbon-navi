/// 보험료 할인 계산 서비스
/// UBI 점수 기반 보험료 할인율 및 예상 절감액을 계산합니다.
library;

import 'ubi_scoring_service.dart';

/// 보험 유형
enum InsuranceType {
  comprehensive,  // 종합보험
  liability,      // 책임보험
  collision,      // 충돌보험
}

/// 할인 항목
class DiscountItem {
  final String name;
  final String description;
  final double rate;        // 할인율 (%)
  final bool isApplied;     // 적용 여부
  final String? requirement; // 적용 조건

  DiscountItem({
    required this.name,
    required this.description,
    required this.rate,
    required this.isApplied,
    this.requirement,
  });
}

/// 보험료 계산 결과
class InsuranceCalculation {
  final double originalPremium;      // 원래 보험료
  final double discountedPremium;    // 할인된 보험료
  final double totalDiscountRate;    // 총 할인율
  final double savingsAmount;        // 절감액
  final List<DiscountItem> discountItems; // 할인 항목들
  final String tier;                 // UBI 등급
  final int ubiScore;               // UBI 점수
  final String nextTierRequirement; // 다음 등급 조건

  InsuranceCalculation({
    required this.originalPremium,
    required this.discountedPremium,
    required this.totalDiscountRate,
    required this.savingsAmount,
    required this.discountItems,
    required this.tier,
    required this.ubiScore,
    required this.nextTierRequirement,
  });

  /// 연간 절감액
  double get annualSavings => savingsAmount * 12;

  /// 다음 등급까지 필요 점수
  int get pointsToNextTier {
    if (ubiScore >= 95) return 0;
    if (ubiScore >= 90) return 95 - ubiScore;
    if (ubiScore >= 85) return 90 - ubiScore;
    if (ubiScore >= 80) return 85 - ubiScore;
    if (ubiScore >= 75) return 80 - ubiScore;
    if (ubiScore >= 70) return 75 - ubiScore;
    return 70 - ubiScore;
  }
}

/// UBI 등급 정보
class UBITier {
  final String name;
  final String koreanName;
  final int minScore;
  final int maxScore;
  final double baseDiscountRate;
  final int colorValue;
  final String icon;

  const UBITier({
    required this.name,
    required this.koreanName,
    required this.minScore,
    required this.maxScore,
    required this.baseDiscountRate,
    required this.colorValue,
    required this.icon,
  });

  static const List<UBITier> tiers = [
    UBITier(
      name: 'Platinum',
      koreanName: '플래티넘',
      minScore: 95,
      maxScore: 100,
      baseDiscountRate: 30.0,
      colorValue: 0xFFE5E4E2,
      icon: '💎',
    ),
    UBITier(
      name: 'Gold',
      koreanName: '골드',
      minScore: 90,
      maxScore: 94,
      baseDiscountRate: 25.0,
      colorValue: 0xFFFFD700,
      icon: '🥇',
    ),
    UBITier(
      name: 'Silver',
      koreanName: '실버',
      minScore: 85,
      maxScore: 89,
      baseDiscountRate: 20.0,
      colorValue: 0xFFC0C0C0,
      icon: '🥈',
    ),
    UBITier(
      name: 'Bronze',
      koreanName: '브론즈',
      minScore: 80,
      maxScore: 84,
      baseDiscountRate: 15.0,
      colorValue: 0xFFCD7F32,
      icon: '🥉',
    ),
    UBITier(
      name: 'Green',
      koreanName: '그린',
      minScore: 75,
      maxScore: 79,
      baseDiscountRate: 10.0,
      colorValue: 0xFF10B981,
      icon: '🌿',
    ),
    UBITier(
      name: 'Blue',
      koreanName: '블루',
      minScore: 70,
      maxScore: 74,
      baseDiscountRate: 5.0,
      colorValue: 0xFF3B82F6,
      icon: '🔵',
    ),
    UBITier(
      name: 'Standard',
      koreanName: '스탠다드',
      minScore: 60,
      maxScore: 69,
      baseDiscountRate: 0.0,
      colorValue: 0xFF6B7280,
      icon: '⚪',
    ),
    UBITier(
      name: 'Caution',
      koreanName: '주의',
      minScore: 0,
      maxScore: 59,
      baseDiscountRate: -5.0,
      colorValue: 0xFFEF4444,
      icon: '⚠️',
    ),
  ];

  static UBITier getTierByScore(int score) {
    for (final tier in tiers) {
      if (score >= tier.minScore && score <= tier.maxScore) {
        return tier;
      }
    }
    return tiers.last;
  }
}

/// 보험료 계산 서비스
class InsuranceCalculatorService {
  /// 월 보험료 계산
  static InsuranceCalculation calculatePremium({
    required double basePremium,
    required int ubiScore,
    required int totalTrips,
    required double totalDistanceKm,
    required double transitRatio,   // 대중교통 이용 비율 (0-1)
    required int streakDays,        // 연속 이용일
    required double totalCo2SavedKg,
    InsuranceType type = InsuranceType.comprehensive,
  }) {
    final discountItems = <DiscountItem>[];
    double totalDiscountRate = 0;

    // 1. UBI 점수 기반 할인
    final tier = UBITier.getTierByScore(ubiScore);
    final ubiDiscount = tier.baseDiscountRate;
    discountItems.add(DiscountItem(
      name: 'UBI 점수 할인',
      description: '${tier.koreanName} 등급 (${ubiScore}점)',
      rate: ubiDiscount,
      isApplied: true,
    ));
    totalDiscountRate += ubiDiscount;

    // 2. 대중교통 이용 보너스 (최대 5%)
    final transitBonus = (transitRatio * 5).clamp(0.0, 5.0);
    discountItems.add(DiscountItem(
      name: '친환경 교통 보너스',
      description: '대중교통 이용률 ${(transitRatio * 100).round()}%',
      rate: transitBonus,
      isApplied: transitBonus > 0,
      requirement: transitBonus == 0 ? '대중교통을 이용하면 추가 할인!' : null,
    ));
    totalDiscountRate += transitBonus;

    // 3. 연속 이용 보너스 (최대 5%)
    double streakBonus = 0;
    if (streakDays >= 30) {
      streakBonus = 5.0;
    } else if (streakDays >= 14) {
      streakBonus = 3.0;
    } else if (streakDays >= 7) {
      streakBonus = 1.5;
    }
    discountItems.add(DiscountItem(
      name: '연속 이용 보너스',
      description: '$streakDays일 연속 이용',
      rate: streakBonus,
      isApplied: streakBonus > 0,
      requirement: streakBonus == 0 ? '7일 연속 이용 시 1.5% 할인!' : null,
    ));
    totalDiscountRate += streakBonus;

    // 4. CO2 절감 보너스 (최대 3%)
    double co2Bonus = 0;
    if (totalCo2SavedKg >= 50) {
      co2Bonus = 3.0;
    } else if (totalCo2SavedKg >= 20) {
      co2Bonus = 2.0;
    } else if (totalCo2SavedKg >= 10) {
      co2Bonus = 1.0;
    }
    discountItems.add(DiscountItem(
      name: 'CO₂ 절감 보너스',
      description: '${totalCo2SavedKg.toStringAsFixed(1)}kg 절감',
      rate: co2Bonus,
      isApplied: co2Bonus > 0,
      requirement: co2Bonus == 0 ? '10kg 절감 시 1% 추가 할인!' : null,
    ));
    totalDiscountRate += co2Bonus;

    // 5. 주행 거리 할인 (마일리지 할인, 최대 5%)
    double mileageDiscount = 0;
    if (totalDistanceKm < 500) {
      mileageDiscount = 5.0;
    } else if (totalDistanceKm < 1000) {
      mileageDiscount = 3.0;
    } else if (totalDistanceKm < 1500) {
      mileageDiscount = 1.0;
    }
    discountItems.add(DiscountItem(
      name: '마일리지 할인',
      description: '월 ${totalDistanceKm.round()}km 주행',
      rate: mileageDiscount,
      isApplied: mileageDiscount > 0,
    ));
    totalDiscountRate += mileageDiscount;

    // 6. 안전운전 보너스 (무사고 - 가정)
    if (ubiScore >= 85) {
      discountItems.add(DiscountItem(
        name: '안전운전 보너스',
        description: '안전한 운전 습관 유지',
        rate: 2.0,
        isApplied: true,
      ));
      totalDiscountRate += 2.0;
    }

    // 총 할인율 제한 (최대 50%)
    totalDiscountRate = totalDiscountRate.clamp(-10.0, 50.0);

    // 할인된 보험료 계산
    final discountedPremium = basePremium * (1 - totalDiscountRate / 100);
    final savingsAmount = basePremium - discountedPremium;

    // 다음 등급 조건
    String nextTierReq = '';
    final nextTierIdx = UBITier.tiers.indexWhere((t) => t.name == tier.name) - 1;
    if (nextTierIdx >= 0) {
      final nextTier = UBITier.tiers[nextTierIdx];
      nextTierReq = '${nextTier.koreanName} 등급까지 ${nextTier.minScore - ubiScore}점 필요';
    } else {
      nextTierReq = '최고 등급 달성!';
    }

    return InsuranceCalculation(
      originalPremium: basePremium,
      discountedPremium: discountedPremium,
      totalDiscountRate: totalDiscountRate,
      savingsAmount: savingsAmount,
      discountItems: discountItems,
      tier: tier.koreanName,
      ubiScore: ubiScore,
      nextTierRequirement: nextTierReq,
    );
  }

  /// 예상 연간 절감액 계산
  static double estimateAnnualSavings({
    required double monthlyPremium,
    required int currentScore,
    required int targetScore,
  }) {
    final currentDiscount = UBITier.getTierByScore(currentScore).baseDiscountRate;
    final targetDiscount = UBITier.getTierByScore(targetScore).baseDiscountRate;
    final additionalDiscount = targetDiscount - currentDiscount;

    return monthlyPremium * additionalDiscount / 100 * 12;
  }

  /// 등급 업그레이드 시 예상 혜택
  static Map<String, dynamic> getUpgradeBenefits({
    required int currentScore,
    required double monthlyPremium,
  }) {
    final currentTier = UBITier.getTierByScore(currentScore);
    final nextTierIdx = UBITier.tiers.indexWhere((t) => t.name == currentTier.name) - 1;

    if (nextTierIdx < 0) {
      return {
        'canUpgrade': false,
        'message': '이미 최고 등급입니다!',
      };
    }

    final nextTier = UBITier.tiers[nextTierIdx];
    final pointsNeeded = nextTier.minScore - currentScore;
    final additionalDiscount = nextTier.baseDiscountRate - currentTier.baseDiscountRate;
    final monthlySavings = monthlyPremium * additionalDiscount / 100;
    final annualSavings = monthlySavings * 12;

    return {
      'canUpgrade': true,
      'currentTier': currentTier.koreanName,
      'nextTier': nextTier.koreanName,
      'pointsNeeded': pointsNeeded,
      'additionalDiscountRate': additionalDiscount,
      'monthlySavings': monthlySavings,
      'annualSavings': annualSavings,
      'tips': _getUpgradeTips(currentScore),
    };
  }

  static List<String> _getUpgradeTips(int currentScore) {
    final tips = <String>[];

    if (currentScore < 70) {
      tips.add('급가속/급제동을 줄이면 점수가 크게 향상됩니다');
      tips.add('경제속도(60-80km/h)를 유지해 보세요');
    } else if (currentScore < 80) {
      tips.add('공회전 시간을 줄여보세요');
      tips.add('대중교통 이용으로 추가 보너스 획득');
    } else if (currentScore < 90) {
      tips.add('일관된 속도 유지로 점수 향상');
      tips.add('매일 앱을 사용하면 연속 보너스 획득');
    } else {
      tips.add('현재 운전 습관을 유지하세요!');
      tips.add('CO2 절감 목표 달성으로 추가 혜택');
    }

    return tips;
  }
}
