import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

import 'driving_event_detector_service.dart';
import 'floating_overlay_service.dart';

/// 주행 분위기 상태
enum DrivingMood {
  calm,      // 평온 (초록) - 안정적인 주행
  normal,    // 보통 (파랑) - 일반 주행
  warning,   // 주의 (노랑) - 약간 거친 주행
  danger,    // 위험 (빨강) - 위험한 주행
}

/// 분위기 상태 정보
class AmbienceState {
  final DrivingMood mood;
  final Color borderColor;
  final double borderWidth;
  final double glowIntensity;
  final String? soundAsset;

  const AmbienceState({
    required this.mood,
    required this.borderColor,
    required this.borderWidth,
    required this.glowIntensity,
    this.soundAsset,
  });

  /// 평온 상태 (초록빛 테두리 + 자연 소리)
  static const calm = AmbienceState(
    mood: DrivingMood.calm,
    borderColor: Color(0xFF10B981),  // 에메랄드 그린
    borderWidth: 4.0,
    glowIntensity: 0.3,
    soundAsset: 'assets/sounds/nature_forest.mp3',
  );

  /// 보통 상태 (파란빛 테두리)
  static const normal = AmbienceState(
    mood: DrivingMood.normal,
    borderColor: Color(0xFF3B82F6),  // 블루
    borderWidth: 2.0,
    glowIntensity: 0.1,
    soundAsset: null,
  );

  /// 주의 상태 (노란빛 테두리 + 약한 경고음)
  static const warning = AmbienceState(
    mood: DrivingMood.warning,
    borderColor: Color(0xFFF59E0B),  // 앰버
    borderWidth: 4.0,
    glowIntensity: 0.4,
    soundAsset: 'assets/sounds/warning_soft.mp3',
  );

  /// 위험 상태 (빨간빛 테두리 + 경고음)
  static const danger = AmbienceState(
    mood: DrivingMood.danger,
    borderColor: Color(0xFFEF4444),  // 레드
    borderWidth: 6.0,
    glowIntensity: 0.6,
    soundAsset: 'assets/sounds/warning_alert.mp3',
  );
}

/// 주행 분위기 피드백 서비스
/// 주행 상태에 따라 화면 테두리 색상, 자연 소리/경고음 제공
/// 플로팅 오버레이와 연동하여 다른 앱 위에서도 상태 표시
class DrivingAmbienceService {
  static final DrivingAmbienceService _instance = DrivingAmbienceService._internal();
  factory DrivingAmbienceService() => _instance;
  DrivingAmbienceService._internal();

  // 플로팅 오버레이 서비스 연동
  final _overlayService = FloatingOverlayService();

  // 오디오 플레이어
  final AudioPlayer _ambiencePlayer = AudioPlayer();  // 배경음 (자연 소리)
  final AudioPlayer _alertPlayer = AudioPlayer();     // 효과음 (경고음)

  // 상태 스트림
  final _stateController = StreamController<AmbienceState>.broadcast();
  Stream<AmbienceState> get stateStream => _stateController.stream;

  // 현재 상태
  AmbienceState _currentState = AmbienceState.normal;
  AmbienceState get currentState => _currentState;

  // 이벤트 구독
  StreamSubscription<DetectedDrivingEvent>? _eventSubscription;

  // 상태 추적
  bool _isRunning = false;
  int _recentNegativeEvents = 0;
  int _consecutiveGoodSeconds = 0;
  DateTime? _lastNegativeEventTime;

  // 타이머
  Timer? _moodCheckTimer;

  /// 서비스 시작
  Future<void> start(DrivingEventDetectorService detector) async {
    if (_isRunning) return;
    _isRunning = true;

    // 플로팅 오버레이에 주행 시작 알림
    _overlayService.startDriving();

    // 초기 상태
    _updateState(AmbienceState.normal);

    // 이벤트 구독
    _eventSubscription = detector.eventStream.listen(_onDrivingEvent);

    // 주기적으로 분위기 체크 (1초마다)
    _moodCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _checkMood();
    });

    debugPrint('🌿 주행 분위기 서비스 시작');
  }

  /// 서비스 중지
  Future<void> stop() async {
    if (!_isRunning) return;
    _isRunning = false;

    // 플로팅 오버레이에 주행 종료 알림
    _overlayService.stopDriving();

    await _eventSubscription?.cancel();
    _moodCheckTimer?.cancel();
    await _ambiencePlayer.stop();
    await _alertPlayer.stop();

    _recentNegativeEvents = 0;
    _consecutiveGoodSeconds = 0;
    _lastNegativeEventTime = null;

    debugPrint('🛑 주행 분위기 서비스 중지');
  }

  /// 이벤트 처리
  void _onDrivingEvent(DetectedDrivingEvent event) {
    if (event.isNegative) {
      _recentNegativeEvents++;
      _consecutiveGoodSeconds = 0;
      _lastNegativeEventTime = DateTime.now();

      // 심각도에 따라 즉시 상태 변경
      if (event.severity > 0.7) {
        _updateState(AmbienceState.danger);
        _playAlert('danger');
      } else if (event.severity > 0.4) {
        _updateState(AmbienceState.warning);
        _playAlert('warning');
      }
    } else {
      // 긍정적 이벤트
      _consecutiveGoodSeconds += 5;  // 보너스
    }
  }

  /// 주기적 분위기 체크
  void _checkMood() {
    // 마지막 부정 이벤트 후 시간 경과
    final timeSinceNegative = _lastNegativeEventTime != null
        ? DateTime.now().difference(_lastNegativeEventTime!).inSeconds
        : 999;

    // 부정 이벤트 감소 (시간 경과에 따라)
    if (timeSinceNegative > 10 && _recentNegativeEvents > 0) {
      _recentNegativeEvents--;
    }

    // 연속 좋은 주행 시간 증가
    if (timeSinceNegative > 5) {
      _consecutiveGoodSeconds++;
    }

    // 분위기 결정
    AmbienceState newState;
    if (_recentNegativeEvents >= 3) {
      newState = AmbienceState.danger;
    } else if (_recentNegativeEvents >= 1) {
      newState = AmbienceState.warning;
    } else if (_consecutiveGoodSeconds >= 30) {
      newState = AmbienceState.calm;
    } else {
      newState = AmbienceState.normal;
    }

    // 상태가 변경되면 업데이트
    if (newState.mood != _currentState.mood) {
      _updateState(newState);
    }
  }

  /// 상태 업데이트
  void _updateState(AmbienceState state) {
    _currentState = state;
    _stateController.add(state);

    // 플로팅 오버레이에도 상태 전달
    _overlayService.updateAmbienceState(state, isDriving: true);

    debugPrint('🎨 분위기 변경: ${state.mood.name}');

    // 배경음 관리
    _updateAmbientSound(state);
  }

  /// 배경음 업데이트
  Future<void> _updateAmbientSound(AmbienceState state) async {
    if (state.mood == DrivingMood.calm) {
      // 평온 상태: 자연 소리 재생
      await _playNatureSound();
    } else {
      // 다른 상태: 자연 소리 페이드아웃
      await _fadeOutAmbience();
    }
  }

  /// 자연 소리 재생
  Future<void> _playNatureSound() async {
    try {
      // 이미 재생 중이면 무시
      if (_ambiencePlayer.state == PlayerState.playing) return;

      await _ambiencePlayer.setVolume(0.3);
      await _ambiencePlayer.setReleaseMode(ReleaseMode.loop);

      // Mock: 실제 파일이 없으면 조용히 실패
      // 실제 앱에서는 자연 소리 에셋 필요
      // await _ambiencePlayer.play(AssetSource('sounds/nature_forest.mp3'));

      debugPrint('🌲 자연 소리 재생 시작');
    } catch (e) {
      debugPrint('자연 소리 재생 실패 (에셋 없음): $e');
    }
  }

  /// 배경음 페이드아웃
  Future<void> _fadeOutAmbience() async {
    if (_ambiencePlayer.state != PlayerState.playing) return;

    // 점진적 볼륨 감소
    for (double vol = 0.3; vol > 0; vol -= 0.05) {
      await _ambiencePlayer.setVolume(vol);
      await Future.delayed(const Duration(milliseconds: 50));
    }
    await _ambiencePlayer.stop();
    debugPrint('🌲 자연 소리 페이드아웃');
  }

  /// 경고음 재생
  Future<void> _playAlert(String type) async {
    try {
      await _alertPlayer.setVolume(type == 'danger' ? 0.8 : 0.5);

      // Mock: 실제 파일이 없으면 시스템 사운드 사용 가능
      // 실제 앱에서는 경고음 에셋 필요
      // await _alertPlayer.play(AssetSource('sounds/warning_$type.mp3'));

      debugPrint('🔔 경고음 재생: $type');
    } catch (e) {
      debugPrint('경고음 재생 실패 (에셋 없음): $e');
    }
  }

  /// 리소스 정리
  void dispose() {
    stop();
    _stateController.close();
    _ambiencePlayer.dispose();
    _alertPlayer.dispose();
  }
}

/// 테두리 글로우 효과 위젯
class AmbienceBorderWidget extends StatelessWidget {
  final Widget child;
  final AmbienceState state;

  const AmbienceBorderWidget({
    super.key,
    required this.child,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        border: Border.all(
          color: state.borderColor,
          width: state.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: state.borderColor.withValues(alpha: state.glowIntensity),
            blurRadius: 20,
            spreadRadius: 5,
          ),
          BoxShadow(
            color: state.borderColor.withValues(alpha: state.glowIntensity * 0.5),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// 애니메이션 테두리 글로우 효과 위젯 (펄스 효과)
class AnimatedAmbienceBorder extends StatefulWidget {
  final Widget child;
  final AmbienceState state;

  const AnimatedAmbienceBorder({
    super.key,
    required this.child,
    required this.state,
  });

  @override
  State<AnimatedAmbienceBorder> createState() => _AnimatedAmbienceBorderState();
}

class _AnimatedAmbienceBorderState extends State<AnimatedAmbienceBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _glowAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // 위험/경고 상태에서만 펄스 애니메이션
    _updateAnimation();
  }

  @override
  void didUpdateWidget(AnimatedAmbienceBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.mood != widget.state.mood) {
      _updateAnimation();
    }
  }

  void _updateAnimation() {
    if (widget.state.mood == DrivingMood.danger ||
        widget.state.mood == DrivingMood.warning) {
      _controller.repeat(reverse: true);
    } else if (widget.state.mood == DrivingMood.calm) {
      // 평온 상태: 천천히 부드러운 펄스
      _controller.duration = const Duration(milliseconds: 3000);
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        final intensity = widget.state.glowIntensity * _glowAnimation.value;

        return Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: widget.state.borderColor,
              width: widget.state.borderWidth,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.state.borderColor.withValues(alpha: intensity),
                blurRadius: 20 * _glowAnimation.value,
                spreadRadius: 5,
              ),
              BoxShadow(
                color: widget.state.borderColor.withValues(alpha: intensity * 0.5),
                blurRadius: 40 * _glowAnimation.value,
                spreadRadius: 10,
              ),
            ],
          ),
          child: widget.child,
        );
      },
    );
  }
}

/// 분위기 상태 표시 배지
class AmbienceMoodBadge extends StatelessWidget {
  final AmbienceState state;

  const AmbienceMoodBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: state.borderColor.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: state.borderColor, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getMoodIcon(),
            color: state.borderColor,
            size: 16,
          ),
          const SizedBox(width: 6),
          Text(
            _getMoodText(),
            style: TextStyle(
              color: state.borderColor,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getMoodIcon() {
    switch (state.mood) {
      case DrivingMood.calm:
        return Icons.spa;
      case DrivingMood.normal:
        return Icons.directions_car;
      case DrivingMood.warning:
        return Icons.warning_amber;
      case DrivingMood.danger:
        return Icons.error;
    }
  }

  String _getMoodText() {
    switch (state.mood) {
      case DrivingMood.calm:
        return '평온한 주행';
      case DrivingMood.normal:
        return '일반 주행';
      case DrivingMood.warning:
        return '주의 필요';
      case DrivingMood.danger:
        return '위험 감지';
    }
  }
}
