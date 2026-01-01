import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';

/// 주행 이벤트 타입
enum DetectedEventType {
  rapidAcceleration,    // 급가속
  hardBraking,          // 급제동
  sharpLeftTurn,        // 급좌회전
  sharpRightTurn,       // 급우회전
  speeding,             // 과속
  smoothDriving,        // 안정 주행
  ecoSpeed,             // 경제속도 유지
  idling,               // 공회전
}

/// 감지된 이벤트 정보
class DetectedDrivingEvent {
  final DetectedEventType type;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final double? speed;           // km/h
  final double? acceleration;    // m/s²
  final double severity;         // 0.0 ~ 1.0 (심각도)
  final String message;          // 사용자에게 보여줄 메시지

  DetectedDrivingEvent({
    required this.type,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.speed,
    this.acceleration,
    required this.severity,
    required this.message,
  });

  /// 점수 영향 (양수: 가점, 음수: 감점)
  int get scoreImpact {
    switch (type) {
      case DetectedEventType.rapidAcceleration:
        return -3;
      case DetectedEventType.hardBraking:
        return -4;
      case DetectedEventType.sharpLeftTurn:
      case DetectedEventType.sharpRightTurn:
        return -2;
      case DetectedEventType.speeding:
        return -5;
      case DetectedEventType.smoothDriving:
        return 2;
      case DetectedEventType.ecoSpeed:
        return 3;
      case DetectedEventType.idling:
        return -1;
    }
  }

  /// 이벤트가 부정적인지 여부
  bool get isNegative => scoreImpact < 0;

  /// 이벤트 아이콘
  String get icon {
    switch (type) {
      case DetectedEventType.rapidAcceleration:
        return '🚀';
      case DetectedEventType.hardBraking:
        return '🛑';
      case DetectedEventType.sharpLeftTurn:
        return '↩️';
      case DetectedEventType.sharpRightTurn:
        return '↪️';
      case DetectedEventType.speeding:
        return '⚡';
      case DetectedEventType.smoothDriving:
        return '✨';
      case DetectedEventType.ecoSpeed:
        return '🌿';
      case DetectedEventType.idling:
        return '⏸️';
    }
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'timestamp': timestamp.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'speed': speed,
    'acceleration': acceleration,
    'severity': severity,
    'message': message,
    'scoreImpact': scoreImpact,
  };
}

/// 주행 통계
class DrivingSessionStats {
  int rapidAccelerationCount = 0;
  int hardBrakingCount = 0;
  int sharpTurnCount = 0;
  int speedingCount = 0;
  int smoothDrivingCount = 0;
  int ecoSpeedCount = 0;

  double totalDistance = 0;       // km
  double maxSpeed = 0;            // km/h
  double avgSpeed = 0;            // km/h
  double totalScoreImpact = 0;

  Duration ecoSpeedDuration = Duration.zero;
  Duration totalDuration = Duration.zero;

  /// 실시간 점수 (100점 기준)
  double get currentScore {
    // 기본 100점에서 감점/가점
    double score = 100 + totalScoreImpact;
    return score.clamp(0, 100);
  }

  /// 에코 드라이빙 비율
  double get ecoSpeedRatio {
    if (totalDuration.inSeconds == 0) return 0;
    return ecoSpeedDuration.inSeconds / totalDuration.inSeconds;
  }

  Map<String, dynamic> toJson() => {
    'rapidAccelerationCount': rapidAccelerationCount,
    'hardBrakingCount': hardBrakingCount,
    'sharpTurnCount': sharpTurnCount,
    'speedingCount': speedingCount,
    'smoothDrivingCount': smoothDrivingCount,
    'ecoSpeedCount': ecoSpeedCount,
    'totalDistance': totalDistance,
    'maxSpeed': maxSpeed,
    'avgSpeed': avgSpeed,
    'totalScoreImpact': totalScoreImpact,
    'currentScore': currentScore,
    'ecoSpeedRatio': ecoSpeedRatio,
  };
}

/// 실시간 주행 이벤트 감지 서비스
class DrivingEventDetectorService {
  static final DrivingEventDetectorService _instance = DrivingEventDetectorService._internal();
  factory DrivingEventDetectorService() => _instance;
  DrivingEventDetectorService._internal();

  // 센서 구독
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<UserAccelerometerEvent>? _userAccelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  StreamSubscription<Position>? _positionSubscription;

  // 이벤트 스트림
  final _eventController = StreamController<DetectedDrivingEvent>.broadcast();
  Stream<DetectedDrivingEvent> get eventStream => _eventController.stream;

  // 현재 세션 통계
  final DrivingSessionStats _stats = DrivingSessionStats();
  DrivingSessionStats get stats => _stats;

  // 감지된 이벤트 기록
  final List<DetectedDrivingEvent> _events = [];
  List<DetectedDrivingEvent> get events => List.unmodifiable(_events);

  // 현재 상태
  bool _isRunning = false;
  bool get isRunning => _isRunning;

  DateTime? _sessionStartTime;
  DateTime? _lastEventTime;
  Position? _lastPosition;
  double _lastSpeed = 0;

  // 가속도 데이터 버퍼 (노이즈 필터링용)
  final List<double> _accelXBuffer = [];
  final List<double> _accelYBuffer = [];
  final List<double> _accelZBuffer = [];
  static const int _bufferSize = 10;

  // 감지 임계값 설정
  static const double _rapidAccelThreshold = 3.5;   // m/s² (급가속)
  static const double _hardBrakeThreshold = -4.0;   // m/s² (급제동)
  static const double _sharpTurnThreshold = 5.0;    // m/s² (급회전 - 횡가속도)
  static const double _speedingThreshold = 110.0;   // km/h (과속)
  static const double _ecoSpeedMin = 60.0;          // km/h (경제속도 최소)
  static const double _ecoSpeedMax = 80.0;          // km/h (경제속도 최대)
  static const double _idlingSpeedThreshold = 5.0;  // km/h (공회전 판단)
  static const Duration _idlingDuration = Duration(seconds: 60);  // 공회전 판단 시간

  // 이벤트 쿨다운 (같은 이벤트 연속 감지 방지)
  final Map<DetectedEventType, DateTime> _lastEventByType = {};
  static const Duration _eventCooldown = Duration(seconds: 3);

  // 경제속도 유지 추적
  DateTime? _ecoSpeedStartTime;
  static const Duration _ecoSpeedMinDuration = Duration(seconds: 30);

  // 공회전 추적
  DateTime? _idlingStartTime;

  /// 감지 시작
  Future<void> startDetection() async {
    if (_isRunning) return;

    _isRunning = true;
    _sessionStartTime = DateTime.now();
    _resetStats();

    debugPrint('🚗 주행 이벤트 감지 시작');

    // 가속도계 구독 (중력 포함)
    _accelerometerSubscription = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onAccelerometerEvent);

    // 사용자 가속도계 구독 (중력 제외 - 순수 움직임)
    _userAccelerometerSubscription = userAccelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onUserAccelerometerEvent);

    // 자이로스코프 구독 (회전 감지)
    _gyroscopeSubscription = gyroscopeEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen(_onGyroscopeEvent);

    // GPS 위치 구독
    _startLocationTracking();
  }

  /// 감지 중지
  Future<void> stopDetection() async {
    if (!_isRunning) return;

    _isRunning = false;

    // 세션 종료 시간 계산
    if (_sessionStartTime != null) {
      _stats.totalDuration = DateTime.now().difference(_sessionStartTime!);
    }

    await _accelerometerSubscription?.cancel();
    await _userAccelerometerSubscription?.cancel();
    await _gyroscopeSubscription?.cancel();
    await _positionSubscription?.cancel();

    _accelerometerSubscription = null;
    _userAccelerometerSubscription = null;
    _gyroscopeSubscription = null;
    _positionSubscription = null;

    debugPrint('🛑 주행 이벤트 감지 중지');
    debugPrint('📊 세션 통계: ${_stats.toJson()}');
  }

  /// 위치 추적 시작
  void _startLocationTracking() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,  // 5m마다 업데이트
        ),
      ).listen(_onPositionUpdate);
    } catch (e) {
      debugPrint('❌ 위치 추적 시작 실패: $e');
    }
  }

  /// 가속도계 이벤트 처리 (중력 포함)
  void _onAccelerometerEvent(AccelerometerEvent event) {
    // 버퍼에 추가
    _addToBuffer(_accelXBuffer, event.x);
    _addToBuffer(_accelYBuffer, event.y);
    _addToBuffer(_accelZBuffer, event.z);
  }

  /// 사용자 가속도계 이벤트 처리 (중력 제외 - 핵심!)
  void _onUserAccelerometerEvent(UserAccelerometerEvent event) {
    if (!_isRunning) return;

    // 이동 평균으로 노이즈 필터링 (향후 정밀 분석에 활용)
    // ignore: unused_local_variable
    final smoothAccel = _getSmoothedValue(_accelXBuffer) +
        _getSmoothedValue(_accelYBuffer) +
        _getSmoothedValue(_accelZBuffer);

    // 전진/후진 가속도 (Y축 - 차량 진행 방향)
    final forwardAccel = event.y;

    // 횡가속도 (X축 - 좌우 회전)
    final lateralAccel = event.x;

    // 급가속 감지
    if (forwardAccel > _rapidAccelThreshold) {
      _detectEvent(
        type: DetectedEventType.rapidAcceleration,
        acceleration: forwardAccel,
        severity: _calculateSeverity(forwardAccel, _rapidAccelThreshold, 8.0),
        message: '급가속이 감지되었습니다. 부드럽게 출발해주세요.',
      );
    }

    // 급제동 감지
    if (forwardAccel < _hardBrakeThreshold) {
      _detectEvent(
        type: DetectedEventType.hardBraking,
        acceleration: forwardAccel,
        severity: _calculateSeverity(forwardAccel.abs(), _hardBrakeThreshold.abs(), 10.0),
        message: '급제동이 감지되었습니다. 미리 감속해주세요.',
      );
    }

    // 급회전 감지
    if (lateralAccel.abs() > _sharpTurnThreshold) {
      final isLeft = lateralAccel < 0;
      _detectEvent(
        type: isLeft ? DetectedEventType.sharpLeftTurn : DetectedEventType.sharpRightTurn,
        acceleration: lateralAccel,
        severity: _calculateSeverity(lateralAccel.abs(), _sharpTurnThreshold, 10.0),
        message: isLeft
            ? '급좌회전이 감지되었습니다. 천천히 회전해주세요.'
            : '급우회전이 감지되었습니다. 천천히 회전해주세요.',
      );
    }
  }

  /// 자이로스코프 이벤트 처리 (보조 데이터)
  void _onGyroscopeEvent(GyroscopeEvent event) {
    // 추후 급회전 정밀 감지에 활용 가능
  }

  /// GPS 위치 업데이트 처리
  void _onPositionUpdate(Position position) {
    if (!_isRunning) return;

    final speed = position.speed * 3.6;  // m/s -> km/h

    // 속도 업데이트
    _lastSpeed = speed;
    _stats.maxSpeed = max(_stats.maxSpeed, speed);

    // 거리 계산
    if (_lastPosition != null) {
      final distance = Geolocator.distanceBetween(
        _lastPosition!.latitude,
        _lastPosition!.longitude,
        position.latitude,
        position.longitude,
      ) / 1000;  // m -> km
      _stats.totalDistance += distance;
    }
    _lastPosition = position;

    // 과속 감지
    if (speed > _speedingThreshold) {
      _detectEvent(
        type: DetectedEventType.speeding,
        speed: speed,
        severity: _calculateSeverity(speed, _speedingThreshold, 150.0),
        message: '과속입니다! 현재 ${speed.toStringAsFixed(0)}km/h. 속도를 줄여주세요.',
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }

    // 경제속도 유지 감지
    if (speed >= _ecoSpeedMin && speed <= _ecoSpeedMax) {
      if (_ecoSpeedStartTime == null) {
        _ecoSpeedStartTime = DateTime.now();
      } else {
        final duration = DateTime.now().difference(_ecoSpeedStartTime!);
        if (duration >= _ecoSpeedMinDuration) {
          _stats.ecoSpeedDuration += const Duration(seconds: 1);

          // 30초마다 경제속도 보너스
          if (duration.inSeconds % 30 == 0) {
            _detectEvent(
              type: DetectedEventType.ecoSpeed,
              speed: speed,
              severity: 0.0,
              message: '경제속도(60-80km/h)를 잘 유지하고 있습니다! 🌿',
              latitude: position.latitude,
              longitude: position.longitude,
            );
          }
        }
      }
    } else {
      _ecoSpeedStartTime = null;
    }

    // 공회전 감지
    if (speed < _idlingSpeedThreshold) {
      if (_idlingStartTime == null) {
        _idlingStartTime = DateTime.now();
      } else {
        final duration = DateTime.now().difference(_idlingStartTime!);
        if (duration >= _idlingDuration) {
          _detectEvent(
            type: DetectedEventType.idling,
            speed: speed,
            severity: _calculateSeverity(duration.inSeconds.toDouble(), 60, 180),
            message: '장시간 정차 중입니다. 시동을 끄시면 연료를 절약할 수 있습니다.',
            latitude: position.latitude,
            longitude: position.longitude,
          );
          _idlingStartTime = DateTime.now();  // 다음 감지를 위해 리셋
        }
      }
    } else {
      _idlingStartTime = null;
    }

    // 안정 주행 체크 (10초간 이벤트 없으면)
    if (_lastEventTime != null) {
      final timeSinceLastEvent = DateTime.now().difference(_lastEventTime!);
      if (timeSinceLastEvent >= const Duration(seconds: 30) && speed > 20) {
        _detectEvent(
          type: DetectedEventType.smoothDriving,
          speed: speed,
          severity: 0.0,
          message: '안정적인 주행을 유지하고 있습니다! ✨',
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }
    }
  }

  /// 이벤트 감지 및 발행
  void _detectEvent({
    required DetectedEventType type,
    double? acceleration,
    double? speed,
    required double severity,
    required String message,
    double? latitude,
    double? longitude,
  }) {
    // 쿨다운 체크
    final lastEvent = _lastEventByType[type];
    if (lastEvent != null && DateTime.now().difference(lastEvent) < _eventCooldown) {
      return;
    }
    _lastEventByType[type] = DateTime.now();

    final event = DetectedDrivingEvent(
      type: type,
      timestamp: DateTime.now(),
      latitude: latitude ?? _lastPosition?.latitude,
      longitude: longitude ?? _lastPosition?.longitude,
      speed: speed ?? _lastSpeed,
      acceleration: acceleration,
      severity: severity,
      message: message,
    );

    _events.add(event);
    _eventController.add(event);

    // 통계 업데이트
    _updateStats(event);

    // 부정적 이벤트인 경우에만 마지막 이벤트 시간 업데이트
    if (event.isNegative) {
      _lastEventTime = DateTime.now();
    }

    debugPrint('${event.icon} ${event.type.name}: ${event.message} (영향: ${event.scoreImpact}점)');
  }

  /// 통계 업데이트
  void _updateStats(DetectedDrivingEvent event) {
    _stats.totalScoreImpact += event.scoreImpact;

    switch (event.type) {
      case DetectedEventType.rapidAcceleration:
        _stats.rapidAccelerationCount++;
        break;
      case DetectedEventType.hardBraking:
        _stats.hardBrakingCount++;
        break;
      case DetectedEventType.sharpLeftTurn:
      case DetectedEventType.sharpRightTurn:
        _stats.sharpTurnCount++;
        break;
      case DetectedEventType.speeding:
        _stats.speedingCount++;
        break;
      case DetectedEventType.smoothDriving:
        _stats.smoothDrivingCount++;
        break;
      case DetectedEventType.ecoSpeed:
        _stats.ecoSpeedCount++;
        break;
      case DetectedEventType.idling:
        break;
    }
  }

  /// 버퍼에 값 추가
  void _addToBuffer(List<double> buffer, double value) {
    buffer.add(value);
    if (buffer.length > _bufferSize) {
      buffer.removeAt(0);
    }
  }

  /// 이동 평균 계산
  double _getSmoothedValue(List<double> buffer) {
    if (buffer.isEmpty) return 0;
    return buffer.reduce((a, b) => a + b) / buffer.length;
  }

  /// 심각도 계산 (0.0 ~ 1.0)
  double _calculateSeverity(double value, double threshold, double max) {
    if (value <= threshold) return 0.0;
    return ((value - threshold) / (max - threshold)).clamp(0.0, 1.0);
  }

  /// 통계 초기화
  void _resetStats() {
    _stats.rapidAccelerationCount = 0;
    _stats.hardBrakingCount = 0;
    _stats.sharpTurnCount = 0;
    _stats.speedingCount = 0;
    _stats.smoothDrivingCount = 0;
    _stats.ecoSpeedCount = 0;
    _stats.totalDistance = 0;
    _stats.maxSpeed = 0;
    _stats.avgSpeed = 0;
    _stats.totalScoreImpact = 0;
    _stats.ecoSpeedDuration = Duration.zero;
    _stats.totalDuration = Duration.zero;

    _events.clear();
    _lastEventByType.clear();
    _lastEventTime = null;
    _lastPosition = null;
    _lastSpeed = 0;
    _ecoSpeedStartTime = null;
    _idlingStartTime = null;

    _accelXBuffer.clear();
    _accelYBuffer.clear();
    _accelZBuffer.clear();
  }

  /// 리소스 정리
  void dispose() {
    stopDetection();
    _eventController.close();
  }
}
