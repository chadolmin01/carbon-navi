import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/ubi_scoring_service.dart';
import '../../../../core/services/insurance_calculator_service.dart';

/// UBI 상태
class UBIState {
  final bool isLoading;
  final int overallScore;           // 종합 UBI 점수
  final int safetyScore;            // 안전 점수
  final int ecoScore;               // 친환경 점수
  final int consistencyScore;       // 일관성 점수
  final String currentTier;         // 현재 등급
  final double discountRate;        // 현재 할인율
  final int totalPoints;            // 총 포인트
  final int monthlyPoints;          // 이번 달 포인트
  final double totalCo2SavedKg;     // 총 CO2 절감량
  final int streakDays;             // 연속 이용일
  final double transitRatio;        // 대중교통 비율
  final List<TripRecord> recentTrips;       // 최근 주행 기록
  final List<MonthlyUBIStats> monthlyStats; // 월간 통계
  final InsuranceCalculation? insuranceCalc; // 보험료 계산 결과
  final UBIScore? lastTripScore;    // 마지막 주행 점수

  const UBIState({
    this.isLoading = false,
    this.overallScore = 0,
    this.safetyScore = 0,
    this.ecoScore = 0,
    this.consistencyScore = 0,
    this.currentTier = '스탠다드',
    this.discountRate = 0,
    this.totalPoints = 0,
    this.monthlyPoints = 0,
    this.totalCo2SavedKg = 0,
    this.streakDays = 0,
    this.transitRatio = 0,
    this.recentTrips = const [],
    this.monthlyStats = const [],
    this.insuranceCalc,
    this.lastTripScore,
  });

  UBIState copyWith({
    bool? isLoading,
    int? overallScore,
    int? safetyScore,
    int? ecoScore,
    int? consistencyScore,
    String? currentTier,
    double? discountRate,
    int? totalPoints,
    int? monthlyPoints,
    double? totalCo2SavedKg,
    int? streakDays,
    double? transitRatio,
    List<TripRecord>? recentTrips,
    List<MonthlyUBIStats>? monthlyStats,
    InsuranceCalculation? insuranceCalc,
    UBIScore? lastTripScore,
  }) {
    return UBIState(
      isLoading: isLoading ?? this.isLoading,
      overallScore: overallScore ?? this.overallScore,
      safetyScore: safetyScore ?? this.safetyScore,
      ecoScore: ecoScore ?? this.ecoScore,
      consistencyScore: consistencyScore ?? this.consistencyScore,
      currentTier: currentTier ?? this.currentTier,
      discountRate: discountRate ?? this.discountRate,
      totalPoints: totalPoints ?? this.totalPoints,
      monthlyPoints: monthlyPoints ?? this.monthlyPoints,
      totalCo2SavedKg: totalCo2SavedKg ?? this.totalCo2SavedKg,
      streakDays: streakDays ?? this.streakDays,
      transitRatio: transitRatio ?? this.transitRatio,
      recentTrips: recentTrips ?? this.recentTrips,
      monthlyStats: monthlyStats ?? this.monthlyStats,
      insuranceCalc: insuranceCalc ?? this.insuranceCalc,
      lastTripScore: lastTripScore ?? this.lastTripScore,
    );
  }

  /// 등급 색상 값
  int get tierColorValue {
    return UBITier.getTierByScore(overallScore).colorValue;
  }

  /// 등급 아이콘
  String get tierIcon {
    return UBITier.getTierByScore(overallScore).icon;
  }

  /// 다음 등급까지 필요 점수
  int get pointsToNextTier {
    final currentTierInfo = UBITier.getTierByScore(overallScore);
    final nextTierIdx = UBITier.tiers.indexWhere((t) => t.name == currentTierInfo.name) - 1;
    if (nextTierIdx < 0) return 0;
    return UBITier.tiers[nextTierIdx].minScore - overallScore;
  }

  /// 다음 등급 이름
  String get nextTierName {
    final currentTierInfo = UBITier.getTierByScore(overallScore);
    final nextTierIdx = UBITier.tiers.indexWhere((t) => t.name == currentTierInfo.name) - 1;
    if (nextTierIdx < 0) return '최고 등급';
    return UBITier.tiers[nextTierIdx].koreanName;
  }

  /// 총 할인율 (보험 계산 결과 기반)
  double get totalDiscountRate {
    return insuranceCalc?.totalDiscountRate ?? discountRate;
  }
}

/// UBI Notifier
class UBINotifier extends StateNotifier<UBIState> {
  UBINotifier() : super(const UBIState()) {
    _loadInitialData();
  }

  /// 초기 데이터 로드
  Future<void> _loadInitialData() async {
    state = state.copyWith(isLoading: true);

    await Future.delayed(const Duration(milliseconds: 500));

    // Mock 주행 기록 생성 (최근 20개)
    final recentTrips = <TripRecord>[];
    for (int i = 0; i < 20; i++) {
      final isTransit = i % 3 == 0; // 1/3은 대중교통
      final trip = UBIScoringService.generateMockTrip(
        isTransit: isTransit,
        targetScore: 70 + (i % 30), // 70-99 점수 분포
      );
      recentTrips.add(trip);
    }

    // 월간 통계 계산
    final now = DateTime.now();
    final monthlyStats = <MonthlyUBIStats>[];
    for (int i = 5; i >= 0; i--) {
      final targetMonth = DateTime(now.year, now.month - i);
      final stats = UBIScoringService.calculateMonthlyStats(
        recentTrips,
        targetMonth.year,
        targetMonth.month,
      );
      monthlyStats.add(stats);
    }

    // 종합 점수 계산 (최근 주행들의 평균)
    int totalSafetyScore = 0;
    int totalEcoScore = 0;
    int totalConsistencyScore = 0;
    int totalPointsEarned = 0;

    for (final trip in recentTrips) {
      final score = UBIScoringService.calculateTripScore(trip);
      totalSafetyScore += score.safetyScore;
      totalEcoScore += score.ecoScore;
      totalConsistencyScore += score.consistencyScore;
      totalPointsEarned += score.earnedPoints;
    }

    final avgSafetyScore = (totalSafetyScore / recentTrips.length).round();
    final avgEcoScore = (totalEcoScore / recentTrips.length).round();
    final avgConsistencyScore = (totalConsistencyScore / recentTrips.length).round();

    final overallScore = (
      avgSafetyScore * 0.4 +
      avgEcoScore * 0.35 +
      avgConsistencyScore * 0.25
    ).round().clamp(0, 100);

    // 대중교통 비율
    final transitTrips = recentTrips.where((t) => t.isTransit).length;
    final transitRatio = transitTrips / recentTrips.length;

    // 총 CO2 절감량
    double totalCo2Saved = 0;
    for (final trip in recentTrips) {
      final carEmission = trip.distanceKm * 0.12;
      totalCo2Saved += carEmission - trip.co2EmissionKg;
    }

    // 연속 이용일 (Mock)
    final streakDays = 7 + (now.day % 10);

    // 현재 등급
    final tier = UBITier.getTierByScore(overallScore);

    // 보험료 계산
    final totalDistance = recentTrips.fold<double>(0, (sum, t) => sum + t.distanceKm);
    final insuranceCalc = InsuranceCalculatorService.calculatePremium(
      basePremium: 150000, // 월 15만원 기준
      ubiScore: overallScore,
      totalTrips: recentTrips.length,
      totalDistanceKm: totalDistance,
      transitRatio: transitRatio,
      streakDays: streakDays,
      totalCo2SavedKg: totalCo2Saved.clamp(0, double.infinity),
    );

    // 마지막 주행 점수
    final lastTripScore = recentTrips.isNotEmpty
        ? UBIScoringService.calculateTripScore(recentTrips.first)
        : null;

    state = state.copyWith(
      isLoading: false,
      overallScore: overallScore,
      safetyScore: avgSafetyScore,
      ecoScore: avgEcoScore,
      consistencyScore: avgConsistencyScore,
      currentTier: tier.koreanName,
      discountRate: tier.baseDiscountRate,
      totalPoints: totalPointsEarned + 2500, // 기본 포인트 추가
      monthlyPoints: (totalPointsEarned / 3).round(), // 이번 달 예상
      totalCo2SavedKg: totalCo2Saved.clamp(0, double.infinity),
      streakDays: streakDays,
      transitRatio: transitRatio,
      recentTrips: recentTrips,
      monthlyStats: monthlyStats,
      insuranceCalc: insuranceCalc,
      lastTripScore: lastTripScore,
    );
  }

  /// 주행 기록 추가
  void addTrip(TripRecord trip) {
    final score = UBIScoringService.calculateTripScore(trip);

    final updatedTrips = [trip, ...state.recentTrips];
    if (updatedTrips.length > 50) {
      updatedTrips.removeLast();
    }

    // 점수 재계산
    _recalculateScores(updatedTrips, score);
  }

  /// 점수 재계산
  void _recalculateScores(List<TripRecord> trips, UBIScore lastScore) {
    int totalSafetyScore = 0;
    int totalEcoScore = 0;
    int totalConsistencyScore = 0;

    for (final trip in trips) {
      final score = UBIScoringService.calculateTripScore(trip);
      totalSafetyScore += score.safetyScore;
      totalEcoScore += score.ecoScore;
      totalConsistencyScore += score.consistencyScore;
    }

    final avgSafetyScore = (totalSafetyScore / trips.length).round();
    final avgEcoScore = (totalEcoScore / trips.length).round();
    final avgConsistencyScore = (totalConsistencyScore / trips.length).round();

    final overallScore = (
      avgSafetyScore * 0.4 +
      avgEcoScore * 0.35 +
      avgConsistencyScore * 0.25
    ).round().clamp(0, 100);

    final tier = UBITier.getTierByScore(overallScore);

    state = state.copyWith(
      overallScore: overallScore,
      safetyScore: avgSafetyScore,
      ecoScore: avgEcoScore,
      consistencyScore: avgConsistencyScore,
      currentTier: tier.koreanName,
      discountRate: tier.baseDiscountRate,
      totalPoints: state.totalPoints + lastScore.earnedPoints,
      monthlyPoints: state.monthlyPoints + lastScore.earnedPoints,
      recentTrips: trips,
      lastTripScore: lastScore,
    );
  }

  /// 데이터 새로고침
  Future<void> refresh() async {
    await _loadInitialData();
  }

  /// 포인트 사용
  void usePoints(int points) {
    if (state.totalPoints >= points) {
      state = state.copyWith(totalPoints: state.totalPoints - points);
    }
  }
}

/// UBI Provider
final ubiProvider = StateNotifierProvider<UBINotifier, UBIState>((ref) {
  return UBINotifier();
});

/// 현재 등급 Provider
final currentTierProvider = Provider<String>((ref) {
  return ref.watch(ubiProvider).currentTier;
});

/// 할인율 Provider
final discountRateProvider = Provider<double>((ref) {
  return ref.watch(ubiProvider).discountRate;
});

/// 종합 점수 Provider
final overallScoreProvider = Provider<int>((ref) {
  return ref.watch(ubiProvider).overallScore;
});
