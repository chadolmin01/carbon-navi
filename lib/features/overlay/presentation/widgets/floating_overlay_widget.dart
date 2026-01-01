import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../../core/services/driving_ambience_service.dart';

/// 플로팅 오버레이 위젯
/// 다른 앱 위에 표시되는 작은 원형 버튼
/// 주행 분위기에 따라 색상/효과가 변경됨
class FloatingOverlayWidget extends StatefulWidget {
  const FloatingOverlayWidget({super.key});

  @override
  State<FloatingOverlayWidget> createState() => _FloatingOverlayWidgetState();
}

class _FloatingOverlayWidgetState extends State<FloatingOverlayWidget>
    with TickerProviderStateMixin {
  late AnimationController _breathingController;
  late Animation<double> _breathingAnimation;

  // 분위기 펄스 애니메이션 (warning/danger용)
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // 오버레이 데이터
  int _treeLevel = 1;
  String _driverGrade = 'D';
  int _points = 0;
  bool _isExpanded = false;

  // 주행 분위기 상태
  DrivingMood _currentMood = DrivingMood.normal;
  bool _isDriving = false;

  StreamSubscription? _dataSubscription;

  @override
  void initState() {
    super.initState();

    // 숨쉬는 애니메이션
    _breathingController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _breathingAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOut),
    );

    // 분위기 펄스 애니메이션
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 메인 앱에서 전송하는 데이터 수신 (Android 전용, 웹에서는 사용 안함)
    if (!kIsWeb) {
      _initOverlayListener();
    }
  }

  Future<void> _initOverlayListener() async {
    // flutter_overlay_window는 Android 전용이므로 동적으로 import
    // 웹에서는 이 코드가 실행되지 않음
  }

  /// 분위기 상태 업데이트 (외부에서 호출)
  void updateMood(DrivingMood mood, {bool isDriving = true}) {
    if (_currentMood != mood || _isDriving != isDriving) {
      setState(() {
        _currentMood = mood;
        _isDriving = isDriving;
      });
      _updatePulseAnimation();
    }
  }

  void _updatePulseAnimation() {
    if (_currentMood == DrivingMood.danger) {
      _pulseController.duration = const Duration(milliseconds: 500);
      _pulseController.repeat(reverse: true);
    } else if (_currentMood == DrivingMood.warning) {
      _pulseController.duration = const Duration(milliseconds: 800);
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _breathingController.dispose();
    _pulseController.dispose();
    _dataSubscription?.cancel();
    super.dispose();
  }

  // 나무 레벨에 따른 이모지
  String get _treeEmoji {
    if (_treeLevel <= 1) return '🌱';
    if (_treeLevel <= 3) return '🌿';
    if (_treeLevel <= 5) return '🌳';
    return '🌲';
  }

  // 분위기에 따른 아이콘
  String get _moodEmoji {
    if (!_isDriving) return _treeEmoji;
    switch (_currentMood) {
      case DrivingMood.calm:
        return '🌿';
      case DrivingMood.normal:
        return _treeEmoji;
      case DrivingMood.warning:
        return '⚠️';
      case DrivingMood.danger:
        return '🚨';
    }
  }

  // 분위기에 따른 메인 색상
  Color get _moodColor {
    if (!_isDriving) return const Color(0xFF10B981);
    switch (_currentMood) {
      case DrivingMood.calm:
        return const Color(0xFF10B981);  // 에메랄드 그린
      case DrivingMood.normal:
        return const Color(0xFF3B82F6);  // 블루
      case DrivingMood.warning:
        return const Color(0xFFF59E0B);  // 앰버
      case DrivingMood.danger:
        return const Color(0xFFEF4444);  // 레드
    }
  }

  // 분위기에 따른 보조 색상
  Color get _moodSecondaryColor {
    if (!_isDriving) return const Color(0xFF059669);
    switch (_currentMood) {
      case DrivingMood.calm:
        return const Color(0xFF059669);
      case DrivingMood.normal:
        return const Color(0xFF2563EB);
      case DrivingMood.warning:
        return const Color(0xFFD97706);
      case DrivingMood.danger:
        return const Color(0xFFDC2626);
    }
  }

  // 등급에 따른 색상
  Color get _gradeColor {
    switch (_driverGrade) {
      case 'S':
        return const Color(0xFFFFD700);
      case 'A':
        return const Color(0xFF10B981);
      case 'B':
        return const Color(0xFF3B82F6);
      case 'C':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF6B7280);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        onDoubleTap: () async {
          // 더블탭: 메인 앱 열기 (Android 전용)
        },
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            final glowIntensity = _currentMood == DrivingMood.danger
                ? 0.6 + (_pulseAnimation.value * 0.4)
                : _currentMood == DrivingMood.warning
                    ? 0.4 + (_pulseAnimation.value * 0.3)
                    : 0.4;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: _isExpanded ? 160 : 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_moodColor, _moodSecondaryColor],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: _moodColor.withValues(alpha: glowIntensity),
                    blurRadius: 12 + (_pulseAnimation.value * 8),
                    spreadRadius: _pulseAnimation.value * 4,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _isExpanded ? _buildExpandedContent() : _buildCollapsedContent(),
            );
          },
        ),
      ),
    );
  }

  // 축소된 상태 (나무/분위기 아이콘만 표시)
  Widget _buildCollapsedContent() {
    return AnimatedBuilder(
      animation: _breathingAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _breathingAnimation.value,
          child: Center(
            child: Text(
              _moodEmoji,
              style: const TextStyle(fontSize: 28),
            ),
          ),
        );
      },
    );
  }

  // 확장된 상태 (나무 + 등급 + 포인트)
  Widget _buildExpandedContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 나무/분위기 아이콘
          AnimatedBuilder(
            animation: _breathingAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _breathingAnimation.value,
                child: Text(
                  _moodEmoji,
                  style: const TextStyle(fontSize: 24),
                ),
              );
            },
          ),

          // 구분선
          Container(
            width: 1,
            height: 30,
            color: Colors.white.withValues(alpha: 0.3),
          ),

          // 등급
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _gradeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _driverGrade,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),

          // 구분선
          Container(
            width: 1,
            height: 30,
            color: Colors.white.withValues(alpha: 0.3),
          ),

          // 포인트
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '🍃',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 2),
              Text(
                '$_points',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 웹/데스크톱용 플로팅 오버레이 미리보기 위젯
/// 분위기 상태에 따라 색상/효과가 변경됨
class FloatingOverlayPreview extends StatefulWidget {
  /// 버튼의 화면 내 위치 (메뉴 방향 결정에 사용)
  final Offset? position;
  /// 화면 크기 (메뉴 방향 결정에 사용)
  final Size? screenSize;
  /// 현재 주행 분위기 상태
  final DrivingMood? mood;
  /// 주행 중 여부
  final bool isDriving;
  /// 데모 모드 활성화 (탭으로 분위기 상태 순환)
  final bool enableDemoMode;

  const FloatingOverlayPreview({
    super.key,
    this.position,
    this.screenSize,
    this.mood,
    this.isDriving = false,
    this.enableDemoMode = false,
  });

  @override
  State<FloatingOverlayPreview> createState() => _FloatingOverlayPreviewState();
}

class _FloatingOverlayPreviewState extends State<FloatingOverlayPreview>
    with TickerProviderStateMixin {
  // 물결 애니메이션 컨트롤러들
  late AnimationController _ripple1Controller;
  late AnimationController _ripple2Controller;
  late AnimationController _ripple3Controller;
  // 게이지 애니메이션
  late AnimationController _gaugeController;
  // 메뉴 확장 애니메이션
  late AnimationController _menuController;
  late Animation<double> _menuScaleAnimation;
  late Animation<double> _menuOpacityAnimation;
  // 분위기 펄스 애니메이션
  late AnimationController _moodPulseController;
  late Animation<double> _moodPulseAnimation;

  bool _isMenuOpen = false;

  // 말풍선 메시지 (데모 모드용)
  String? _bubbleMessage;
  Timer? _bubbleTimer;
  // 말풍선 애니메이션
  late AnimationController _bubbleController;
  late Animation<double> _bubbleAnimation;

  // 데모 모드용 상태
  int _demoMoodIndex = 0;
  bool _demoIsDriving = false;
  static const _demoMoods = [
    DrivingMood.normal,
    DrivingMood.calm,
    DrivingMood.warning,
    DrivingMood.danger,
  ];

  // 버튼 위치 추적을 위한 GlobalKey
  final GlobalKey _buttonKey = GlobalKey();

  // 미리보기용 데모 데이터
  final int _treeLevel = 3;
  final String _driverGrade = 'A';
  final int _points = 1250;
  final double _gaugeProgress = 0.72; // 72% 진행률

  @override
  void initState() {
    super.initState();

    // 3개의 물결 애니메이션 (시간차로 시작)
    _ripple1Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _ripple2Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _ripple3Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // 시간차로 물결 시작
    Future.delayed(const Duration(milliseconds: 666), () {
      if (mounted) _ripple2Controller.repeat();
    });
    Future.delayed(const Duration(milliseconds: 1333), () {
      if (mounted) _ripple3Controller.repeat();
    });

    // 게이지 펄스 애니메이션
    _gaugeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    // 메뉴 확장/축소 애니메이션
    _menuController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _menuScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _menuController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );

    _menuOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _menuController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
        reverseCurve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );

    // 분위기 펄스 애니메이션
    _moodPulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _moodPulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _moodPulseController, curve: Curves.easeInOut),
    );

    _updateMoodAnimation();

    // 말풍선 애니메이션
    _bubbleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _bubbleAnimation = CurvedAnimation(
      parent: _bubbleController,
      curve: Curves.elasticOut,
    );
  }

  /// 말풍선 메시지 표시
  void _showBubbleMessage(DrivingMood mood, {bool isDriving = true}) {
    String message;
    if (!isDriving) {
      message = '🚗 대기 상태';
    } else {
      switch (mood) {
        case DrivingMood.calm:
          message = '🌿 평온한 주행! 좋아요~';
        case DrivingMood.normal:
          message = '🚙 일반 주행 모드';
        case DrivingMood.warning:
          message = '⚠️ 주의! 속도를 줄여주세요';
        case DrivingMood.danger:
          message = '🚨 위험! 안전 운전하세요';
      }
    }

    setState(() {
      _bubbleMessage = message;
    });
    _bubbleController.forward(from: 0);

    // 3초 후 말풍선 숨기기
    _bubbleTimer?.cancel();
    _bubbleTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        _bubbleController.reverse().then((_) {
          if (mounted) {
            setState(() {
              _bubbleMessage = null;
            });
          }
        });
      }
    });
  }

  @override
  void didUpdateWidget(FloatingOverlayPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood || oldWidget.isDriving != widget.isDriving) {
      _updateMoodAnimation();
    }
  }

  void _updateMoodAnimation() {
    final mood = _activeMood;
    if (!_isActiveDriving) {
      _moodPulseController.stop();
      _moodPulseController.value = 0;
      return;
    }

    if (mood == DrivingMood.danger) {
      _moodPulseController.duration = const Duration(milliseconds: 500);
      _moodPulseController.repeat(reverse: true);
    } else if (mood == DrivingMood.warning) {
      _moodPulseController.duration = const Duration(milliseconds: 800);
      _moodPulseController.repeat(reverse: true);
    } else {
      _moodPulseController.stop();
      _moodPulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _ripple1Controller.dispose();
    _ripple2Controller.dispose();
    _ripple3Controller.dispose();
    _gaugeController.dispose();
    _menuController.dispose();
    _moodPulseController.dispose();
    _bubbleController.dispose();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  // 메뉴가 위로 열려야 하는지 판단
  bool get _shouldOpenUpward {
    // widget에서 전달받은 위치 정보 사용
    if (widget.position != null && widget.screenSize != null) {
      return widget.position!.dy > widget.screenSize!.height / 2;
    }
    // 기본값: 아래로 열기
    return false;
  }

  void _toggleMenu() {
    setState(() {
      _isMenuOpen = !_isMenuOpen;
      if (_isMenuOpen) {
        _menuController.forward();
      } else {
        _menuController.reverse();
      }
    });
  }

  /// 데모 모드: 분위기 상태 순환 (탭 시 호출)
  void _cycleDemoMood() {
    if (!widget.enableDemoMode) return;

    setState(() {
      if (!_demoIsDriving) {
        // 첫 탭: 주행 시작
        _demoIsDriving = true;
        _demoMoodIndex = 0;
      } else {
        // 다음 분위기로 순환
        _demoMoodIndex = (_demoMoodIndex + 1) % _demoMoods.length;
        // 마지막 상태 후 대기 상태로
        if (_demoMoodIndex == 0) {
          _demoIsDriving = false;
        }
      }
    });
    _updateMoodAnimation();

    // 말풍선 메시지 표시
    _showBubbleMessage(_activeMood, isDriving: _demoIsDriving);
  }

  // 현재 활성 분위기 (데모 모드 또는 외부 전달)
  DrivingMood get _activeMood {
    if (widget.enableDemoMode) {
      return _demoMoods[_demoMoodIndex];
    }
    return widget.mood ?? DrivingMood.normal;
  }

  // 현재 주행 상태 (데모 모드 또는 외부 전달)
  bool get _isActiveDriving {
    if (widget.enableDemoMode) {
      return _demoIsDriving;
    }
    return widget.isDriving;
  }

  String get _treeEmoji {
    if (_treeLevel <= 1) return '🌱';
    if (_treeLevel <= 3) return '🌿';
    if (_treeLevel <= 5) return '🌳';
    return '🌲';
  }

  // 분위기에 따른 아이콘
  String get _moodEmoji {
    if (!_isActiveDriving) return _treeEmoji;
    switch (_activeMood) {
      case DrivingMood.calm:
        return '🌿';
      case DrivingMood.normal:
        return _treeEmoji;
      case DrivingMood.warning:
        return '⚠️';
      case DrivingMood.danger:
        return '🚨';
    }
  }

  // 분위기에 따른 메인 색상
  Color get _moodColor {
    if (!_isActiveDriving) return const Color(0xFF10B981);
    switch (_activeMood) {
      case DrivingMood.calm:
        return const Color(0xFF10B981);
      case DrivingMood.normal:
        return const Color(0xFF3B82F6);
      case DrivingMood.warning:
        return const Color(0xFFF59E0B);
      case DrivingMood.danger:
        return const Color(0xFFEF4444);
    }
  }

  // 분위기 상태 텍스트
  String get _moodText {
    if (!_isActiveDriving) return '대기 중';
    switch (_activeMood) {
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

  Color get _gradeColor {
    switch (_driverGrade) {
      case 'S':
        return const Color(0xFFFFD700);
      case 'A':
        return const Color(0xFF10B981);
      case 'B':
        return const Color(0xFF3B82F6);
      case 'C':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF6B7280);
    }
  }

  @override
  Widget build(BuildContext context) {
    final openUpward = _shouldOpenUpward;

    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 220,
        height: 350,
        child: Stack(
          alignment: openUpward ? Alignment.bottomRight : Alignment.topRight,
          children: [
            // 메뉴 카드 (버튼 중심에서 확장)
            Positioned(
              right: 0,
              top: openUpward ? null : 100,
              bottom: openUpward ? 100 : null,
              child: AnimatedBuilder(
                animation: _menuController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _menuScaleAnimation.value,
                    alignment: openUpward ? Alignment.bottomCenter : Alignment.topCenter,
                    child: Opacity(
                      opacity: _menuOpacityAnimation.value,
                      child: _buildMenuCard(),
                    ),
                  );
                },
              ),
            ),

            // 메인 플로팅 버튼 (물결 + 흰색 배경 + 게이지)
            Positioned(
              right: 0,
              top: openUpward ? null : 0,
              bottom: openUpward ? 0 : null,
              child: GestureDetector(
                key: _buttonKey,
                onTap: _toggleMenu,
                onDoubleTap: widget.enableDemoMode ? _cycleDemoMood : null,
                onLongPress: widget.enableDemoMode ? _cycleDemoMood : null,
                child: AnimatedBuilder(
                  animation: _moodPulseAnimation,
                  builder: (context, child) {
                    final pulseValue = _moodPulseAnimation.value;

                    return SizedBox(
                      width: 90,
                      height: 90,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // 물결 1 (분위기 색상)
                          _buildRipple(_ripple1Controller),
                          // 물결 2
                          _buildRipple(_ripple2Controller),
                          // 물결 3
                          _buildRipple(_ripple3Controller),
                          // 메인 버튼 (흰색 배경 + 분위기 색상 게이지)
                          AnimatedBuilder(
                            animation: _gaugeController,
                            builder: (context, child) {
                              final gaugePulse = 0.02 * _gaugeController.value;
                              return Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: _moodColor.withValues(alpha: 0.25 + (pulseValue * 0.25)),
                                      blurRadius: 12 + (pulseValue * 8),
                                      spreadRadius: pulseValue * 4,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // 게이지 링 (분위기 색상)
                                    SizedBox(
                                      width: 58,
                                      height: 58,
                                      child: CircularProgressIndicator(
                                        value: _gaugeProgress + gaugePulse,
                                        strokeWidth: 4,
                                        backgroundColor: const Color(0xFFE5E7EB),
                                        valueColor: AlwaysStoppedAnimation<Color>(_moodColor),
                                      ),
                                    ),
                                    // 분위기 아이콘
                                    Text(
                                      _moodEmoji,
                                      style: const TextStyle(fontSize: 26),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // 안내 텍스트 (버튼 위나 아래에 표시)
            Positioned(
              right: 0,
              top: openUpward ? null : 95,
              bottom: openUpward ? 95 : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.enableDemoMode
                      ? (_isMenuOpen
                          ? '👆 탭: 닫기 | 🔄 더블탭: 상태 변경'
                          : '👆 탭: 열기 | 🔄 더블탭: 상태 변경')
                      : (_isMenuOpen ? '👆 탭해서 메뉴 닫기' : '👆 탭해서 메뉴 열기'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),

            // 말풍선 메시지 (데모 모드에서 상태 변경 시 표시)
            if (_bubbleMessage != null)
              Positioned(
                left: 0,
                right: 100,
                top: openUpward ? null : 20,
                bottom: openUpward ? 20 : null,
                child: AnimatedBuilder(
                  animation: _bubbleAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _bubbleAnimation.value,
                      alignment: Alignment.centerRight,
                      child: Opacity(
                        opacity: _bubbleAnimation.value.clamp(0.0, 1.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: _moodColor,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: _moodColor.withValues(alpha: 0.4),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  _bubbleMessage!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // 말풍선 꼬리 (삼각형)
                              CustomPaint(
                                size: const Size(8, 12),
                                painter: _BubbleTailPainter(color: _moodColor),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // 물결 효과 위젯 (분위기 색상 적용)
  Widget _buildRipple(AnimationController controller) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1.0 + controller.value * 0.5; // 1.0 -> 1.5
        final opacity = (1.0 - controller.value) * 0.6; // 0.6 -> 0

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _moodColor.withValues(alpha: opacity),
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 주행 분위기 상태 배지 (주행 중일 때만)
          if (_isActiveDriving) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _moodColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _moodColor, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_moodEmoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Text(
                    _moodText,
                    style: TextStyle(
                      color: _moodColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 나무 상태
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _treeEmoji,
                style: const TextStyle(fontSize: 32),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '나의 나무',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  Text(
                    'Lv.$_treeLevel',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 등급과 포인트
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 등급
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _gradeColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '등급 ',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      _driverGrade,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // 포인트
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '🍃 ',
                      style: TextStyle(fontSize: 14),
                    ),
                    Text(
                      '$_points P',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 앱 열기 버튼 (분위기 색상 적용)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isActiveDriving
                    ? [_moodColor, _moodColor.withValues(alpha: 0.8)]
                    : [const Color(0xFF10B981), const Color(0xFF059669)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'CarbonNavi 열기',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 말풍선 꼬리(삼각형) 그리는 CustomPainter
class _BubbleTailPainter extends CustomPainter {
  final Color color;

  _BubbleTailPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BubbleTailPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
