import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/driving_feedback.dart';
import '../../../../shared/models/route_segment.dart';
import '../../../reward/presentation/providers/reward_provider.dart';
import '../../../../shared/widgets/confetti_widget.dart';

/// 주행 완료 페이지 - 깔끔한 흰색 디자인 + 순차 애니메이션
class TripCompletePage extends ConsumerStatefulWidget {
  final TripAnalysis tripAnalysis;
  final List<RouteSegment>? segments;
  final String origin;
  final String destination;

  const TripCompletePage({
    super.key,
    required this.tripAnalysis,
    this.segments,
    required this.origin,
    required this.destination,
  });

  @override
  ConsumerState<TripCompletePage> createState() => _TripCompletePageState();
}

class _TripCompletePageState extends ConsumerState<TripCompletePage>
    with TickerProviderStateMixin {
  late AnimationController _staggerController;
  late AnimationController _scoreController;
  late AnimationController _pulseController;

  // 각 카드별 애니메이션
  late List<Animation<double>> _cardAnimations;
  late Animation<double> _scoreAnimation;

  // Confetti
  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();

    // 순차 애니메이션 컨트롤러 (전체 3초)
    _staggerController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    // 점수 애니메이션
    _scoreController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // 펄스 애니메이션
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    // 6개 카드 순차 애니메이션
    _cardAnimations = List.generate(6, (index) {
      final start = index * 0.12;
      final end = start + 0.4;
      return CurvedAnimation(
        parent: _staggerController,
        curve: Interval(start.clamp(0.0, 1.0), end.clamp(0.0, 1.0), curve: Curves.easeOutCubic),
      );
    });

    _scoreAnimation = CurvedAnimation(
      parent: _scoreController,
      curve: Curves.easeOutCubic,
    );

    // 애니메이션 시작
    _staggerController.forward();
    Future.delayed(const Duration(milliseconds: 600), () {
      _scoreController.forward();
    });

    // 포인트 추가 + Confetti 시작
    Future.delayed(const Duration(milliseconds: 1200), () {
      ref.read(rewardProvider.notifier).addPoints(widget.tripAnalysis.totalPoints);
      HapticService.success();

      // Confetti 시작
      setState(() {
        _showConfetti = true;
      });
    });
  }

  @override
  void dispose() {
    _staggerController.dispose();
    _scoreController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final analysis = widget.tripAnalysis;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 헤더
          SliverToBoxAdapter(
            child: _buildHeader(analysis),
          ),

          // 메인 콘텐츠
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // 1. 에코 점수 카드
                _buildAnimatedCard(0, _buildScoreCard(analysis)),
                const SizedBox(height: 16),

                // 2. CO2 비교 카드
                _buildAnimatedCard(1, _buildCO2Card(analysis)),
                const SizedBox(height: 16),

                // 3. 운행 데이터 카드
                _buildAnimatedCard(2, _buildMetricsCard(analysis)),
                const SizedBox(height: 16),

                // 4. 환경 기여 카드
                _buildAnimatedCard(3, _buildEcoImpactCard(analysis)),
                const SizedBox(height: 16),

                // 5. 구간 분석 (있는 경우만)
                if (widget.segments != null && widget.segments!.isNotEmpty) ...[
                  _buildAnimatedCard(4, _buildSegmentCard()),
                  const SizedBox(height: 16),
                ],

                // 6. 포인트 카드
                _buildAnimatedCard(5, _buildPointsCard(analysis)),
              ]),
            ),
          ),
        ],
      ),

          // Confetti 오버레이
          if (_showConfetti)
            Positioned.fill(
              child: ConfettiOverlay(
                isPlaying: _showConfetti,
                particleCount: 80,
                duration: const Duration(seconds: 4),
                onComplete: () {
                  if (mounted) {
                    setState(() {
                      _showConfetti = false;
                    });
                  }
                },
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildAnimatedCard(int index, Widget child) {
    return AnimatedBuilder(
      animation: _cardAnimations[index.clamp(0, 5)],
      builder: (context, _) {
        final value = _cardAnimations[index.clamp(0, 5)].value;
        return Transform.translate(
          offset: Offset(0, 40 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildHeader(TripAnalysis analysis) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Column(
        children: [
          // 상단 바
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => context.go(AppRoutes.home),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.close, size: 20, color: AppColors.textSecondary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      _formatDateTime(DateTime.now()),
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // 완료 아이콘 (애니메이션)
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + _pulseController.value * 0.08,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.accent, AppColors.accent.withValues(alpha: 0.8)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.check_rounded, size: 44, color: Colors.white),
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          const Text(
            '운행 완료!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 8),

          // 경로 정보
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${widget.origin} → ${widget.destination}',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreCard(TripAnalysis analysis) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // 점수 게이지
              Expanded(
                child: AnimatedBuilder(
                  animation: _scoreAnimation,
                  builder: (context, child) {
                    final animatedScore = analysis.ecoScore * _scoreAnimation.value;
                    return SizedBox(
                      height: 130,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(130, 130),
                            painter: _GaugePainter(
                              progress: animatedScore / 100,
                              color: _getScoreColor(analysis.ecoScore),
                              backgroundColor: AppColors.divider,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                animatedScore.toStringAsFixed(0),
                                style: TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  color: _getScoreColor(analysis.ecoScore),
                                  letterSpacing: -1,
                                ),
                              ),
                              Text(
                                '/ 100',
                                style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 20),
              // 등급
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '에코 등급',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _getScoreColor(analysis.ecoScore).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _getScoreColor(analysis.ecoScore).withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          analysis.ecoGrade,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: _getScoreColor(analysis.ecoScore),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _getGradeMessage(analysis.ecoScore),
                      style: TextStyle(
                        fontSize: 12,
                        color: _getScoreColor(analysis.ecoScore),
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCO2Card(TripAnalysis analysis) {
    final saved = analysis.isSaved;
    final diff = analysis.co2SavedKg.abs();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_outlined, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                'CO₂ 배출량',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 비교 바
          _buildCO2Bar('예상', analysis.expectedCo2Kg, AppColors.divider, false, analysis),
          const SizedBox(height: 10),
          _buildCO2Bar('실제', analysis.actualCo2Kg, saved ? AppColors.success : AppColors.error, true, analysis),

          const SizedBox(height: 16),

          // 결과
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: (saved ? AppColors.success : AppColors.error).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  saved ? Icons.trending_down_rounded : Icons.trending_up_rounded,
                  color: saved ? AppColors.success : AppColors.error,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    saved
                        ? '예상보다 ${diff.toStringAsFixed(2)}kg 절감!'
                        : '예상보다 ${diff.toStringAsFixed(2)}kg 초과',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: saved ? AppColors.success : AppColors.error,
                    ),
                  ),
                ),
                Text(
                  '${analysis.co2SavedPercent.abs().toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: saved ? AppColors.success : AppColors.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCO2Bar(String label, double value, Color color, bool highlight, TripAnalysis analysis) {
    final maxVal = math.max(analysis.expectedCo2Kg, analysis.actualCo2Kg) * 1.2;
    final percent = (value / maxVal).clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: _scoreAnimation,
      builder: (context, child) {
        return Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
                  color: highlight ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Container(
                height: highlight ? 28 : 20,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    FractionallySizedBox(
                      widthFactor: percent * _scoreAnimation.value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    if (highlight)
                      Positioned(
                        right: 10,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: Text(
                            '${value.toStringAsFixed(2)}kg',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: percent > 0.6 ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricsCard(TripAnalysis analysis) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                '운행 데이터',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildMetricItem(Icons.straighten, '거리', '${analysis.distanceKm.toStringAsFixed(1)}km', AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricItem(Icons.schedule, '시간', '${analysis.durationMinutes}분', AppColors.secondary)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMetricItem(Icons.speed, '평균속도', '${(analysis.distanceKm / analysis.durationMinutes * 60).toStringAsFixed(0)}km/h', AppColors.warning)),
              const SizedBox(width: 12),
              Expanded(child: _buildMetricItem(Icons.eco, 'g/km', '${(analysis.actualCo2Kg * 1000 / analysis.distanceKm).toStringAsFixed(0)}g', AppColors.success)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildEcoImpactCard(TripAnalysis analysis) {
    final co2Saved = analysis.isSaved ? analysis.co2SavedKg.abs() : 0.0;
    final trees = co2Saved / 22 * 12;
    final fuel = co2Saved / 2.31;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.public, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                '환경 기여 효과',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildImpactItem('🌳', trees.toStringAsFixed(1), '그루', '나무 심기'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildImpactItem('⛽', fuel.toStringAsFixed(2), 'L', '연료 절약'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildImpactItem('💨', co2Saved.toStringAsFixed(2), 'kg', 'CO₂ 절감'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImpactItem(String emoji, String value, String unit, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(unit, style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _buildSegmentCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.route, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                '구간별 배출량',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: _buildSegmentChart(),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegend(AppColors.success, '양호'),
              const SizedBox(width: 16),
              _buildLegend(AppColors.warning, '보통'),
              const SizedBox(width: 16),
              _buildLegend(AppColors.error, '초과'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentChart() {
    if (widget.segments == null || widget.segments!.isEmpty) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _scoreAnimation,
      builder: (context, child) {
        return BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: widget.segments!.map((s) => s.co2Grams).reduce(math.max) * 1.3,
            barTouchData: BarTouchData(enabled: false),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${(value + 1).toInt()}',
                        style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            gridData: const FlGridData(show: false),
            barGroups: widget.segments!.asMap().entries.map((entry) {
              final segment = entry.value;
              Color barColor;
              if (segment.co2Grams < 50) {
                barColor = AppColors.success;
              } else if (segment.co2Grams < 100) {
                barColor = AppColors.warning;
              } else {
                barColor = AppColors.error;
              }

              return BarChartGroupData(
                x: entry.key,
                barRods: [
                  BarChartRodData(
                    toY: segment.co2Grams * _scoreAnimation.value,
                    color: barColor,
                    width: 14,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                  ),
                ],
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildPointsCard(TripAnalysis analysis) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.stars_rounded, color: Colors.white, size: 32),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '획득 포인트',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _scoreAnimation,
                  builder: (context, child) {
                    return Text(
                      '+${(analysis.totalPoints * _scoreAnimation.value).toInt()} P',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          if (analysis.bonusPoints > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text('보너스', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10)),
                  Text('+${analysis.bonusPoints}P', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () {
          HapticService.light();
          context.go(AppRoutes.home);
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.home_rounded, color: Colors.white, size: 22),
              SizedBox(width: 10),
              Text(
                '홈으로',
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 90) return AppColors.success;
    if (score >= 70) return AppColors.accent;
    if (score >= 50) return AppColors.warning;
    return AppColors.error;
  }

  String _getGradeMessage(int score) {
    if (score >= 90) return '최고의 에코 드라이버!';
    if (score >= 80) return '훌륭한 친환경 운전';
    if (score >= 70) return '좋은 운전 습관';
    if (score >= 60) return '조금 더 노력해요';
    return '개선이 필요해요';
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

/// 원형 게이지 페인터
class _GaugePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;

  _GaugePainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const strokeWidth = 10.0;
    const startAngle = -math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
