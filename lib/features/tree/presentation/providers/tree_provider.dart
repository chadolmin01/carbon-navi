import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 나무 대분류 단계 (6단계)
enum TreeMajorStage {
  seed,      // 씨앗 (1-5 소단계)
  sprout,    // 새싹 (1-5 소단계)
  sapling,   // 어린나무 (1-5 소단계)
  tree,      // 나무 (1-5 소단계)
  bigTree,   // 큰나무 (1-5 소단계)
  forest,    // 숲 (최종 단계)
}

/// 단계별 정보 정의
class StageInfo {
  final TreeMajorStage majorStage;
  final int subStage;  // 1-5 소단계
  final String name;
  final String emoji;
  final int requiredExp;      // 이 단계에서 다음으로 가기 위한 필요 경험치
  final double waterBonus;    // 물주기 보너스 배율
  final double fertilizerBonus; // 비료 보너스 배율
  final int dailyWaterDrop;   // 일일 출석 물방울 보상
  final double pointMultiplier; // 포인트 획득 배율

  const StageInfo({
    required this.majorStage,
    required this.subStage,
    required this.name,
    required this.emoji,
    required this.requiredExp,
    this.waterBonus = 1.0,
    this.fertilizerBonus = 1.0,
    this.dailyWaterDrop = 1,
    this.pointMultiplier = 1.0,
  });
}

/// 모든 성장 단계 정의 (30단계 + 숲)
class TreeStages {
  static const List<StageInfo> allStages = [
    // 씨앗 1-5 (초반: 쉬운 레벨업, 기본 보상)
    StageInfo(majorStage: TreeMajorStage.seed, subStage: 1, name: '씨앗', emoji: '🌰', requiredExp: 20, waterBonus: 1.0, fertilizerBonus: 1.0, dailyWaterDrop: 1, pointMultiplier: 1.0),
    StageInfo(majorStage: TreeMajorStage.seed, subStage: 2, name: '씨앗', emoji: '🌰', requiredExp: 25, waterBonus: 1.0, fertilizerBonus: 1.0, dailyWaterDrop: 1, pointMultiplier: 1.0),
    StageInfo(majorStage: TreeMajorStage.seed, subStage: 3, name: '씨앗', emoji: '🌰', requiredExp: 30, waterBonus: 1.0, fertilizerBonus: 1.0, dailyWaterDrop: 1, pointMultiplier: 1.0),
    StageInfo(majorStage: TreeMajorStage.seed, subStage: 4, name: '씨앗', emoji: '🌰', requiredExp: 35, waterBonus: 1.0, fertilizerBonus: 1.0, dailyWaterDrop: 1, pointMultiplier: 1.0),
    StageInfo(majorStage: TreeMajorStage.seed, subStage: 5, name: '씨앗', emoji: '🌰', requiredExp: 40, waterBonus: 1.05, fertilizerBonus: 1.05, dailyWaterDrop: 1, pointMultiplier: 1.05),

    // 새싹 1-5 (보상 증가 시작)
    StageInfo(majorStage: TreeMajorStage.sprout, subStage: 1, name: '새싹', emoji: '🌱', requiredExp: 50, waterBonus: 1.1, fertilizerBonus: 1.1, dailyWaterDrop: 1, pointMultiplier: 1.1),
    StageInfo(majorStage: TreeMajorStage.sprout, subStage: 2, name: '새싹', emoji: '🌱', requiredExp: 60, waterBonus: 1.1, fertilizerBonus: 1.1, dailyWaterDrop: 1, pointMultiplier: 1.1),
    StageInfo(majorStage: TreeMajorStage.sprout, subStage: 3, name: '새싹', emoji: '🌱', requiredExp: 70, waterBonus: 1.15, fertilizerBonus: 1.15, dailyWaterDrop: 2, pointMultiplier: 1.15),
    StageInfo(majorStage: TreeMajorStage.sprout, subStage: 4, name: '새싹', emoji: '🌱', requiredExp: 80, waterBonus: 1.15, fertilizerBonus: 1.15, dailyWaterDrop: 2, pointMultiplier: 1.15),
    StageInfo(majorStage: TreeMajorStage.sprout, subStage: 5, name: '새싹', emoji: '🌱', requiredExp: 100, waterBonus: 1.2, fertilizerBonus: 1.2, dailyWaterDrop: 2, pointMultiplier: 1.2),

    // 어린나무 1-5 (중급: 균형잡힌 성장)
    StageInfo(majorStage: TreeMajorStage.sapling, subStage: 1, name: '어린나무', emoji: '🪴', requiredExp: 120, waterBonus: 1.25, fertilizerBonus: 1.25, dailyWaterDrop: 2, pointMultiplier: 1.25),
    StageInfo(majorStage: TreeMajorStage.sapling, subStage: 2, name: '어린나무', emoji: '🪴', requiredExp: 140, waterBonus: 1.25, fertilizerBonus: 1.25, dailyWaterDrop: 2, pointMultiplier: 1.25),
    StageInfo(majorStage: TreeMajorStage.sapling, subStage: 3, name: '어린나무', emoji: '🪴', requiredExp: 160, waterBonus: 1.3, fertilizerBonus: 1.3, dailyWaterDrop: 2, pointMultiplier: 1.3),
    StageInfo(majorStage: TreeMajorStage.sapling, subStage: 4, name: '어린나무', emoji: '🪴', requiredExp: 180, waterBonus: 1.3, fertilizerBonus: 1.3, dailyWaterDrop: 3, pointMultiplier: 1.3),
    StageInfo(majorStage: TreeMajorStage.sapling, subStage: 5, name: '어린나무', emoji: '🪴', requiredExp: 200, waterBonus: 1.35, fertilizerBonus: 1.35, dailyWaterDrop: 3, pointMultiplier: 1.35),

    // 나무 1-5 (고급: 레벨업 어려워지지만 보상 큼)
    StageInfo(majorStage: TreeMajorStage.tree, subStage: 1, name: '나무', emoji: '🌳', requiredExp: 250, waterBonus: 1.4, fertilizerBonus: 1.4, dailyWaterDrop: 3, pointMultiplier: 1.4),
    StageInfo(majorStage: TreeMajorStage.tree, subStage: 2, name: '나무', emoji: '🌳', requiredExp: 300, waterBonus: 1.4, fertilizerBonus: 1.4, dailyWaterDrop: 3, pointMultiplier: 1.4),
    StageInfo(majorStage: TreeMajorStage.tree, subStage: 3, name: '나무', emoji: '🌳', requiredExp: 350, waterBonus: 1.45, fertilizerBonus: 1.45, dailyWaterDrop: 3, pointMultiplier: 1.45),
    StageInfo(majorStage: TreeMajorStage.tree, subStage: 4, name: '나무', emoji: '🌳', requiredExp: 400, waterBonus: 1.45, fertilizerBonus: 1.45, dailyWaterDrop: 4, pointMultiplier: 1.45),
    StageInfo(majorStage: TreeMajorStage.tree, subStage: 5, name: '나무', emoji: '🌳', requiredExp: 500, waterBonus: 1.5, fertilizerBonus: 1.5, dailyWaterDrop: 4, pointMultiplier: 1.5),

    // 큰나무 1-5 (상급: 매우 어렵지만 최고 보상)
    StageInfo(majorStage: TreeMajorStage.bigTree, subStage: 1, name: '큰나무', emoji: '🌲', requiredExp: 600, waterBonus: 1.6, fertilizerBonus: 1.6, dailyWaterDrop: 4, pointMultiplier: 1.6),
    StageInfo(majorStage: TreeMajorStage.bigTree, subStage: 2, name: '큰나무', emoji: '🌲', requiredExp: 700, waterBonus: 1.6, fertilizerBonus: 1.6, dailyWaterDrop: 4, pointMultiplier: 1.6),
    StageInfo(majorStage: TreeMajorStage.bigTree, subStage: 3, name: '큰나무', emoji: '🌲', requiredExp: 800, waterBonus: 1.7, fertilizerBonus: 1.7, dailyWaterDrop: 5, pointMultiplier: 1.7),
    StageInfo(majorStage: TreeMajorStage.bigTree, subStage: 4, name: '큰나무', emoji: '🌲', requiredExp: 900, waterBonus: 1.7, fertilizerBonus: 1.7, dailyWaterDrop: 5, pointMultiplier: 1.7),
    StageInfo(majorStage: TreeMajorStage.bigTree, subStage: 5, name: '큰나무', emoji: '🌲', requiredExp: 1000, waterBonus: 1.8, fertilizerBonus: 1.8, dailyWaterDrop: 5, pointMultiplier: 1.8),

    // 숲 (최종 단계 - 무한)
    StageInfo(majorStage: TreeMajorStage.forest, subStage: 1, name: '숲', emoji: '🏞️', requiredExp: 9999, waterBonus: 2.0, fertilizerBonus: 2.0, dailyWaterDrop: 6, pointMultiplier: 2.0),
  ];

  /// 인덱스로 단계 정보 가져오기
  static StageInfo getStage(int stageIndex) {
    if (stageIndex < 0) return allStages.first;
    if (stageIndex >= allStages.length) return allStages.last;
    return allStages[stageIndex];
  }

  /// 전체 단계 수
  static int get totalStages => allStages.length;
}

/// 나무 상태
class TreeState {
  final int stageIndex;               // 현재 단계 인덱스 (0-25, 26은 숲)
  final double currentExp;            // 현재 단계 내 경험치 (0-100%)
  final double totalCO2Saved;         // 누적 CO2 절감량
  final int totalTrips;               // 총 이동 횟수
  final int transitTrips;             // 대중교통 이용 횟수
  final int waterDrops;               // 보유 물방울
  final int fertilizer;               // 보유 비료
  final double sunlight;              // 햇볕 게이지 (0-100)
  final double dailySunlight;         // 오늘 모은 햇볕량
  final DateTime? lastWatered;        // 마지막 물주기
  final DateTime? lastFertilized;     // 마지막 비료 주기
  final int consecutiveDays;          // 연속 출석 일수
  final int totalPoints;              // 누적 포인트
  final List<String> achievements;    // 달성한 업적

  const TreeState({
    this.stageIndex = 0,
    this.currentExp = 40.0,           // 데모용: 씨앗 1단계 40%
    this.totalCO2Saved = 42.6,
    this.totalTrips = 28,
    this.transitTrips = 21,
    this.waterDrops = 5,
    this.fertilizer = 3,
    this.sunlight = 45.0,
    this.dailySunlight = 12.5,
    this.lastWatered,
    this.lastFertilized,
    this.consecutiveDays = 7,
    this.totalPoints = 1250,
    this.achievements = const ['첫 여정', '연속 3일', '친환경 루키'],
  });

  /// 현재 단계 정보
  StageInfo get stageInfo => TreeStages.getStage(stageIndex);

  /// 대분류 단계
  TreeMajorStage get majorStage => stageInfo.majorStage;

  /// 소단계 (1-5)
  int get subStage => stageInfo.subStage;

  /// 단계명 (예: "씨앗 2단계")
  String get stageName => '${stageInfo.name} ${stageInfo.subStage}단계';

  /// 짧은 단계명 (예: "씨앗2")
  String get shortStageName => '${stageInfo.name}${stageInfo.subStage}';

  /// 이모지
  String get stageEmoji => stageInfo.emoji;

  /// 현재 단계 내 진행률 (0-100)
  double get progressPercent => currentExp;

  /// 다음 단계까지 남은 경험치 (절대값)
  double get expToNextStage => stageInfo.requiredExp * (100 - currentExp) / 100;

  /// 현재 단계 필요 총 경험치
  int get requiredExp => stageInfo.requiredExp;

  /// 물주기 보너스 배율
  double get waterBonus => stageInfo.waterBonus;

  /// 비료 보너스 배율
  double get fertilizerBonus => stageInfo.fertilizerBonus;

  /// 일일 물방울 보상
  int get dailyWaterDropReward => stageInfo.dailyWaterDrop;

  /// 포인트 획득 배율
  double get pointMultiplier => stageInfo.pointMultiplier;

  /// 최종 단계 도달 여부
  bool get isMaxStage => stageIndex >= TreeStages.totalStages - 1;

  /// 대중교통 이용률
  double get transitRate => totalTrips > 0 ? transitTrips / totalTrips * 100 : 0;

  /// 전체 진행률 (0-100, 모든 단계 기준)
  double get totalProgress {
    final completedStages = stageIndex;
    final stageProgress = currentExp / 100;
    return ((completedStages + stageProgress) / TreeStages.totalStages * 100).clamp(0, 100);
  }

  TreeState copyWith({
    int? stageIndex,
    double? currentExp,
    double? totalCO2Saved,
    int? totalTrips,
    int? transitTrips,
    int? waterDrops,
    int? fertilizer,
    double? sunlight,
    double? dailySunlight,
    DateTime? lastWatered,
    DateTime? lastFertilized,
    int? consecutiveDays,
    int? totalPoints,
    List<String>? achievements,
  }) {
    return TreeState(
      stageIndex: stageIndex ?? this.stageIndex,
      currentExp: currentExp ?? this.currentExp,
      totalCO2Saved: totalCO2Saved ?? this.totalCO2Saved,
      totalTrips: totalTrips ?? this.totalTrips,
      transitTrips: transitTrips ?? this.transitTrips,
      waterDrops: waterDrops ?? this.waterDrops,
      fertilizer: fertilizer ?? this.fertilizer,
      sunlight: sunlight ?? this.sunlight,
      dailySunlight: dailySunlight ?? this.dailySunlight,
      lastWatered: lastWatered ?? this.lastWatered,
      lastFertilized: lastFertilized ?? this.lastFertilized,
      consecutiveDays: consecutiveDays ?? this.consecutiveDays,
      totalPoints: totalPoints ?? this.totalPoints,
      achievements: achievements ?? this.achievements,
    );
  }
}

/// 나무 키우기 Notifier
class TreeNotifier extends StateNotifier<TreeState> {
  TreeNotifier() : super(const TreeState());

  /// 경험치 추가 (절대값 기준)
  void addExperience(double rawAmount, {bool isTransit = false}) {
    final stageInfo = state.stageInfo;
    // 실제 경험치 = 원시 경험치 / 단계 필요량 * 100 (퍼센트로 변환)
    final expPercent = (rawAmount / stageInfo.requiredExp) * 100;

    var newExp = state.currentExp + expPercent;
    var newStageIndex = state.stageIndex;

    // 레벨업 체크 (100% 도달 시)
    while (newExp >= 100 && newStageIndex < TreeStages.totalStages - 1) {
      newExp -= 100;
      newStageIndex++;
    }

    // 최대 단계에서는 100%로 고정
    if (newStageIndex >= TreeStages.totalStages - 1) {
      newExp = newExp.clamp(0, 100);
    }

    state = state.copyWith(
      stageIndex: newStageIndex,
      currentExp: newExp.clamp(0, 100),
      totalTrips: state.totalTrips + 1,
      transitTrips: isTransit ? state.transitTrips + 1 : state.transitTrips,
    );
  }

  /// CO2 절감량 추가
  void addCO2Saved(double amount) {
    // CO2 1kg당 기본 10 경험치, 포인트 배율 적용
    final expAmount = amount * 10 * state.pointMultiplier;
    addExperience(expAmount);
    state = state.copyWith(
      totalCO2Saved: state.totalCO2Saved + amount,
    );
  }

  /// 물주기 (보너스 경험치)
  void waterTree() {
    if (state.waterDrops > 0) {
      // 기본 5 경험치 * 물 보너스 배율
      final baseExp = 5.0;
      final bonusExp = baseExp * state.waterBonus;
      final expPercent = (bonusExp / state.stageInfo.requiredExp) * 100;

      var newExp = state.currentExp + expPercent;
      var newStageIndex = state.stageIndex;

      while (newExp >= 100 && newStageIndex < TreeStages.totalStages - 1) {
        newExp -= 100;
        newStageIndex++;
      }

      state = state.copyWith(
        stageIndex: newStageIndex,
        currentExp: newExp.clamp(0, 100),
        waterDrops: state.waterDrops - 1,
        lastWatered: DateTime.now(),
      );
    }
  }

  /// 물방울 추가
  void addWaterDrops(int amount) {
    state = state.copyWith(
      waterDrops: state.waterDrops + amount,
    );
  }

  /// 비료 사용
  void useFertilizer({bool isPremium = false}) {
    if (state.fertilizer > 0) {
      // 기본 10 경험치 (프리미엄: 20) * 비료 보너스 배율
      final baseExp = isPremium ? 20.0 : 10.0;
      final bonusExp = baseExp * state.fertilizerBonus;
      final expPercent = (bonusExp / state.stageInfo.requiredExp) * 100;

      var newExp = state.currentExp + expPercent;
      var newStageIndex = state.stageIndex;

      while (newExp >= 100 && newStageIndex < TreeStages.totalStages - 1) {
        newExp -= 100;
        newStageIndex++;
      }

      state = state.copyWith(
        stageIndex: newStageIndex,
        currentExp: newExp.clamp(0, 100),
        fertilizer: state.fertilizer - 1,
        lastFertilized: DateTime.now(),
      );
    }
  }

  /// 비료 추가
  void addFertilizer(int amount) {
    state = state.copyWith(
      fertilizer: state.fertilizer + amount,
    );
  }

  /// 햇볕 추가 (운전자 등급 보너스 적용 가능)
  /// [driverGradeBonus]: 운전자 등급에 따른 추가 보너스 (0~30%)
  void addSunlight(double amount, {double driverGradeBonus = 0}) {
    // 운전자 등급 보너스 적용 (기본 + 보너스%)
    final bonusMultiplier = 1 + (driverGradeBonus / 100);
    final actualAmount = amount * bonusMultiplier;

    final newSunlight = (state.sunlight + actualAmount).clamp(0.0, 100.0);
    final newDaily = state.dailySunlight + actualAmount;

    // 햇볕 100% 달성 시 자동 경험치 부여
    if (newSunlight >= 100 && state.sunlight < 100) {
      final bonusExp = 3.0 * state.pointMultiplier;
      final expPercent = (bonusExp / state.stageInfo.requiredExp) * 100;

      var newExp = state.currentExp + expPercent;
      var newStageIndex = state.stageIndex;

      while (newExp >= 100 && newStageIndex < TreeStages.totalStages - 1) {
        newExp -= 100;
        newStageIndex++;
      }

      state = state.copyWith(
        stageIndex: newStageIndex,
        currentExp: newExp.clamp(0, 100),
        sunlight: 0,
        dailySunlight: newDaily,
      );
    } else {
      state = state.copyWith(
        sunlight: newSunlight,
        dailySunlight: newDaily,
      );
    }
  }

  /// 에코 운전 완료 시 햇볕 추가 (운전자 등급 보너스 자동 적용)
  /// [ecoScore]: 에코 운전 점수 (0-100)
  /// [driverGradeBonus]: 운전자 등급 햇볕 보너스 (0~30%)
  void addSunlightFromDriving(int ecoScore, {double driverGradeBonus = 0}) {
    // 에코 점수에 따른 기본 햇볕
    // 60점 미만: 0, 60-69: 5, 70-79: 10, 80-89: 15, 90+: 20
    double baseSunlight = 0;
    if (ecoScore >= 90) {
      baseSunlight = 20;
    } else if (ecoScore >= 80) {
      baseSunlight = 15;
    } else if (ecoScore >= 70) {
      baseSunlight = 10;
    } else if (ecoScore >= 60) {
      baseSunlight = 5;
    }

    if (baseSunlight > 0) {
      addSunlight(baseSunlight, driverGradeBonus: driverGradeBonus);
    }
  }

  /// 일일 햇볕 리셋
  void resetDailySunlight() {
    state = state.copyWith(dailySunlight: 0);
  }

  /// 포인트 추가
  void addPoints(int amount) {
    final bonusAmount = (amount * state.pointMultiplier).round();
    state = state.copyWith(
      totalPoints: state.totalPoints + bonusAmount,
    );
  }

  /// 포인트 차감
  bool spendPoints(int amount) {
    if (state.totalPoints >= amount) {
      state = state.copyWith(
        totalPoints: state.totalPoints - amount,
      );
      return true;
    }
    return false;
  }

  /// 연속 출석 업데이트
  void updateConsecutiveDays(int days) {
    state = state.copyWith(consecutiveDays: days);
  }

  /// 일일 출석 보상 받기
  void claimDailyReward() {
    addWaterDrops(state.dailyWaterDropReward);
    state = state.copyWith(
      consecutiveDays: state.consecutiveDays + 1,
    );
  }

  /// 업적 추가
  void addAchievement(String achievement) {
    if (!state.achievements.contains(achievement)) {
      state = state.copyWith(
        achievements: [...state.achievements, achievement],
      );
    }
  }
}

/// Tree Provider
final treeProvider = StateNotifierProvider<TreeNotifier, TreeState>((ref) {
  return TreeNotifier();
});
