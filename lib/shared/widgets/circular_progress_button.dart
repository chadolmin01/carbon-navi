import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 원형 프로그레스 버튼 - 티맵 스타일
class CircularProgressButton extends StatelessWidget {
  final double progress; // 0.0 ~ 1.0
  final String centerText;
  final String? subText;
  final double size;
  final VoidCallback? onTap;
  final Color? progressColor;
  final Color? backgroundColor;
  final bool showGlow;

  const CircularProgressButton({
    super.key,
    required this.progress,
    required this.centerText,
    this.subText,
    this.size = 140,
    this.onTap,
    this.progressColor,
    this.backgroundColor,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = progressColor ?? AppColors.accent;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 배경 원
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: backgroundColor ?? AppColors.surfaceVariant,
              ),
            ),
            // 프로그레스 링
            SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _CircularProgressPainter(
                  progress: progress,
                  color: color,
                  strokeWidth: 8,
                ),
              ),
            ),
            // 내부 원 (글래스모피즘)
            Container(
              width: size - 24,
              height: size - 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Colors.white,
                    Colors.white.withValues(alpha: 0.9),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    centerText,
                    style: TextStyle(
                      fontSize: size * 0.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subText!,
                      style: TextStyle(
                        fontSize: size * 0.09,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // 배경 원
    final backgroundPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, backgroundPaint);

    // 프로그레스 아크
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [
          color.withValues(alpha: 0.5),
          color,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

/// 에코 스코어 원형 위젯
class EcoScoreCircle extends StatelessWidget {
  final double score; // 0 ~ 100
  final double size;
  final VoidCallback? onTap;

  const EcoScoreCircle({
    super.key,
    required this.score,
    this.size = 120,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getEcoScoreColor(score);

    return CircularProgressButton(
      progress: score / 100,
      centerText: '${score.toInt()}',
      subText: '에코점수',
      size: size,
      progressColor: color,
      onTap: onTap,
    );
  }
}

/// CO₂ 절감 원형 위젯
class CO2SavingCircle extends StatelessWidget {
  final double savedKg;
  final double targetKg;
  final double size;

  const CO2SavingCircle({
    super.key,
    required this.savedKg,
    this.targetKg = 20.0,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (savedKg / targetKg).clamp(0.0, 1.0);

    return CircularProgressButton(
      progress: progress,
      centerText: '${savedKg.toStringAsFixed(1)}',
      subText: 'kg CO₂ 절감',
      size: size,
      progressColor: AppColors.success,
    );
  }
}

/// 포인트 원형 위젯
class PointsCircle extends StatelessWidget {
  final int points;
  final int monthlyTarget;
  final double size;
  final VoidCallback? onTap;

  const PointsCircle({
    super.key,
    required this.points,
    this.monthlyTarget = 1000,
    this.size = 120,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (points / monthlyTarget).clamp(0.0, 1.0);

    return CircularProgressButton(
      progress: progress,
      centerText: _formatPoints(points),
      subText: '포인트',
      size: size,
      progressColor: AppColors.secondary,
      onTap: onTap,
    );
  }

  String _formatPoints(int points) {
    if (points >= 10000) {
      return '${(points / 1000).toStringAsFixed(1)}K';
    } else if (points >= 1000) {
      return '${(points / 1000).toStringAsFixed(1)}K';
    }
    return '$points';
  }
}
