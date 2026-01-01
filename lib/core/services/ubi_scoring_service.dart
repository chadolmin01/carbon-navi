/// UBI (Usage-Based Insurance) 점수 계산 서비스
/// 운전 습관 분석 및 보험료 할인율 계산을 담당합니다.
library;

import 'dart:math';

/// 운전 이벤트 타입
enum DrivingEvent {
  rapidAcceleration,  // 급가속
  hardBraking,        // 급제동
  sharpTurn,          // 급회전
  speeding,           // 과속
  nightDriving,       // 야간 운전
  longDriving,        // 장시간 운전
  idling,             // 공회전
  phoneUsage,         // 휴대폰 사용
  seatbeltOff,        // 안전벨트 미착용

  // 긍정적 이벤트
  smoothAcceleration, // 부드러운 가속
  gentleBraking,      // 부드러운 제동
  ecoSpeed,           // 경제속도 유지
  safeTurn,           // 안전 회전
}

/// 운전 이벤트 기록
class DrivingEventRecord {
  final DrivingEvent event;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final double? speed;           // km/h
  final double? acceleration;    // m/s²
  final int? duration;           // 지속시간 (초)
  final double severity;         // 심각도 (0.0 ~ 1.0)

  DrivingEventRecord({
    required this.event,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.speed,
    this.acceleration,
    this.duration,
    this.severity = 0.5,
  });

  /// 이벤트가 부정적인지
  bool get isNegative => [
    DrivingEvent.rapidAcceleration,
    DrivingEvent.hardBraking,
    DrivingEvent.sharpTurn,
    DrivingEvent.speeding,
    DrivingEvent.nightDriving,
    DrivingEvent.longDriving,
    DrivingEvent.idling,
    DrivingEvent.phoneUsage,
    DrivingEvent.seatbeltOff,
  ].contains(event);

  /// 기본 감점/가점
  int get baseScore {
    switch (event) {
      case DrivingEvent.rapidAcceleration: return -3;
      case DrivingEvent.hardBraking: return -4;
      case DrivingEvent.sharpTurn: return -2;
      case DrivingEvent.speeding: return -5;
      case DrivingEvent.nightDriving: return -1;
      case DrivingEvent.longDriving: return -2;
      case DrivingEvent.idling: return -1;
      case DrivingEvent.phoneUsage: return -10;
      case DrivingEvent.seatbeltOff: return -8;
      case DrivingEvent.smoothAcceleration: return 2;
      case DrivingEvent.gentleBraking: return 2;
      case DrivingEvent.ecoSpeed: return 3;
      case DrivingEvent.safeTurn: return 1;
    }
  }

  /// 심각도 반영 점수
  int get adjustedScore => (baseScore * severity).round();
}

/// 주행 기록
class TripRecord {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final List<DrivingEventRecord> events;
  final bool isTransit;  // 대중교통 여부
  final double co2EmissionKg;

  TripRecord({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    required this.events,
    this.isTransit = false,
    required this.co2EmissionKg,
  });

  /// 주행 시간 (분)
  int get durationMinutes => endTime.difference(startTime).inMinutes;

  /// 야간 주행 여부 (22시~06시)
  bool get isNightDriving {
    final hour = startTime.hour;
    return hour >= 22 || hour < 6;
  }

  /// 장시간 주행 여부 (2시간 이상)
  bool get isLongDriving => durationMinutes >= 120;
}

/// UBI 점수 결과
class UBIScore {
  final int overallScore;           // 종합 점수 (0-100)
  final int safetyScore;            // 안전 점수 (0-100)
  final int ecoScore;               // 친환경 점수 (0-100)
  final int consistencyScore;       // 일관성 점수 (0-100)
  final String grade;               // 등급 (S, A, B, C, D)
  final double discountRate;        // 보험료 할인율 (%)
  final int earnedPoints;           // 획득 포인트
  final List<String> improvements;  // 개선 사항
  final List<String> achievements;  // 달성 사항

  UBIScore({
    required this.overallScore,
    required this.safetyScore,
    required this.ecoScore,
    required this.consistencyScore,
    required this.grade,
    required this.discountRate,
    required this.earnedPoints,
    required this.improvements,
    required this.achievements,
  });

  /// 등급별 색상 코드
  int get gradeColorValue {
    switch (grade) {
      case 'S': return 0xFF10B981; // 에메랄드
      case 'A': return 0xFF3B82F6; // 블루
      case 'B': return 0xFF8B5CF6; // 퍼플
      case 'C': return 0xFFF59E0B; // 앰버
      case 'D': return 0xFFEF4444; // 레드
      default: return 0xFF6B7280;
    }
  }
}

/// 월간 UBI 통계
class MonthlyUBIStats {
  final int year;
  final int month;
  final int totalTrips;
  final double totalDistanceKm;
  final double totalCo2SavedKg;
  final int avgScore;
  final int totalPoints;
  final double estimatedDiscountRate;
  final Map<DrivingEvent, int> eventCounts;

  MonthlyUBIStats({
    required this.year,
    required this.month,
    required this.totalTrips,
    required this.totalDistanceKm,
    required this.totalCo2SavedKg,
    required this.avgScore,
    required this.totalPoints,
    required this.estimatedDiscountRate,
    required this.eventCounts,
  });
}

/// UBI 점수 계산 서비스
class UBIScoringService {

  /// 단일 주행에 대한 점수 계산
  static UBIScore calculateTripScore(TripRecord trip) {
    // 1. 안전 점수 계산
    final safetyScore = _calculateSafetyScore(trip);

    // 2. 친환경 점수 계산
    final ecoScore = _calculateEcoScore(trip);

    // 3. 일관성 점수 (단일 주행에서는 속도 일관성)
    final consistencyScore = _calculateConsistencyScore(trip);

    // 4. 종합 점수 (가중 평균)
    final overallScore = (
      safetyScore * 0.4 +
      ecoScore * 0.35 +
      consistencyScore * 0.25
    ).round().clamp(0, 100);

    // 5. 등급 산정
    final grade = _calculateGrade(overallScore);

    // 6. 할인율 계산
    final discountRate = _calculateDiscountRate(overallScore);

    // 7. 포인트 계산
    final earnedPoints = _calculatePoints(trip, overallScore);

    // 8. 개선 사항/달성 사항
    final improvements = _generateImprovements(trip, safetyScore, ecoScore);
    final achievements = _generateAchievements(trip, overallScore);

    return UBIScore(
      overallScore: overallScore,
      safetyScore: safetyScore,
      ecoScore: ecoScore,
      consistencyScore: consistencyScore,
      grade: grade,
      discountRate: discountRate,
      earnedPoints: earnedPoints,
      improvements: improvements,
      achievements: achievements,
    );
  }

  /// 안전 점수 계산
  static int _calculateSafetyScore(TripRecord trip) {
    int score = 100;

    for (final event in trip.events) {
      if (event.isNegative) {
        // 부정적 이벤트별 감점
        switch (event.event) {
          case DrivingEvent.rapidAcceleration:
            score -= (5 * event.severity).round();
            break;
          case DrivingEvent.hardBraking:
            score -= (7 * event.severity).round();
            break;
          case DrivingEvent.sharpTurn:
            score -= (4 * event.severity).round();
            break;
          case DrivingEvent.speeding:
            score -= (10 * event.severity).round();
            break;
          case DrivingEvent.phoneUsage:
            score -= (15 * event.severity).round();
            break;
          case DrivingEvent.seatbeltOff:
            score -= (12 * event.severity).round();
            break;
          default:
            score -= (3 * event.severity).round();
        }
      }
    }

    // 야간 운전 감점
    if (trip.isNightDriving) {
      score -= 5;
    }

    // 장시간 운전 감점
    if (trip.isLongDriving) {
      score -= 3;
    }

    // 과속 비율 감점
    if (trip.maxSpeedKmh > 110) {
      score -= ((trip.maxSpeedKmh - 110) / 10 * 3).round();
    }

    return score.clamp(0, 100);
  }

  /// 친환경 점수 계산
  static int _calculateEcoScore(TripRecord trip) {
    int score = 100;

    // 대중교통은 높은 기본 점수
    if (trip.isTransit) {
      return 95;
    }

    // 연비 기반 점수 (120g/km 기준)
    final emissionPerKm = trip.co2EmissionKg / trip.distanceKm * 1000; // g/km
    if (emissionPerKm > 120) {
      score -= ((emissionPerKm - 120) / 10).round();
    } else {
      score += ((120 - emissionPerKm) / 20).round(); // 낮으면 보너스
    }

    // 경제속도 유지 보너스 (60-80 km/h)
    if (trip.avgSpeedKmh >= 60 && trip.avgSpeedKmh <= 80) {
      score += 5;
    }

    // 급가속/급제동 감점
    final rapidEvents = trip.events.where((e) =>
      e.event == DrivingEvent.rapidAcceleration ||
      e.event == DrivingEvent.hardBraking
    ).length;
    score -= rapidEvents * 3;

    // 공회전 감점
    final idlingEvents = trip.events.where((e) => e.event == DrivingEvent.idling);
    for (final idling in idlingEvents) {
      score -= ((idling.duration ?? 0) / 60).round(); // 1분당 1점 감점
    }

    // 긍정적 이벤트 가점
    final ecoEvents = trip.events.where((e) => !e.isNegative).length;
    score += ecoEvents * 2;

    return score.clamp(0, 100);
  }

  /// 일관성 점수 계산
  static int _calculateConsistencyScore(TripRecord trip) {
    int score = 100;

    // 속도 변화 (최고속도 - 평균속도 차이)
    final speedVariance = trip.maxSpeedKmh - trip.avgSpeedKmh;
    if (speedVariance > 50) {
      score -= ((speedVariance - 50) / 5).round();
    }

    // 이벤트 빈도 (거리당 이벤트 수)
    final eventsPerKm = trip.events.where((e) => e.isNegative).length / trip.distanceKm;
    if (eventsPerKm > 0.5) {
      score -= ((eventsPerKm - 0.5) * 20).round();
    }

    return score.clamp(0, 100);
  }

  /// 등급 산정
  static String _calculateGrade(int score) {
    if (score >= 90) return 'S';
    if (score >= 80) return 'A';
    if (score >= 70) return 'B';
    if (score >= 60) return 'C';
    return 'D';
  }

  /// 보험료 할인율 계산
  static double _calculateDiscountRate(int score) {
    // 점수별 할인율 (최대 30%)
    if (score >= 95) return 30.0;
    if (score >= 90) return 25.0;
    if (score >= 85) return 20.0;
    if (score >= 80) return 15.0;
    if (score >= 75) return 10.0;
    if (score >= 70) return 5.0;
    if (score >= 60) return 0.0;
    return -5.0; // 60점 미만은 할증
  }

  /// 포인트 계산
  static int _calculatePoints(TripRecord trip, int score) {
    // 기본 포인트 (거리 기반)
    int points = (trip.distanceKm * 10).round();

    // 대중교통 보너스 (2배)
    if (trip.isTransit) {
      points *= 2;
    }

    // 점수 기반 보너스
    if (score >= 90) {
      points = (points * 1.5).round();
    } else if (score >= 80) {
      points = (points * 1.3).round();
    } else if (score >= 70) {
      points = (points * 1.1).round();
    }

    // CO2 절감 보너스 (자동차 대비)
    if (trip.isTransit) {
      final carEmission = trip.distanceKm * 0.12; // 자동차 기준 120g/km
      final savedCo2 = carEmission - trip.co2EmissionKg;
      if (savedCo2 > 0) {
        points += (savedCo2 * 50).round(); // 절감량 kg당 50포인트
      }
    }

    return points;
  }

  /// 개선 사항 생성
  static List<String> _generateImprovements(TripRecord trip, int safetyScore, int ecoScore) {
    final improvements = <String>[];

    // 안전 관련
    if (safetyScore < 80) {
      final rapidAccel = trip.events.where((e) => e.event == DrivingEvent.rapidAcceleration).length;
      final hardBrake = trip.events.where((e) => e.event == DrivingEvent.hardBraking).length;

      if (rapidAccel > 0) {
        improvements.add('급가속 ${rapidAccel}회 발생 - 부드러운 가속으로 연비 10% 향상 가능');
      }
      if (hardBrake > 0) {
        improvements.add('급제동 ${hardBrake}회 발생 - 안전거리 유지로 사고 위험 50% 감소');
      }
    }

    // 친환경 관련
    if (ecoScore < 80) {
      if (trip.avgSpeedKmh > 80) {
        improvements.add('평균 속도 ${trip.avgSpeedKmh.round()}km/h - 경제속도(60-80km/h) 유지 권장');
      }

      final idlingTime = trip.events
          .where((e) => e.event == DrivingEvent.idling)
          .fold<int>(0, (sum, e) => sum + (e.duration ?? 0));
      if (idlingTime > 60) {
        improvements.add('공회전 ${idlingTime ~/ 60}분 - 시동 OFF로 연간 50kg CO₂ 절감 가능');
      }
    }

    // 야간/장시간 운전
    if (trip.isNightDriving) {
      improvements.add('야간 운전 - 가능하면 주간 운전을 권장합니다');
    }
    if (trip.isLongDriving) {
      improvements.add('장시간 운전 - 2시간마다 휴식을 취해주세요');
    }

    return improvements;
  }

  /// 달성 사항 생성
  static List<String> _generateAchievements(TripRecord trip, int overallScore) {
    final achievements = <String>[];

    if (overallScore >= 90) {
      achievements.add('우수 드라이버! S등급 달성');
    }
    if (trip.isTransit) {
      achievements.add('친환경 이동! 대중교통 이용');
    }

    final ecoEvents = trip.events.where((e) => !e.isNegative).length;
    if (ecoEvents >= 5) {
      achievements.add('에코 드라이빙 마스터! 친환경 운전 ${ecoEvents}회');
    }

    if (trip.events.where((e) => e.isNegative).isEmpty) {
      achievements.add('완벽한 주행! 부정적 이벤트 0회');
    }

    return achievements;
  }

  /// 월간 통계 계산
  static MonthlyUBIStats calculateMonthlyStats(List<TripRecord> trips, int year, int month) {
    final monthTrips = trips.where((t) =>
      t.startTime.year == year && t.startTime.month == month
    ).toList();

    if (monthTrips.isEmpty) {
      return MonthlyUBIStats(
        year: year,
        month: month,
        totalTrips: 0,
        totalDistanceKm: 0,
        totalCo2SavedKg: 0,
        avgScore: 0,
        totalPoints: 0,
        estimatedDiscountRate: 0,
        eventCounts: {},
      );
    }

    // 집계
    final totalDistance = monthTrips.fold<double>(0, (sum, t) => sum + t.distanceKm);

    // CO2 절감량 (자동차 대비)
    double totalCo2Saved = 0;
    for (final trip in monthTrips) {
      final carEmission = trip.distanceKm * 0.12; // 자동차 기준
      totalCo2Saved += carEmission - trip.co2EmissionKg;
    }

    // 평균 점수
    int totalScoreSum = 0;
    int totalPoints = 0;
    final eventCounts = <DrivingEvent, int>{};

    for (final trip in monthTrips) {
      final score = calculateTripScore(trip);
      totalScoreSum += score.overallScore;
      totalPoints += score.earnedPoints;

      for (final event in trip.events) {
        eventCounts[event.event] = (eventCounts[event.event] ?? 0) + 1;
      }
    }

    final avgScore = (totalScoreSum / monthTrips.length).round();
    final discountRate = _calculateDiscountRate(avgScore);

    return MonthlyUBIStats(
      year: year,
      month: month,
      totalTrips: monthTrips.length,
      totalDistanceKm: totalDistance,
      totalCo2SavedKg: totalCo2Saved.clamp(0, double.infinity),
      avgScore: avgScore,
      totalPoints: totalPoints,
      estimatedDiscountRate: discountRate,
      eventCounts: eventCounts,
    );
  }

  /// Mock 주행 기록 생성
  static TripRecord generateMockTrip({
    bool isTransit = false,
    double? distanceKm,
    int? durationMinutes,
    int? targetScore,
  }) {
    final random = Random();
    final now = DateTime.now();

    final distance = distanceKm ?? (5 + random.nextDouble() * 25);
    final duration = durationMinutes ?? (10 + random.nextInt(50));
    final score = targetScore ?? (60 + random.nextInt(40));

    final events = <DrivingEventRecord>[];

    if (!isTransit) {
      // 점수에 따라 부정적 이벤트 생성
      if (score < 90) {
        events.add(DrivingEventRecord(
          event: DrivingEvent.rapidAcceleration,
          timestamp: now.subtract(Duration(minutes: duration ~/ 2)),
          speed: 45 + random.nextDouble() * 20,
          acceleration: 2.5 + random.nextDouble() * 1.5,
          severity: (100 - score) / 100,
        ));
      }
      if (score < 85) {
        events.add(DrivingEventRecord(
          event: DrivingEvent.hardBraking,
          timestamp: now.subtract(Duration(minutes: duration ~/ 3)),
          speed: 60 + random.nextDouble() * 20,
          acceleration: -3.0 - random.nextDouble() * 2,
          severity: (100 - score) / 100,
        ));
      }
      if (score < 80) {
        events.add(DrivingEventRecord(
          event: DrivingEvent.idling,
          timestamp: now.subtract(Duration(minutes: duration ~/ 4)),
          duration: 60 + random.nextInt(120),
          severity: 0.5,
        ));
      }
      if (score < 70) {
        events.add(DrivingEventRecord(
          event: DrivingEvent.speeding,
          timestamp: now.subtract(Duration(minutes: duration ~/ 5)),
          speed: 110 + random.nextDouble() * 30,
          severity: 0.8,
        ));
      }
    }

    // 긍정적 이벤트
    if (score >= 70) {
      events.add(DrivingEventRecord(
        event: DrivingEvent.smoothAcceleration,
        timestamp: now.subtract(Duration(minutes: duration ~/ 2)),
        severity: score / 100,
      ));
    }
    if (score >= 80) {
      events.add(DrivingEventRecord(
        event: DrivingEvent.ecoSpeed,
        timestamp: now.subtract(Duration(minutes: duration ~/ 3)),
        severity: score / 100,
      ));
    }

    // CO2 배출량 계산
    final baseEmission = isTransit ? 0.025 : 0.12; // kg/km
    final emissionMultiplier = 1.0 + (80 - score) * 0.01;
    final co2Emission = distance * baseEmission * emissionMultiplier;

    return TripRecord(
      id: 'trip_${now.millisecondsSinceEpoch}',
      startTime: now.subtract(Duration(minutes: duration)),
      endTime: now,
      distanceKm: distance,
      avgSpeedKmh: distance / duration * 60,
      maxSpeedKmh: (distance / duration * 60) + 20 + random.nextDouble() * 30,
      events: events,
      isTransit: isTransit,
      co2EmissionKg: co2Emission,
    );
  }
}
