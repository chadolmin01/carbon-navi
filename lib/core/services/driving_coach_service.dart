import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';

import 'driving_event_detector_service.dart';

/// 코칭 설정
class CoachingSettings {
  final bool voiceEnabled;       // 음성 피드백 활성화
  final bool vibrationEnabled;   // 진동 피드백 활성화
  final bool positiveEnabled;    // 긍정적 피드백 활성화
  final double voiceSpeed;       // 음성 속도 (0.5 ~ 2.0)
  final double voiceVolume;      // 음성 볼륨 (0.0 ~ 1.0)

  const CoachingSettings({
    this.voiceEnabled = true,
    this.vibrationEnabled = true,
    this.positiveEnabled = true,
    this.voiceSpeed = 1.0,
    this.voiceVolume = 0.8,
  });

  CoachingSettings copyWith({
    bool? voiceEnabled,
    bool? vibrationEnabled,
    bool? positiveEnabled,
    double? voiceSpeed,
    double? voiceVolume,
  }) {
    return CoachingSettings(
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      positiveEnabled: positiveEnabled ?? this.positiveEnabled,
      voiceSpeed: voiceSpeed ?? this.voiceSpeed,
      voiceVolume: voiceVolume ?? this.voiceVolume,
    );
  }
}

/// 실시간 주행 코칭 서비스
class DrivingCoachService {
  static final DrivingCoachService _instance = DrivingCoachService._internal();
  factory DrivingCoachService() => _instance;
  DrivingCoachService._internal();

  final FlutterTts _tts = FlutterTts();
  StreamSubscription<DetectedDrivingEvent>? _eventSubscription;

  CoachingSettings _settings = const CoachingSettings();
  CoachingSettings get settings => _settings;

  bool _isInitialized = false;
  bool _isCoaching = false;
  bool get isCoaching => _isCoaching;

  // TTS 상태
  bool _isSpeaking = false;
  final List<String> _speechQueue = [];

  // 진동 패턴 정의
  static const _rapidAccelVibration = [0, 100, 50, 100];        // 짧은 2회
  static const _hardBrakeVibration = [0, 300, 100, 300];        // 긴 2회
  static const _sharpTurnVibration = [0, 150, 50, 150, 50, 150]; // 중간 3회
  static const _speedingVibration = [0, 500];                    // 긴 1회
  static const _positiveVibration = [0, 50];                     // 짧은 1회

  /// 초기화
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // TTS 초기화
      await _tts.setLanguage('ko-KR');
      await _tts.setSpeechRate(_settings.voiceSpeed);
      await _tts.setVolume(_settings.voiceVolume);
      await _tts.setPitch(1.0);

      // TTS 완료 콜백
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _processNextSpeech();
      });

      // 진동 지원 확인
      final hasVibrator = await Vibration.hasVibrator() ?? false;
      if (!hasVibrator) {
        debugPrint('⚠️ 이 기기는 진동을 지원하지 않습니다');
      }

      _isInitialized = true;
      debugPrint('✅ 주행 코칭 서비스 초기화 완료');
    } catch (e) {
      debugPrint('❌ 주행 코칭 서비스 초기화 실패: $e');
    }
  }

  /// 설정 변경
  Future<void> updateSettings(CoachingSettings newSettings) async {
    _settings = newSettings;
    await _tts.setSpeechRate(newSettings.voiceSpeed);
    await _tts.setVolume(newSettings.voiceVolume);
  }

  /// 코칭 시작
  Future<void> startCoaching(DrivingEventDetectorService detector) async {
    if (_isCoaching) return;
    if (!_isInitialized) await initialize();

    _isCoaching = true;

    // 이벤트 구독
    _eventSubscription = detector.eventStream.listen(_onDrivingEvent);

    // 시작 안내
    await _speak('주행 코칭을 시작합니다. 안전 운전하세요.');
    debugPrint('🎙️ 주행 코칭 시작');
  }

  /// 코칭 중지
  Future<void> stopCoaching() async {
    if (!_isCoaching) return;

    _isCoaching = false;
    await _eventSubscription?.cancel();
    _eventSubscription = null;

    // 종료 안내
    await _speak('주행 코칭을 종료합니다. 수고하셨습니다.');
    debugPrint('🎙️ 주행 코칭 종료');
  }

  /// 이벤트 처리
  void _onDrivingEvent(DetectedDrivingEvent event) {
    // 긍정적 이벤트 필터링
    if (!event.isNegative && !_settings.positiveEnabled) {
      return;
    }

    // 음성 피드백
    if (_settings.voiceEnabled) {
      _speak(_getVoiceMessage(event));
    }

    // 진동 피드백
    if (_settings.vibrationEnabled) {
      _vibrate(event);
    }
  }

  /// 음성 메시지 생성
  String _getVoiceMessage(DetectedDrivingEvent event) {
    switch (event.type) {
      case DetectedEventType.rapidAcceleration:
        return '급가속입니다. 부드럽게 출발하세요.';
      case DetectedEventType.hardBraking:
        return '급제동입니다. 미리 감속하세요.';
      case DetectedEventType.sharpLeftTurn:
        return '급좌회전입니다. 천천히 돌아가세요.';
      case DetectedEventType.sharpRightTurn:
        return '급우회전입니다. 천천히 돌아가세요.';
      case DetectedEventType.speeding:
        final speed = event.speed?.toStringAsFixed(0) ?? '?';
        return '과속입니다. 현재 $speed킬로미터. 속도를 줄여주세요.';
      case DetectedEventType.smoothDriving:
        return '안정적인 주행입니다. 잘하고 있어요!';
      case DetectedEventType.ecoSpeed:
        return '경제속도를 유지하고 있습니다. 좋아요!';
      case DetectedEventType.idling:
        return '장시간 정차 중입니다. 시동을 끄면 연료를 절약할 수 있어요.';
    }
  }

  /// TTS 음성 출력
  Future<void> _speak(String text) async {
    if (!_settings.voiceEnabled) return;

    // 큐에 추가
    _speechQueue.add(text);

    // 현재 말하고 있지 않으면 처리 시작
    if (!_isSpeaking) {
      _processNextSpeech();
    }
  }

  /// 다음 음성 처리
  Future<void> _processNextSpeech() async {
    if (_speechQueue.isEmpty || _isSpeaking) return;

    _isSpeaking = true;
    final text = _speechQueue.removeAt(0);

    try {
      await _tts.speak(text);
    } catch (e) {
      debugPrint('❌ TTS 오류: $e');
      _isSpeaking = false;
      _processNextSpeech();
    }
  }

  /// 진동 출력
  Future<void> _vibrate(DetectedDrivingEvent event) async {
    if (!_settings.vibrationEnabled) return;

    try {
      final hasVibrator = await Vibration.hasVibrator() ?? false;
      if (!hasVibrator) return;

      List<int> pattern;
      switch (event.type) {
        case DetectedEventType.rapidAcceleration:
          pattern = _rapidAccelVibration;
          break;
        case DetectedEventType.hardBraking:
          pattern = _hardBrakeVibration;
          break;
        case DetectedEventType.sharpLeftTurn:
        case DetectedEventType.sharpRightTurn:
          pattern = _sharpTurnVibration;
          break;
        case DetectedEventType.speeding:
          pattern = _speedingVibration;
          break;
        case DetectedEventType.smoothDriving:
        case DetectedEventType.ecoSpeed:
          pattern = _positiveVibration;
          break;
        case DetectedEventType.idling:
          pattern = _positiveVibration;
          break;
      }

      // 심각도에 따라 강도 조절
      final intensity = (event.severity * 255).toInt().clamp(128, 255);
      await Vibration.vibrate(pattern: pattern, intensities: [intensity]);
    } catch (e) {
      debugPrint('❌ 진동 오류: $e');
    }
  }

  /// 즉시 음성 안내 (수동 호출용)
  Future<void> announceMessage(String message) async {
    await _speak(message);
  }

  /// 현재 점수 안내
  Future<void> announceScore(double score) async {
    final grade = _getGrade(score);
    await _speak('현재 점수는 ${score.toStringAsFixed(0)}점, $grade 등급입니다.');
  }

  String _getGrade(double score) {
    if (score >= 95) return '플래티넘';
    if (score >= 90) return '골드';
    if (score >= 85) return '실버';
    if (score >= 80) return '브론즈';
    if (score >= 75) return '그린';
    if (score >= 70) return '블루';
    if (score >= 60) return '일반';
    return '주의';
  }

  /// 도착 안내
  Future<void> announceArrival(DrivingSessionStats stats) async {
    final score = stats.currentScore;
    final grade = _getGrade(score);
    final distance = stats.totalDistance.toStringAsFixed(1);

    await _speak(
      '목적지에 도착했습니다. '
      '총 $distance 킬로미터 주행, '
      '최종 점수 ${score.toStringAsFixed(0)}점, $grade 등급입니다. '
      '수고하셨습니다.'
    );
  }

  /// 리소스 정리
  Future<void> dispose() async {
    await stopCoaching();
    await _tts.stop();
  }
}
