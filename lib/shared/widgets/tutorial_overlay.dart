import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 튜토리얼 스텝 정보
class TutorialStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData? icon;
  final Alignment tooltipAlignment;
  final Offset tooltipOffset;

  const TutorialStep({
    required this.targetKey,
    required this.title,
    required this.description,
    this.icon,
    this.tooltipAlignment = Alignment.bottomCenter,
    this.tooltipOffset = Offset.zero,
  });
}

/// 튜토리얼 컨트롤러
class TutorialController extends ChangeNotifier {
  static const String _tutorialShownKey = 'tutorial_shown_v1';

  List<TutorialStep> _steps = [];
  int _currentStep = 0;
  bool _isActive = false;

  List<TutorialStep> get steps => _steps;
  int get currentStep => _currentStep;
  bool get isActive => _isActive;
  bool get isLastStep => _currentStep >= _steps.length - 1;
  TutorialStep? get currentStepData =>
      _steps.isNotEmpty && _currentStep < _steps.length ? _steps[_currentStep] : null;

  /// 튜토리얼이 이미 완료되었는지 확인
  Future<bool> shouldShowTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_tutorialShownKey) ?? false);
  }

  /// 튜토리얼 완료 표시
  Future<void> markTutorialComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialShownKey, true);
  }

  /// 튜토리얼 리셋 (다시 보기용)
  Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tutorialShownKey);
  }

  /// 튜토리얼 시작
  void start(List<TutorialStep> steps) {
    if (steps.isEmpty) return;
    _steps = steps;
    _currentStep = 0;
    _isActive = true;
    notifyListeners();
  }

  /// 다음 스텝으로
  void next() {
    if (_currentStep < _steps.length - 1) {
      _currentStep++;
      notifyListeners();
    } else {
      complete();
    }
  }

  /// 이전 스텝으로
  void previous() {
    if (_currentStep > 0) {
      _currentStep--;
      notifyListeners();
    }
  }

  /// 특정 스텝으로 이동
  void goToStep(int index) {
    if (index >= 0 && index < _steps.length) {
      _currentStep = index;
      notifyListeners();
    }
  }

  /// 튜토리얼 완료
  void complete() {
    _isActive = false;
    markTutorialComplete();
    notifyListeners();
  }

  /// 튜토리얼 스킵
  void skip() {
    _isActive = false;
    markTutorialComplete();
    notifyListeners();
  }
}

/// 튜토리얼 오버레이 위젯
class TutorialOverlay extends StatefulWidget {
  final Widget child;
  final TutorialController controller;

  const TutorialOverlay({
    super.key,
    required this.child,
    required this.controller,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );

    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (widget.controller.isActive) {
      _animController.forward(from: 0);
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.controller.isActive) _buildOverlay(context),
      ],
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final step = widget.controller.currentStepData;
    if (step == null) return const SizedBox.shrink();

    // 타겟 위젯의 위치와 크기 가져오기
    final targetContext = step.targetKey.currentContext;
    Rect? targetRect;

    if (targetContext != null) {
      final renderBox = targetContext.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.hasSize) {
        final position = renderBox.localToGlobal(Offset.zero);
        targetRect = Rect.fromLTWH(
          position.dx,
          position.dy,
          renderBox.size.width,
          renderBox.size.height,
        );
      }
    }

    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Stack(
            children: [
              // 어두운 배경 (타겟 영역 구멍)
              _buildDimmedBackground(targetRect),

              // 툴팁 카드
              _buildTooltip(context, step, targetRect),

              // 스텝 인디케이터
              _buildStepIndicator(context),

              // 스킵 버튼
              _buildSkipButton(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDimmedBackground(Rect? targetRect) {
    return GestureDetector(
      onTap: widget.controller.next,
      child: CustomPaint(
        size: Size.infinite,
        painter: _SpotlightPainter(
          targetRect: targetRect,
          padding: 8,
        ),
      ),
    );
  }

  Widget _buildTooltip(BuildContext context, TutorialStep step, Rect? targetRect) {
    final screenSize = MediaQuery.of(context).size;

    // 툴팁 위치 계산
    double left = 20;
    double top = screenSize.height / 2;

    if (targetRect != null) {
      // 타겟 아래에 툴팁 배치 (기본)
      left = (targetRect.left + targetRect.right) / 2 - 140;
      top = targetRect.bottom + 20;

      // 화면 밖으로 나가면 조정
      if (left < 20) left = 20;
      if (left + 280 > screenSize.width - 20) left = screenSize.width - 300;

      // 아래 공간이 부족하면 위로
      if (top + 180 > screenSize.height - 100) {
        top = targetRect.top - 180;
      }
    }

    return Positioned(
      left: left + step.tooltipOffset.dx,
      top: top + step.tooltipOffset.dy,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: 280,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 아이콘 + 제목
                  Row(
                    children: [
                      if (step.icon != null) ...[
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            step.icon,
                            color: const Color(0xFF10B981),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Text(
                          step.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 설명
                  Text(
                    step.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 네비게이션 버튼
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 이전 버튼
                      if (widget.controller.currentStep > 0)
                        TextButton.icon(
                          onPressed: widget.controller.previous,
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('이전'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey[600],
                          ),
                        )
                      else
                        const SizedBox(width: 80),

                      // 다음/완료 버튼
                      ElevatedButton(
                        onPressed: widget.controller.next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(widget.controller.isLastStep ? '시작하기' : '다음'),
                            if (!widget.controller.isLastStep) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.arrow_forward, size: 16),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepIndicator(BuildContext context) {
    return Positioned(
      bottom: 40,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          widget.controller.steps.length,
          (index) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: index == widget.controller.currentStep ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: index == widget.controller.currentStep
                  ? const Color(0xFF10B981)
                  : Colors.white.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkipButton(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      right: 16,
      child: TextButton(
        onPressed: widget.controller.skip,
        child: const Text(
          '건너뛰기',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

/// 스포트라이트 효과를 그리는 CustomPainter
class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;
  final double padding;

  _SpotlightPainter({
    this.targetRect,
    this.padding = 8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // saveLayer를 사용해야 BlendMode.clear가 제대로 작동함
    canvas.saveLayer(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint(),
    );

    // 어두운 배경
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.75);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      paint,
    );

    // 타겟 영역을 투명하게 (스포트라이트 구멍)
    if (targetRect != null) {
      final spotlightPaint = Paint()..blendMode = BlendMode.clear;

      final spotlightRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          targetRect!.left - padding,
          targetRect!.top - padding,
          targetRect!.width + padding * 2,
          targetRect!.height + padding * 2,
        ),
        const Radius.circular(16),
      );

      canvas.drawRRect(spotlightRect, spotlightPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect;
  }
}

/// 화살표 페인터 (필요 시 사용)
class ArrowPainter extends CustomPainter {
  final Color color;
  final ArrowDirection direction;

  ArrowPainter({
    this.color = const Color(0xFF10B981),
    this.direction = ArrowDirection.down,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    switch (direction) {
      case ArrowDirection.down:
        path.moveTo(size.width / 2, size.height);
        path.lineTo(0, 0);
        path.lineTo(size.width, 0);
        break;
      case ArrowDirection.up:
        path.moveTo(size.width / 2, 0);
        path.lineTo(0, size.height);
        path.lineTo(size.width, size.height);
        break;
      case ArrowDirection.left:
        path.moveTo(0, size.height / 2);
        path.lineTo(size.width, 0);
        path.lineTo(size.width, size.height);
        break;
      case ArrowDirection.right:
        path.moveTo(size.width, size.height / 2);
        path.lineTo(0, 0);
        path.lineTo(0, size.height);
        break;
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum ArrowDirection { up, down, left, right }
