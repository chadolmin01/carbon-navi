/// 포인트 적립 규칙
///
/// 대중교통 선택 시 3배 보너스를 적용하여
/// 저탄소 이동을 장려합니다.

class PointRules {
  PointRules._();

  // ============================================
  // 기본 적립 규칙
  // ============================================

  /// 자동차 기본 적립 (P/km)
  static const int carBasePointsPerKm = 2;

  /// 대중교통 기본 적립 (P/km)
  static const int transitBasePointsPerKm = 2;

  /// 대중교통 보너스 배율 (3배)
  static const int transitBonusMultiplier = 3;

  /// 도보 적립 (P/km)
  static const int walkingPointsPerKm = 10;

  /// 자전거 적립 (P/km)
  static const int cyclingPointsPerKm = 8;

  // ============================================
  // CO₂ 절감 보너스
  // ============================================

  /// CO₂ 1kg 절감당 보너스 포인트
  static const int co2SavingBonusPerKg = 30;

  /// CO₂ 절감 최소 기준 (kg) - 이 이상 절감해야 보너스
  static const double co2SavingMinThreshold = 0.5;

  // ============================================
  // 에코 점수 보너스
  // ============================================

  /// 에코 점수 90점 이상 보너스
  static const int ecoScore90Bonus = 100;

  /// 에코 점수 80점 이상 보너스
  static const int ecoScore80Bonus = 50;

  /// 에코 점수 70점 이상 보너스
  static const int ecoScore70Bonus = 20;

  // ============================================
  // 연속 이용 보너스
  // ============================================

  /// 7일 연속 이용 보너스
  static const int consecutive7DaysBonus = 200;

  /// 14일 연속 이용 보너스
  static const int consecutive14DaysBonus = 500;

  /// 30일 연속 이용 보너스
  static const int consecutive30DaysBonus = 1000;

  // ============================================
  // 첫 이용 보너스
  // ============================================

  /// 첫 대중교통 이용 보너스
  static const int firstTransitBonus = 100;

  /// 첫 경로 비교 이용 보너스
  static const int firstRouteCompareBonus = 50;

  // ============================================
  // 포인트 계산 함수
  // ============================================

  /// 자동차 이용 포인트 계산
  static int calculateCarPoints({
    required double distanceKm,
    double ecoScore = 50.0,
  }) {
    int basePoints = (distanceKm * carBasePointsPerKm).round();

    // 에코 점수 보너스
    int ecoBonus = getEcoScoreBonus(ecoScore);

    return basePoints + ecoBonus;
  }

  /// 대중교통 이용 포인트 계산 (3배 보너스)
  static int calculateTransitPoints({
    required double distanceKm,
    double? co2SavedKg,
  }) {
    // 기본 포인트 × 3배
    int basePoints = (distanceKm * transitBasePointsPerKm * transitBonusMultiplier).round();

    // CO₂ 절감 보너스
    int co2Bonus = 0;
    if (co2SavedKg != null && co2SavedKg >= co2SavingMinThreshold) {
      co2Bonus = (co2SavedKg * co2SavingBonusPerKg).round();
    }

    return basePoints + co2Bonus;
  }

  /// 도보 포인트 계산
  static int calculateWalkingPoints(double distanceKm) {
    return (distanceKm * walkingPointsPerKm).round();
  }

  /// 자전거 포인트 계산
  static int calculateCyclingPoints(double distanceKm) {
    return (distanceKm * cyclingPointsPerKm).round();
  }

  /// 에코 점수 보너스 계산
  static int getEcoScoreBonus(double ecoScore) {
    if (ecoScore >= 90) return ecoScore90Bonus;
    if (ecoScore >= 80) return ecoScore80Bonus;
    if (ecoScore >= 70) return ecoScore70Bonus;
    return 0;
  }

  /// 연속 이용 보너스 계산
  static int getConsecutiveDaysBonus(int days) {
    if (days >= 30) return consecutive30DaysBonus;
    if (days >= 14) return consecutive14DaysBonus;
    if (days >= 7) return consecutive7DaysBonus;
    return 0;
  }

  /// 경로 비교 결과에 따른 포인트 계산
  static RoutePointsResult calculateRoutePoints({
    required double carDistanceKm,
    required double transitDistanceKm,
    required double carCO2Kg,
    required double transitCO2Kg,
    double ecoScore = 50.0,
  }) {
    final carPoints = calculateCarPoints(
      distanceKm: carDistanceKm,
      ecoScore: ecoScore,
    );

    final co2SavedKg = carCO2Kg - transitCO2Kg;
    final transitPoints = calculateTransitPoints(
      distanceKm: transitDistanceKm,
      co2SavedKg: co2SavedKg > 0 ? co2SavedKg : null,
    );

    return RoutePointsResult(
      carPoints: carPoints,
      transitPoints: transitPoints,
      co2SavedKg: co2SavedKg > 0 ? co2SavedKg : 0,
      bonusMultiplier: transitBonusMultiplier,
    );
  }
}

/// 포인트 적립 타입
enum PointType {
  carDriving,        // 자동차 주행
  transitRide,       // 대중교통 이용
  walking,           // 도보
  cycling,           // 자전거
  co2Saving,         // CO₂ 절감 보너스
  ecoScoreBonus,     // 에코 점수 보너스
  consecutiveDays,   // 연속 이용 보너스
  firstTime,         // 첫 이용 보너스
  event,             // 이벤트 보너스
}

/// 포인트 타입 확장
extension PointTypeExtension on PointType {
  String get displayName {
    switch (this) {
      case PointType.carDriving:
        return '자동차 주행';
      case PointType.transitRide:
        return '대중교통 이용';
      case PointType.walking:
        return '도보';
      case PointType.cycling:
        return '자전거';
      case PointType.co2Saving:
        return 'CO₂ 절감 보너스';
      case PointType.ecoScoreBonus:
        return '에코 점수 보너스';
      case PointType.consecutiveDays:
        return '연속 이용 보너스';
      case PointType.firstTime:
        return '첫 이용 보너스';
      case PointType.event:
        return '이벤트 보너스';
    }
  }

  String get description {
    switch (this) {
      case PointType.carDriving:
        return '${PointRules.carBasePointsPerKm}P/km 적립';
      case PointType.transitRide:
        return '${PointRules.transitBasePointsPerKm * PointRules.transitBonusMultiplier}P/km (${PointRules.transitBonusMultiplier}배 보너스)';
      case PointType.walking:
        return '${PointRules.walkingPointsPerKm}P/km 적립';
      case PointType.cycling:
        return '${PointRules.cyclingPointsPerKm}P/km 적립';
      case PointType.co2Saving:
        return '${PointRules.co2SavingBonusPerKg}P/kg CO₂ 절감';
      case PointType.ecoScoreBonus:
        return '90점 이상 ${PointRules.ecoScore90Bonus}P';
      case PointType.consecutiveDays:
        return '7일 연속 ${PointRules.consecutive7DaysBonus}P';
      case PointType.firstTime:
        return '첫 이용 보너스';
      case PointType.event:
        return '이벤트 참여 보너스';
    }
  }
}

/// 경로별 포인트 계산 결과
class RoutePointsResult {
  final int carPoints;
  final int transitPoints;
  final double co2SavedKg;
  final int bonusMultiplier;

  const RoutePointsResult({
    required this.carPoints,
    required this.transitPoints,
    required this.co2SavedKg,
    required this.bonusMultiplier,
  });

  /// 대중교통 선택 시 추가 획득 포인트
  int get additionalPoints => transitPoints - carPoints;

  /// 대중교통이 더 많은 포인트를 주는지
  bool get isTransitBetter => transitPoints > carPoints;

  @override
  String toString() {
    return '''
포인트 비교:
- 자동차: $carPoints P
- 대중교통: $transitPoints P (${bonusMultiplier}배 보너스)
- 차이: ${additionalPoints > 0 ? '+' : ''}$additionalPoints P
- CO₂ 절감: ${co2SavedKg.toStringAsFixed(2)} kg
''';
  }
}
