import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 주행 피드백 유형
enum DrivingEventType {
  rapidAcceleration, // 급가속
  hardBraking,       // 급제동
  idling,            // 공회전
  speedExcess,       // 과속
  ecoAcceleration,   // 친환경 가속 (칭찬)
  ecoBraking,        // 회생 제동 (칭찬)
}

/// 주행 피드백 모델
class DrivingFeedback {
  final DrivingEventType type;
  final double locationKm;      // 발생 위치 (km)
  final double? endLocationKm;  // 구간 종료 위치 (공회전 등)
  final int count;              // 발생 횟수
  final int? durationSeconds;   // 지속 시간 (공회전 등)
  final double extraCo2Grams;   // 추가 CO₂ 배출량 (g)
  final String? tip;            // 개선 팁

  const DrivingFeedback({
    required this.type,
    required this.locationKm,
    this.endLocationKm,
    this.count = 1,
    this.durationSeconds,
    required this.extraCo2Grams,
    this.tip,
  });

  /// 이벤트 유형 한글명
  String get typeName {
    switch (type) {
      case DrivingEventType.rapidAcceleration:
        return '급가속';
      case DrivingEventType.hardBraking:
        return '급제동';
      case DrivingEventType.idling:
        return '공회전';
      case DrivingEventType.speedExcess:
        return '과속';
      case DrivingEventType.ecoAcceleration:
        return '친환경 가속';
      case DrivingEventType.ecoBraking:
        return '회생 제동';
    }
  }

  /// 이벤트 아이콘
  IconData get icon {
    switch (type) {
      case DrivingEventType.rapidAcceleration:
        return Icons.speed;
      case DrivingEventType.hardBraking:
        return Icons.warning_amber;
      case DrivingEventType.idling:
        return Icons.timer;
      case DrivingEventType.speedExcess:
        return Icons.speed;
      case DrivingEventType.ecoAcceleration:
        return Icons.eco;
      case DrivingEventType.ecoBraking:
        return Icons.battery_charging_full;
    }
  }

  /// 이벤트 색상
  Color get color {
    switch (type) {
      case DrivingEventType.rapidAcceleration:
      case DrivingEventType.hardBraking:
      case DrivingEventType.speedExcess:
        return AppColors.error;
      case DrivingEventType.idling:
        return AppColors.warning;
      case DrivingEventType.ecoAcceleration:
      case DrivingEventType.ecoBraking:
        return AppColors.success;
    }
  }

  /// 부정적 이벤트인지 확인
  bool get isNegative {
    return type == DrivingEventType.rapidAcceleration ||
           type == DrivingEventType.hardBraking ||
           type == DrivingEventType.idling ||
           type == DrivingEventType.speedExcess;
  }

  /// 위치 설명 텍스트
  String get locationText {
    if (endLocationKm != null) {
      return '${locationKm.toStringAsFixed(1)}~${endLocationKm!.toStringAsFixed(1)}km 구간';
    }
    return '${locationKm.toStringAsFixed(1)}km 지점';
  }

  /// 상세 설명 텍스트
  String get detailText {
    if (type == DrivingEventType.idling && durationSeconds != null) {
      final minutes = durationSeconds! ~/ 60;
      final seconds = durationSeconds! % 60;
      if (minutes > 0) {
        return '${minutes}분 ${seconds}초 공회전';
      }
      return '${seconds}초 공회전';
    }
    if (count > 1) {
      return '$typeName ${count}회 발생';
    }
    return typeName;
  }
}

/// 주행 결과 분석
class TripAnalysis {
  final double expectedCo2Kg;     // 예상 CO₂ 배출량 (kg)
  final double actualCo2Kg;       // 실제 CO₂ 배출량 (kg)
  final double distanceKm;        // 이동 거리 (km)
  final int durationMinutes;      // 소요 시간 (분)
  final int ecoScore;             // 에코 점수 (0-100)
  final int earnedPoints;         // 획득 포인트
  final int bonusPoints;          // 보너스 포인트 (절감 시)
  final List<DrivingFeedback> feedbacks; // 주행 피드백 목록

  const TripAnalysis({
    required this.expectedCo2Kg,
    required this.actualCo2Kg,
    required this.distanceKm,
    required this.durationMinutes,
    required this.ecoScore,
    required this.earnedPoints,
    this.bonusPoints = 0,
    required this.feedbacks,
  });

  /// CO₂ 절감량 (kg)
  double get co2SavedKg => expectedCo2Kg - actualCo2Kg;

  /// CO₂ 절감률 (%)
  double get co2SavedPercent {
    if (expectedCo2Kg == 0) return 0;
    return (co2SavedKg / expectedCo2Kg) * 100;
  }

  /// 절감 여부
  bool get isSaved => co2SavedKg > 0;

  /// 총 획득 포인트
  int get totalPoints => earnedPoints + bonusPoints;

  /// 부정적 피드백 목록
  List<DrivingFeedback> get negativeFeedbacks =>
      feedbacks.where((f) => f.isNegative).toList();

  /// 긍정적 피드백 목록
  List<DrivingFeedback> get positiveFeedbacks =>
      feedbacks.where((f) => !f.isNegative).toList();

  /// 에코 점수 등급
  String get ecoGrade {
    if (ecoScore >= 90) return 'S';
    if (ecoScore >= 80) return 'A';
    if (ecoScore >= 70) return 'B';
    if (ecoScore >= 60) return 'C';
    return 'D';
  }

  /// 에코 점수 등급 색상
  Color get ecoGradeColor {
    if (ecoScore >= 80) return AppColors.success;
    if (ecoScore >= 60) return AppColors.warning;
    return AppColors.error;
  }

  /// 에코 점수 코멘트
  String get ecoComment {
    if (ecoScore >= 90) return '완벽해요! 최고의 에코 드라이버!';
    if (ecoScore >= 80) return '훌륭해요! 친환경 운전 습관이 돋보여요';
    if (ecoScore >= 70) return '좋아요! 조금만 더 신경 쓰면 완벽해요';
    if (ecoScore >= 60) return '괜찮아요. 급가속/급제동을 줄여보세요';
    return '분발이 필요해요. 여유로운 운전을 해보세요';
  }
}

/// Mock 주행 분석 데이터 생성
class MockTripAnalysisGenerator {
  static TripAnalysis generate({
    required double distanceKm,
    required int durationMinutes,
    double? expectedCo2Kg,
    int? ecoScore,
    bool isTransit = false,
  }) {
    // 대중교통은 훨씬 낮은 배출량
    final baseEmissionRate = isTransit ? 0.025 : 0.12; // 대중교통: 25g/km, 자동차: 120g/km
    final expected = expectedCo2Kg ?? distanceKm * baseEmissionRate;

    // 대중교통은 에코점수가 더 높음
    final score = ecoScore ?? (isTransit ? _randomTransitScore() : _randomScore());

    // 에코 점수에 따라 실제 배출량 계산
    final scoreRatio = 1.0 + (80 - score) * 0.01; // 점수가 낮을수록 배출량 증가
    final actual = expected * scoreRatio;

    // 피드백 생성
    final feedbacks = isTransit
        ? _generateTransitFeedbacks(distanceKm, score)
        : _generateFeedbacks(distanceKm, score);

    // 포인트 계산 (대중교통은 2배 보너스)
    final basePoints = (distanceKm * (isTransit ? 20 : 10)).round();
    final bonusPoints = actual < expected ? ((expected - actual) * 50).round() : 0;

    return TripAnalysis(
      expectedCo2Kg: expected,
      actualCo2Kg: actual,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      ecoScore: score,
      earnedPoints: basePoints,
      bonusPoints: bonusPoints,
      feedbacks: feedbacks,
    );
  }

  static int _randomTransitScore() {
    // 대중교통은 85-98 사이의 높은 점수
    return 85 + (DateTime.now().millisecond % 14);
  }

  static int _randomScore() {
    // 60-95 사이의 랜덤 점수
    return 60 + (DateTime.now().millisecond % 36);
  }

  static List<DrivingFeedback> _generateFeedbacks(double distanceKm, int score) {
    final feedbacks = <DrivingFeedback>[];

    // 점수가 낮을수록 부정적 피드백 많이 생성
    if (score < 90) {
      feedbacks.add(DrivingFeedback(
        type: DrivingEventType.rapidAcceleration,
        locationKm: distanceKm * 0.2,
        endLocationKm: distanceKm * 0.3,
        count: score < 70 ? 3 : score < 80 ? 2 : 1,
        extraCo2Grams: 45.0 * (score < 80 ? 2 : 1),
        tip: '급가속 시 연료 소모가 40% 이상 증가합니다. 부드럽게 가속해보세요.',
      ));
    }

    if (score < 85) {
      feedbacks.add(DrivingFeedback(
        type: DrivingEventType.hardBraking,
        locationKm: distanceKm * 0.5,
        count: score < 75 ? 2 : 1,
        extraCo2Grams: 30.0,
        tip: '급제동은 타이어 마모와 연비 저하의 원인입니다. 안전거리를 유지하세요.',
      ));
    }

    if (score < 80) {
      feedbacks.add(DrivingFeedback(
        type: DrivingEventType.idling,
        locationKm: distanceKm * 0.55,
        durationSeconds: 180,
        extraCo2Grams: 120.0,
        tip: '신호 대기 시 시동을 끄면 연간 약 50kg CO₂ 절감이 가능합니다!',
      ));
    }

    // 긍정적 피드백도 추가
    if (score >= 70) {
      feedbacks.add(DrivingFeedback(
        type: DrivingEventType.ecoAcceleration,
        locationKm: distanceKm * 0.4,
        endLocationKm: distanceKm * 0.6,
        count: score >= 85 ? 5 : 3,
        extraCo2Grams: -30.0, // 절감
        tip: '부드러운 가속으로 연료를 절약했어요!',
      ));
    }

    return feedbacks;
  }

  static List<DrivingFeedback> _generateTransitFeedbacks(double distanceKm, int score) {
    final feedbacks = <DrivingFeedback>[];

    // 대중교통은 긍정적 피드백 위주
    feedbacks.add(DrivingFeedback(
      type: DrivingEventType.ecoAcceleration,
      locationKm: 0,
      endLocationKm: distanceKm,
      count: 1,
      extraCo2Grams: -distanceKm * 95, // 자동차 대비 95g/km 절감
      tip: '대중교통 이용으로 자동차 대비 약 80% CO₂를 절감했어요!',
    ));

    if (score >= 90) {
      feedbacks.add(DrivingFeedback(
        type: DrivingEventType.ecoBraking,
        locationKm: distanceKm * 0.3,
        endLocationKm: distanceKm * 0.8,
        count: 1,
        extraCo2Grams: -20.0,
        tip: '친환경 교통수단을 선택해 주셔서 감사합니다!',
      ));
    }

    return feedbacks;
  }
}
