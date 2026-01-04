import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Confetti 파티클 데이터
class _ConfettiParticle {
  double x;
  double y;
  double vx;
  double vy;
  double rotation;
  double rotationSpeed;
  Color color;
  double size;
  double opacity;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.size,
    this.opacity = 1.0,
  });
}

/// Confetti 애니메이션 위젯
class ConfettiOverlay extends StatefulWidget {
  final bool isPlaying;
  final int particleCount;
  final Duration duration;
  final VoidCallback? onComplete;

  const ConfettiOverlay({
    super.key,
    this.isPlaying = true,
    this.particleCount = 50,
    this.duration = const Duration(seconds: 3),
    this.onComplete,
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<_ConfettiParticle> _particles = [];
  final math.Random _random = math.Random();

  final List<Color> _colors = [
    const Color(0xFF10B981), // Green
    const Color(0xFF3B82F6), // Blue
    const Color(0xFFF59E0B), // Yellow
    const Color(0xFFEC4899), // Pink
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFFEF4444), // Red
    const Color(0xFF14B8A6), // Teal
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    _controller.addListener(() {
      _updateParticles();
      setState(() {});
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    if (widget.isPlaying) {
      _initParticles();
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !oldWidget.isPlaying) {
      _initParticles();
      _controller.forward(from: 0);
    }
  }

  void _initParticles() {
    _particles.clear();
    for (int i = 0; i < widget.particleCount; i++) {
      _particles.add(_createParticle());
    }
  }

  _ConfettiParticle _createParticle() {
    return _ConfettiParticle(
      x: _random.nextDouble(),
      y: -0.1 - _random.nextDouble() * 0.3,
      vx: (_random.nextDouble() - 0.5) * 0.02,
      vy: 0.005 + _random.nextDouble() * 0.01,
      rotation: _random.nextDouble() * math.pi * 2,
      rotationSpeed: (_random.nextDouble() - 0.5) * 0.2,
      color: _colors[_random.nextInt(_colors.length)],
      size: 8 + _random.nextDouble() * 8,
    );
  }

  void _updateParticles() {
    for (final particle in _particles) {
      particle.x += particle.vx;
      particle.y += particle.vy;
      particle.vy += 0.0003; // gravity
      particle.vx *= 0.99; // air resistance
      particle.rotation += particle.rotationSpeed;

      // Fade out near the end
      if (_controller.value > 0.7) {
        particle.opacity = 1.0 - ((_controller.value - 0.7) / 0.3);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPlaying || _particles.isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(particles: _particles),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;

  _ConfettiPainter({required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final paint = Paint()
        ..color = particle.color.withOpacity(particle.opacity)
        ..style = PaintingStyle.fill;

      final x = particle.x * size.width;
      final y = particle.y * size.height;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation);

      // Draw rectangle confetti
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: particle.size,
        height: particle.size * 0.6,
      );
      canvas.drawRect(rect, paint);

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => true;
}

/// Confetti 컨트롤러
class ConfettiController {
  bool _isPlaying = false;
  VoidCallback? _onPlay;

  bool get isPlaying => _isPlaying;

  void play() {
    _isPlaying = true;
    _onPlay?.call();
  }

  void stop() {
    _isPlaying = false;
  }

  void _setCallback(VoidCallback callback) {
    _onPlay = callback;
  }
}
