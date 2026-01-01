import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 일일 미션 타입
enum MissionType {
  dailyLogin,        // 오늘의 출석
  useTransit,        // 대중교통 이용
  ecoScore,          // 에코 점수 달성
  compareRoutes,     // 경로 비교
  consecutiveDays,   // 연속 출석
  walk5000Steps,     // 5000보 걷기
  shareResult,       // 결과 공유
}

/// 미션 정의
class MissionDefinition {
  final MissionType type;
  final String title;
  final String description;
  final int waterDropReward;
  final int pointReward;
  final int fertilizerReward;
  final int targetCount;

  const MissionDefinition({
    required this.type,
    required this.title,
    required this.description,
    this.waterDropReward = 0,
    this.pointReward = 0,
    this.fertilizerReward = 0,
    this.targetCount = 1,
  });

  String get rewardText {
    final rewards = <String>[];
    if (waterDropReward > 0) rewards.add('💧$waterDropReward');
    if (pointReward > 0) rewards.add('${pointReward}P');
    if (fertilizerReward > 0) rewards.add('🌿$fertilizerReward');
    return rewards.join(' + ');
  }
}

/// 미션 정의 목록
class MissionDefinitions {
  static const List<MissionDefinition> dailyMissions = [
    MissionDefinition(
      type: MissionType.dailyLogin,
      title: '오늘의 출석',
      description: '앱에 접속하기',
      waterDropReward: 1,
    ),
    MissionDefinition(
      type: MissionType.useTransit,
      title: '대중교통 이용',
      description: '대중교통으로 이동하기',
      waterDropReward: 2,
      pointReward: 30,
    ),
    MissionDefinition(
      type: MissionType.ecoScore,
      title: '에코 점수 80점',
      description: '에코 운전 점수 80점 이상 달성',
      waterDropReward: 1,
      pointReward: 20,
    ),
    MissionDefinition(
      type: MissionType.compareRoutes,
      title: '경로 비교 3회',
      description: '3가지 경로 비교하기',
      waterDropReward: 1,
      targetCount: 3,
    ),
    MissionDefinition(
      type: MissionType.consecutiveDays,
      title: '연속 3일 출석',
      description: '3일 연속으로 앱 사용하기',
      fertilizerReward: 1,
      pointReward: 50,
      targetCount: 3,
    ),
  ];

  static MissionDefinition getMission(MissionType type) {
    return dailyMissions.firstWhere(
      (m) => m.type == type,
      orElse: () => dailyMissions.first,
    );
  }
}

/// 사용자 미션 진행 상태
class UserMission {
  final MissionType type;
  final int currentCount;
  final bool isCompleted;
  final bool isRewardClaimed;

  const UserMission({
    required this.type,
    this.currentCount = 0,
    this.isCompleted = false,
    this.isRewardClaimed = false,
  });

  MissionDefinition get definition => MissionDefinitions.getMission(type);

  double get progress {
    if (definition.targetCount <= 0) return 0;
    return (currentCount / definition.targetCount).clamp(0.0, 1.0);
  }

  UserMission copyWith({
    int? currentCount,
    bool? isCompleted,
    bool? isRewardClaimed,
  }) {
    return UserMission(
      type: type,
      currentCount: currentCount ?? this.currentCount,
      isCompleted: isCompleted ?? this.isCompleted,
      isRewardClaimed: isRewardClaimed ?? this.isRewardClaimed,
    );
  }
}

/// 미션 상태
class MissionState {
  final List<UserMission> missions;
  final DateTime? lastRefreshDate;
  final bool isLoading;

  const MissionState({
    this.missions = const [],
    this.lastRefreshDate,
    this.isLoading = false,
  });

  int get completedCount => missions.where((m) => m.isCompleted).length;
  int get totalCount => missions.length;
  int get claimableCount => missions.where((m) => m.isCompleted && !m.isRewardClaimed).length;

  MissionState copyWith({
    List<UserMission>? missions,
    DateTime? lastRefreshDate,
    bool? isLoading,
  }) {
    return MissionState(
      missions: missions ?? this.missions,
      lastRefreshDate: lastRefreshDate ?? this.lastRefreshDate,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// 미션 Notifier
class MissionNotifier extends StateNotifier<MissionState> {
  MissionNotifier() : super(const MissionState()) {
    _initializeMissions();
  }

  void _initializeMissions() {
    // 오늘의 미션 초기화 (데모: 출석은 자동 완료)
    final missions = MissionDefinitions.dailyMissions.map((def) {
      return UserMission(
        type: def.type,
        currentCount: def.type == MissionType.dailyLogin ? 1 : 0, // 출석은 자동 완료
        isCompleted: def.type == MissionType.dailyLogin,
      );
    }).toList();

    state = state.copyWith(
      missions: missions,
      lastRefreshDate: DateTime.now(),
    );
  }

  /// 미션 진행도 업데이트
  void updateProgress(MissionType type, {int increment = 1}) {
    final missions = state.missions.map((mission) {
      if (mission.type != type || mission.isCompleted) return mission;

      final newCount = mission.currentCount + increment;
      final isCompleted = newCount >= mission.definition.targetCount;

      return mission.copyWith(
        currentCount: newCount,
        isCompleted: isCompleted,
      );
    }).toList();

    state = state.copyWith(missions: missions);
  }

  /// 미션 완료 처리
  void completeMission(MissionType type) {
    final missions = state.missions.map((mission) {
      if (mission.type != type) return mission;
      return mission.copyWith(
        currentCount: mission.definition.targetCount,
        isCompleted: true,
      );
    }).toList();

    state = state.copyWith(missions: missions);
  }

  /// 보상 수령
  void claimReward(MissionType type) {
    final missions = state.missions.map((mission) {
      if (mission.type != type || !mission.isCompleted || mission.isRewardClaimed) {
        return mission;
      }
      return mission.copyWith(isRewardClaimed: true);
    }).toList();

    state = state.copyWith(missions: missions);
  }

  /// 일일 미션 리셋
  void resetDailyMissions() {
    _initializeMissions();
  }
}

/// Mission Provider
final missionProvider = StateNotifierProvider<MissionNotifier, MissionState>((ref) {
  return MissionNotifier();
});
