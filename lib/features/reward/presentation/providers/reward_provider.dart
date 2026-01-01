import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/services/mock_route_service.dart';

/// 배지 모델
class EcoBadge {
  final String id;
  final String name;
  final String type;
  final String description;
  final DateTime earnedAt;

  const EcoBadge({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.earnedAt,
  });
}

/// 리워드 상태
class RewardState {
  final int totalPoints;
  final int monthlyEarnedPoints;
  final double totalCO2SavedKg;
  final int consecutiveDays;
  final int currentStreak;
  final List<MockTripHistory> recentTrips;
  final List<MockMonthlyStats> monthlyStats;
  final List<EcoBadge> badges;
  final bool isLoading;

  const RewardState({
    this.totalPoints = 0,
    this.monthlyEarnedPoints = 0,
    this.totalCO2SavedKg = 0,
    this.consecutiveDays = 0,
    this.currentStreak = 0,
    this.recentTrips = const [],
    this.monthlyStats = const [],
    this.badges = const [],
    this.isLoading = false,
  });

  RewardState copyWith({
    int? totalPoints,
    int? monthlyEarnedPoints,
    double? totalCO2SavedKg,
    int? consecutiveDays,
    int? currentStreak,
    List<MockTripHistory>? recentTrips,
    List<MockMonthlyStats>? monthlyStats,
    List<EcoBadge>? badges,
    bool? isLoading,
  }) {
    return RewardState(
      totalPoints: totalPoints ?? this.totalPoints,
      monthlyEarnedPoints: monthlyEarnedPoints ?? this.monthlyEarnedPoints,
      totalCO2SavedKg: totalCO2SavedKg ?? this.totalCO2SavedKg,
      consecutiveDays: consecutiveDays ?? this.consecutiveDays,
      currentStreak: currentStreak ?? this.currentStreak,
      recentTrips: recentTrips ?? this.recentTrips,
      monthlyStats: monthlyStats ?? this.monthlyStats,
      badges: badges ?? this.badges,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// 리워드 Provider
class RewardNotifier extends StateNotifier<RewardState> {
  RewardNotifier() : super(const RewardState()) {
    _loadInitialData();
  }

  /// 초기 데이터 로드
  Future<void> _loadInitialData() async {
    state = state.copyWith(isLoading: true);

    // Mock 데이터 생성
    await Future.delayed(const Duration(milliseconds: 500));

    final recentTrips = MockRouteService.generateRecentTrips(count: 10);
    final monthlyStats = MockRouteService.generateMonthlyStats(months: 6);

    // 총 포인트 계산
    final totalPoints = recentTrips.fold<int>(0, (sum, trip) => sum + trip.points) + 1500;

    // 이번 달 적립 포인트
    final now = DateTime.now();
    final monthlyEarnedPoints = recentTrips
        .where((trip) => trip.timestamp.month == now.month)
        .fold<int>(0, (sum, trip) => sum + trip.points);

    // 총 CO2 절감량
    final totalCO2Saved = monthlyStats.fold<double>(
      0,
      (sum, stat) => sum + stat.totalCO2SavedKg,
    );

    // Mock 배지 데이터 생성
    final mockBadges = _generateMockBadges();
    final streakDays = 7 + (DateTime.now().day % 5);

    state = state.copyWith(
      totalPoints: totalPoints,
      monthlyEarnedPoints: monthlyEarnedPoints,
      totalCO2SavedKg: totalCO2Saved,
      consecutiveDays: streakDays,
      currentStreak: streakDays,
      recentTrips: recentTrips,
      monthlyStats: monthlyStats,
      badges: mockBadges,
      isLoading: false,
    );
  }

  /// Mock 배지 생성
  List<EcoBadge> _generateMockBadges() {
    return [
      EcoBadge(
        id: '1',
        name: '에코 스타터',
        type: 'eco_starter',
        description: '첫 에코 드라이빙 완료',
        earnedAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      EcoBadge(
        id: '2',
        name: 'CO₂ 세이버',
        type: 'co2_saver',
        description: '10kg CO₂ 절감 달성',
        earnedAt: DateTime.now().subtract(const Duration(days: 14)),
      ),
      EcoBadge(
        id: '3',
        name: '7일 연속',
        type: 'streak',
        description: '7일 연속 에코 드라이빙',
        earnedAt: DateTime.now().subtract(const Duration(days: 7)),
      ),
      EcoBadge(
        id: '4',
        name: '100km 달성',
        type: 'distance',
        description: '에코 주행 100km 달성',
        earnedAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
    ];
  }

  /// 포인트 추가
  void addPoints(int points) {
    state = state.copyWith(
      totalPoints: state.totalPoints + points,
      monthlyEarnedPoints: state.monthlyEarnedPoints + points,
    );
  }

  /// 데이터 새로고침
  Future<void> refresh() async {
    await _loadInitialData();
  }
}

/// Reward StateNotifierProvider
final rewardProvider =
    StateNotifierProvider<RewardNotifier, RewardState>((ref) {
  return RewardNotifier();
});

/// 포인트 잔액 Provider (간단 조회용)
final pointBalanceProvider = Provider<int>((ref) {
  return ref.watch(rewardProvider).totalPoints;
});

/// 이번 달 CO2 절감량 Provider
final monthlyCO2SavedProvider = Provider<double>((ref) {
  final stats = ref.watch(rewardProvider).monthlyStats;
  if (stats.isEmpty) return 0;
  return stats.last.totalCO2SavedKg;
});
