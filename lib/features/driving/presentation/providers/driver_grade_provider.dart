import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 운전자 등급 (친환경 테마)
enum DriverGrade {
  seedDriver,      // 🌱 새싹 주행자
  ecoDriver,       // 🌿 친환경 드라이버
  treeGuardian,    // 🌳 나무 지킴이
  forestKeeper,    // 🏞️ 숲 지키미
}

/// 등급 정보
class DriverGradeInfo {
  final DriverGrade grade;
  final String name;
  final String emoji;
  final String description;
  final int minEcoScore;           // 최소 에코 점수
  final double sunlightBonus;      // 햇볕 보너스 (%)
  final double insuranceDiscount;  // 보험료 할인율 (%)
  final Color color;

  const DriverGradeInfo({
    required this.grade,
    required this.name,
    required this.emoji,
    required this.description,
    required this.minEcoScore,
    required this.sunlightBonus,
    required this.insuranceDiscount,
    required this.color,
  });
}

/// 등급 정의
class DriverGrades {
  static const List<DriverGradeInfo> grades = [
    DriverGradeInfo(
      grade: DriverGrade.seedDriver,
      name: '새싹 주행자',
      emoji: '🌱',
      description: '친환경 운전을 시작한 초보 드라이버',
      minEcoScore: 0,
      sunlightBonus: 0,
      insuranceDiscount: 5,
      color: Color(0xFF94A3B8),
    ),
    DriverGradeInfo(
      grade: DriverGrade.ecoDriver,
      name: '친환경 드라이버',
      emoji: '🌿',
      description: '안정적인 에코 운전 습관을 가진 드라이버',
      minEcoScore: 60,
      sunlightBonus: 10,
      insuranceDiscount: 10,
      color: Color(0xFF10B981),
    ),
    DriverGradeInfo(
      grade: DriverGrade.treeGuardian,
      name: '나무 지킴이',
      emoji: '🌳',
      description: '뛰어난 에코 운전으로 환경을 지키는 드라이버',
      minEcoScore: 75,
      sunlightBonus: 20,
      insuranceDiscount: 15,
      color: Color(0xFF059669),
    ),
    DriverGradeInfo(
      grade: DriverGrade.forestKeeper,
      name: '숲 지키미',
      emoji: '🏞️',
      description: '최고 수준의 친환경 운전 마스터',
      minEcoScore: 90,
      sunlightBonus: 30,
      insuranceDiscount: 20,
      color: Color(0xFF047857),
    ),
  ];

  static DriverGradeInfo getGradeInfo(DriverGrade grade) {
    return grades.firstWhere((g) => g.grade == grade);
  }

  static DriverGradeInfo getGradeByScore(int ecoScore) {
    // 점수가 높은 등급부터 확인
    for (int i = grades.length - 1; i >= 0; i--) {
      if (ecoScore >= grades[i].minEcoScore) {
        return grades[i];
      }
    }
    return grades.first;
  }

  static DriverGradeInfo? getNextGrade(DriverGrade currentGrade) {
    final currentIndex = grades.indexWhere((g) => g.grade == currentGrade);
    if (currentIndex < grades.length - 1) {
      return grades[currentIndex + 1];
    }
    return null; // 최고 등급
  }
}

/// 운전자 상태
class DriverState {
  final int currentEcoScore;           // 현재 에코 점수 (0-100)
  final int averageEcoScore;           // 평균 에코 점수
  final double totalCO2Saved;          // 누적 CO2 절감량 (kg)
  final int totalTrips;                // 총 주행 횟수
  final int ecoTrips;                  // 에코 주행 횟수 (60점 이상)
  final DateTime? lastDriveDate;       // 마지막 운전 날짜
  final List<int> recentScores;        // 최근 10회 점수

  const DriverState({
    this.currentEcoScore = 0,
    this.averageEcoScore = 0,
    this.totalCO2Saved = 0,
    this.totalTrips = 0,
    this.ecoTrips = 0,
    this.lastDriveDate,
    this.recentScores = const [],
  });

  /// 현재 등급 정보
  DriverGradeInfo get gradeInfo => DriverGrades.getGradeByScore(averageEcoScore);

  /// 현재 등급
  DriverGrade get grade => gradeInfo.grade;

  /// 다음 등급 정보 (null이면 최고 등급)
  DriverGradeInfo? get nextGradeInfo => DriverGrades.getNextGrade(grade);

  /// 다음 등급까지 필요한 점수
  int get scoreToNextGrade {
    final next = nextGradeInfo;
    if (next == null) return 0;
    return next.minEcoScore - averageEcoScore;
  }

  /// 햇볕 보너스 (%)
  double get sunlightBonus => gradeInfo.sunlightBonus;

  /// 보험료 할인율 (%)
  double get insuranceDiscount => gradeInfo.insuranceDiscount;

  /// 예상 월 할인 금액 (기본 보험료 5만원 기준)
  int get estimatedMonthlyDiscount => (50000 * insuranceDiscount / 100).toInt();

  DriverState copyWith({
    int? currentEcoScore,
    int? averageEcoScore,
    double? totalCO2Saved,
    int? totalTrips,
    int? ecoTrips,
    DateTime? lastDriveDate,
    List<int>? recentScores,
  }) {
    return DriverState(
      currentEcoScore: currentEcoScore ?? this.currentEcoScore,
      averageEcoScore: averageEcoScore ?? this.averageEcoScore,
      totalCO2Saved: totalCO2Saved ?? this.totalCO2Saved,
      totalTrips: totalTrips ?? this.totalTrips,
      ecoTrips: ecoTrips ?? this.ecoTrips,
      lastDriveDate: lastDriveDate ?? this.lastDriveDate,
      recentScores: recentScores ?? this.recentScores,
    );
  }
}

/// 운전자 등급 Notifier
class DriverGradeNotifier extends StateNotifier<DriverState> {
  DriverGradeNotifier() : super(const DriverState()) {
    _initializeDemoData();
  }

  /// 데모 데이터 초기화
  void _initializeDemoData() {
    state = DriverState(
      currentEcoScore: 78,
      averageEcoScore: 72,
      totalCO2Saved: 45.6,
      totalTrips: 23,
      ecoTrips: 18,
      lastDriveDate: DateTime.now().subtract(const Duration(days: 1)),
      recentScores: [75, 82, 68, 79, 85, 71, 77, 80, 73, 78],
    );
  }

  /// 주행 기록 추가
  void addDriveRecord({
    required int ecoScore,
    required double co2Saved,
  }) {
    final newScores = [...state.recentScores, ecoScore];
    if (newScores.length > 10) {
      newScores.removeAt(0);
    }

    final newAverage = newScores.isEmpty
        ? ecoScore
        : (newScores.reduce((a, b) => a + b) / newScores.length).round();

    state = state.copyWith(
      currentEcoScore: ecoScore,
      averageEcoScore: newAverage,
      totalCO2Saved: state.totalCO2Saved + co2Saved,
      totalTrips: state.totalTrips + 1,
      ecoTrips: ecoScore >= 60 ? state.ecoTrips + 1 : state.ecoTrips,
      lastDriveDate: DateTime.now(),
      recentScores: newScores,
    );
  }

  /// 햇볕 획득량 계산 (기본값에 보너스 적용)
  double calculateSunlightGain(double baseSunlight) {
    final bonus = state.sunlightBonus / 100;
    return baseSunlight * (1 + bonus);
  }
}

/// Provider
final driverGradeProvider = StateNotifierProvider<DriverGradeNotifier, DriverState>((ref) {
  return DriverGradeNotifier();
});
