import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/driving_event_detector_service.dart';
import '../../../../core/services/driving_coach_service.dart';
import '../../../../core/services/trip_database_service.dart';
import '../../../../core/services/driving_ambience_service.dart';
import '../../../../shared/models/driving_feedback.dart';

/// 실시간 주행 페이지 (센서 기반 이벤트 감지)
class LiveDrivingPage extends ConsumerStatefulWidget {
  final String origin;
  final String destination;
  final double distanceKm;
  final int durationMinutes;
  final double expectedCo2Kg;
  final int basePoints;

  const LiveDrivingPage({
    super.key,
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.durationMinutes,
    required this.expectedCo2Kg,
    required this.basePoints,
  });

  @override
  ConsumerState<LiveDrivingPage> createState() => _LiveDrivingPageState();
}

class _LiveDrivingPageState extends ConsumerState<LiveDrivingPage>
    with TickerProviderStateMixin {
  // 서비스
  final _detector = DrivingEventDetectorService();
  final _coach = DrivingCoachService();
  final _database = TripDatabaseService();
  final _ambience = DrivingAmbienceService();

  // 상태
  bool _isStarted = false;
  bool _isPaused = false;
  DateTime? _startTime;

  // 분위기 상태
  AmbienceState _ambienceState = AmbienceState.normal;
  StreamSubscription<AmbienceState>? _ambienceSubscription;

  // 이벤트 스트림 구독
  StreamSubscription<DetectedDrivingEvent>? _eventSubscription;

  // 최근 이벤트 목록 (UI 표시용)
  final List<DetectedDrivingEvent> _recentEvents = [];
  static const int _maxRecentEvents = 5;

  // 애니메이션
  late AnimationController _pulseController;
  late AnimationController _scoreController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // 펄스 애니메이션 (녹음 중 표시)
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 점수 변화 애니메이션
    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    // 코칭 서비스 초기화
    _coach.initialize();
  }

  @override
  void dispose() {
    _stopDriving();
    _pulseController.dispose();
    _scoreController.dispose();
    _eventSubscription?.cancel();
    _ambienceSubscription?.cancel();
    super.dispose();
  }

  /// 주행 시작
  Future<void> _startDriving() async {
    setState(() {
      _isStarted = true;
      _startTime = DateTime.now();
    });

    // 감지 시작
    await _detector.startDetection();

    // 코칭 시작
    await _coach.startCoaching(_detector);

    // 분위기 서비스 시작
    await _ambience.start(_detector);
    _ambienceSubscription = _ambience.stateStream.listen((state) {
      setState(() {
        _ambienceState = state;
      });
    });

    // 이벤트 구독
    _eventSubscription = _detector.eventStream.listen(_onDrivingEvent);

    // 펄스 애니메이션 시작
    _pulseController.repeat(reverse: true);
  }

  /// 주행 일시정지
  void _pauseDriving() {
    setState(() {
      _isPaused = true;
    });
    _pulseController.stop();
  }

  /// 주행 재개
  void _resumeDriving() {
    setState(() {
      _isPaused = false;
    });
    _pulseController.repeat(reverse: true);
  }

  /// 주행 종료
  Future<void> _stopDriving() async {
    await _detector.stopDetection();
    await _coach.stopCoaching();
    await _ambience.stop();
    _pulseController.stop();
  }

  /// 주행 완료 및 저장
  Future<void> _completeDriving() async {
    await _stopDriving();

    final stats = _detector.stats;
    final events = _detector.events;

    // CO₂ 배출량 계산 (거리 기반)
    final co2EmissionKg = stats.totalDistance * 0.12;  // 120g/km

    // 등급 계산
    final score = stats.currentScore;
    final grade = _getGrade(score);

    // DB에 저장
    final trip = SavedTrip(
      startTime: _startTime ?? DateTime.now(),
      endTime: DateTime.now(),
      distanceKm: stats.totalDistance,
      avgSpeedKmh: stats.avgSpeed,
      maxSpeedKmh: stats.maxSpeed,
      co2EmissionKg: co2EmissionKg,
      score: score,
      grade: grade,
      totalEvents: events.length,
      negativeEvents: events.where((e) => e.isNegative).length,
      positiveEvents: events.where((e) => !e.isNegative).length,
      events: events,
      stats: stats,
    );

    await _database.saveTrip(trip);

    // 도착 안내
    await _coach.announceArrival(stats);

    if (mounted) {
      // TripComplete 페이지로 이동
      final tripAnalysis = MockTripAnalysisGenerator.generate(
        distanceKm: stats.totalDistance > 0 ? stats.totalDistance : widget.distanceKm,
        durationMinutes: stats.totalDuration.inMinutes > 0
            ? stats.totalDuration.inMinutes
            : widget.durationMinutes,
        expectedCo2Kg: widget.expectedCo2Kg,
        ecoScore: score.toInt(),
      );

      context.go(
        AppRoutes.tripComplete,
        extra: {
          'tripAnalysis': tripAnalysis,
          'segments': [],
          'origin': widget.origin,
          'destination': widget.destination,
          'routeType': 'car',
          'points': _calculatePoints(score),
          'realTimeStats': stats.toJson(),
          'realTimeEvents': events.map((e) => e.toJson()).toList(),
        },
      );
    }
  }

  /// 이벤트 발생 시 처리
  void _onDrivingEvent(DetectedDrivingEvent event) {
    setState(() {
      _recentEvents.insert(0, event);
      if (_recentEvents.length > _maxRecentEvents) {
        _recentEvents.removeLast();
      }
    });

    // 점수 애니메이션
    _scoreController.forward(from: 0);
  }

  String _getGrade(double score) {
    if (score >= 95) return 'S';
    if (score >= 90) return 'A';
    if (score >= 80) return 'B';
    if (score >= 70) return 'C';
    return 'D';
  }

  int _calculatePoints(double score) {
    final basePoints = widget.basePoints;
    final bonusMultiplier = score >= 90 ? 1.5 : (score >= 80 ? 1.2 : 1.0);
    return (basePoints * bonusMultiplier).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final stats = _detector.stats;
    final score = stats.currentScore;

    return AnimatedAmbienceBorder(
      state: _ambienceState,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: _getScoreColor(score),
          foregroundColor: Colors.white,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('실시간 주행'),
              if (_isStarted) ...[
                const SizedBox(width: 12),
                AmbienceMoodBadge(state: _ambienceState),
              ],
            ],
          ),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _showExitConfirmDialog(),
          ),
          actions: [
            if (_isStarted)
              IconButton(
                icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
                onPressed: _isPaused ? _resumeDriving : _pauseDriving,
              ),
          ],
        ),
        body: Column(
          children: [
            // 점수 및 상태 표시
            _buildScoreHeader(score),

            // 실시간 통계
            _buildStatsRow(stats),

            // 최근 이벤트 목록
            Expanded(
              child: _buildEventList(),
            ),

            // 하단 컨트롤
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreHeader(double score) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getScoreColor(score),
            _getScoreColor(score).withValues(alpha: 0.8),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 펄스 인디케이터
              if (_isStarted && !_isPaused)
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              if (_isStarted && !_isPaused) const SizedBox(width: 8),
              Text(
                _isStarted
                    ? (_isPaused ? '일시정지' : '주행 중')
                    : '시작 대기',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 점수 표시
          AnimatedBuilder(
            animation: _scoreController,
            builder: (context, child) {
              final scale = 1.0 + (_scoreController.value * 0.1);
              return Transform.scale(
                scale: scale,
                child: Text(
                  score.toStringAsFixed(0),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 72,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            },
          ),
          Text(
            '${_getGrade(score)} 등급',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 8),

          // 경로 정보
          Text(
            '${widget.origin} → ${widget.destination}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(DrivingSessionStats stats) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.speed,
            value: _detector.isRunning ? stats.maxSpeed.toStringAsFixed(0) : '0',
            unit: 'km/h',
            label: '최고 속도',
          ),
          _buildStatItem(
            icon: Icons.straighten,
            value: stats.totalDistance.toStringAsFixed(1),
            unit: 'km',
            label: '주행 거리',
          ),
          _buildStatItem(
            icon: Icons.timer,
            value: _formatDuration(stats.totalDuration),
            unit: '',
            label: '주행 시간',
          ),
          _buildStatItem(
            icon: Icons.eco,
            value: stats.ecoSpeedRatio > 0
                ? '${(stats.ecoSpeedRatio * 100).toStringAsFixed(0)}%'
                : '0%',
            unit: '',
            label: '경제속도',
            valueColor: AppColors.success,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String unit,
    required String label,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: valueColor ?? AppColors.textPrimary,
                ),
              ),
              TextSpan(
                text: unit,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEventList() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timeline, size: 20),
              const SizedBox(width: 8),
              const Text(
                '실시간 이벤트',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                '총 ${_detector.events.length}건',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Expanded(
            child: _recentEvents.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.sensors,
                          size: 48,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isStarted
                              ? '주행 이벤트를 감지하고 있습니다...'
                              : '시작 버튼을 눌러 주행을 시작하세요',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _recentEvents.length,
                    itemBuilder: (context, index) {
                      return _buildEventCard(_recentEvents[index], index == 0);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(DetectedDrivingEvent event, bool isLatest) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isLatest
            ? (event.isNegative
                ? AppColors.error.withValues(alpha: 0.1)
                : AppColors.success.withValues(alpha: 0.1))
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLatest
              ? (event.isNegative ? AppColors.error : AppColors.success)
              : Colors.grey.shade200,
          width: isLatest ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // 아이콘
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: event.isNegative
                  ? AppColors.error.withValues(alpha: 0.1)
                  : AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                event.icon,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 내용
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.message,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatEventTime(event.timestamp),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // 점수 영향
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: event.isNegative
                  ? AppColors.error.withValues(alpha: 0.1)
                  : AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${event.scoreImpact > 0 ? '+' : ''}${event.scoreImpact}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: event.isNegative ? AppColors.error : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // 이벤트 요약
            if (_isStarted)
              Expanded(
                child: Row(
                  children: [
                    _buildEventSummary(
                      '🚀',
                      _detector.stats.rapidAccelerationCount,
                      AppColors.error,
                    ),
                    _buildEventSummary(
                      '🛑',
                      _detector.stats.hardBrakingCount,
                      AppColors.error,
                    ),
                    _buildEventSummary(
                      '↩️',
                      _detector.stats.sharpTurnCount,
                      AppColors.warning,
                    ),
                    _buildEventSummary(
                      '✨',
                      _detector.stats.smoothDrivingCount,
                      AppColors.success,
                    ),
                  ],
                ),
              ),

            const SizedBox(width: 16),

            // 시작/완료 버튼
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _isStarted ? _completeDriving : _startDriving,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isStarted ? AppColors.primary : AppColors.carColor,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isStarted ? Icons.flag : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isStarted ? '주행 완료' : '주행 시작',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventSummary(String emoji, int count, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 90) return AppColors.success;
    if (score >= 80) return AppColors.primary;
    if (score >= 70) return AppColors.warning;
    return AppColors.error;
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatEventTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}초 전';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}분 전';
    } else {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
  }

  void _showExitConfirmDialog() {
    final started = _isStarted;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('주행 종료'),
        content: Text(
          started
              ? '현재 주행을 종료하시겠습니까?\n지금까지의 기록이 저장됩니다.'
              : '주행을 취소하시겠습니까?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('계속하기'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (started) {
                _completeDriving();
              } else {
                context.pop();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: Text(started ? '종료 및 저장' : '취소'),
          ),
        ],
      ),
    );
  }
}
