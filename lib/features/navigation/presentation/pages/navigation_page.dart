import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/point_rules.dart';
import '../../../../core/router/app_router.dart';
import '../../../../shared/models/driving_feedback.dart';
import '../../../../shared/models/route_segment.dart';
import '../../../../shared/services/mock_route_service.dart';
import '../../../../shared/widgets/route_map_widget.dart';

/// 네비게이션 시뮬레이션 페이지
class NavigationPage extends ConsumerStatefulWidget {
  final String routeType;
  final String origin;
  final String destination;
  final double distanceKm;
  final int durationMinutes;
  final double co2Kg;
  final int points;
  final List<Map<String, dynamic>>? segments;

  const NavigationPage({
    super.key,
    required this.routeType,
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.durationMinutes,
    required this.co2Kg,
    required this.points,
    this.segments,
  });

  @override
  ConsumerState<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends ConsumerState<NavigationPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _isNavigating = false;
  double _progress = 0.0;
  int _earnedPoints = 0;
  double _co2Emitted = 0.0;
  double _distanceTraveled = 0.0;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // 바로 결과 화면으로 이동
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _goToResultDirectly();
    });
  }

  void _goToResultDirectly() {
    final isTransit = widget.routeType == 'transit';

    // 모든 교통수단에 대해 TripCompletePage로 이동
    final segmentAnalysis = MockRouteService.generateSegmentAnalysis(
      totalDistanceKm: widget.distanceKm,
      segmentSizeKm: widget.distanceKm > 15 ? 2.0 : 1.0,
      isTransit: isTransit,
    );

    final tripAnalysis = MockTripAnalysisGenerator.generate(
      distanceKm: widget.distanceKm,
      durationMinutes: widget.durationMinutes,
      expectedCo2Kg: widget.co2Kg,
      isTransit: isTransit,
    );

    context.go(
      AppRoutes.tripComplete,
      extra: {
        'tripAnalysis': tripAnalysis,
        'segments': segmentAnalysis.segments,
        'origin': widget.origin,
        'destination': widget.destination,
        'routeType': widget.routeType,
        'points': widget.points,
      },
    );
  }

  void _showTransitCompletionDialog() {
    final co2SavedKg = (widget.distanceKm * 0.18) - widget.co2Kg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Text('이동 완료!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildResultRow('이동 경로', '대중교통'),
            _buildResultRow('이동 거리', '${widget.distanceKm.toStringAsFixed(1)} km'),
            _buildResultRow('소요 시간', '${widget.durationMinutes}분'),
            _buildResultRow('CO₂ 배출', '${widget.co2Kg.toStringAsFixed(2)} kg'),
            if (co2SavedKg > 0)
              _buildResultRow(
                'CO₂ 절감',
                '-${co2SavedKg.toStringAsFixed(2)} kg',
                valueColor: AppColors.success,
              ),
            const Divider(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.stars, color: AppColors.accent, size: 32),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '획득 포인트',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '+${widget.points} P',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go(AppRoutes.home);
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _startNavigation() {
    setState(() {
      _isNavigating = true;
    });
    _animationController.forward();
  }

  void _stopNavigation() {
    _animationController.stop();
    _showStopConfirmDialog();
  }

  void _showStopConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('안내 종료'),
        content: const Text('경로 안내를 종료하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _animationController.forward();
            },
            child: const Text('계속하기'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('종료'),
          ),
        ],
      ),
    );
  }

  void _showCompletionDialog() {
    final isTransit = widget.routeType == 'transit';

    // 자동차 주행인 경우에만 TripCompletePage로 이동 (예상 vs 실제 비교)
    if (!isTransit) {
      // 구간별 분석 데이터 생성
      final segmentAnalysis = MockRouteService.generateSegmentAnalysis(
        totalDistanceKm: widget.distanceKm,
        segmentSizeKm: widget.distanceKm > 15 ? 2.0 : 1.0,
      );

      // TripAnalysis 생성
      final tripAnalysis = MockTripAnalysisGenerator.generate(
        distanceKm: widget.distanceKm,
        durationMinutes: widget.durationMinutes,
        expectedCo2Kg: widget.co2Kg,
      );

      // TripCompletePage로 이동
      context.go(
        AppRoutes.tripComplete,
        extra: {
          'tripAnalysis': tripAnalysis,
          'segments': segmentAnalysis.segments,
          'origin': widget.origin,
          'destination': widget.destination,
        },
      );
      return;
    }

    // 대중교통인 경우 기존 다이얼로그 표시
    final co2SavedKg = (widget.distanceKm * 0.18) - widget.co2Kg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Text('도착 완료!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildResultRow('이동 경로', '대중교통'),
            _buildResultRow('이동 거리', '${widget.distanceKm.toStringAsFixed(1)} km'),
            _buildResultRow('소요 시간', '${widget.durationMinutes}분'),
            _buildResultRow('CO₂ 배출', '${widget.co2Kg.toStringAsFixed(2)} kg'),
            if (co2SavedKg > 0)
              _buildResultRow(
                'CO₂ 절감',
                '-${co2SavedKg.toStringAsFixed(2)} kg',
                valueColor: AppColors.success,
              ),
            const Divider(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.stars, color: AppColors.accent, size: 32),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '획득 포인트',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '+${widget.points} P',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.eco, color: AppColors.success, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '대중교통 선택으로 ${PointRules.transitBonusMultiplier.toInt()}배 보너스 적용!',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go(AppRoutes.home);
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTransit = widget.routeType == 'transit';

    return Scaffold(
      appBar: AppBar(
        title: Text(isTransit ? '대중교통 안내' : '자동차 안내'),
        backgroundColor: isTransit ? AppColors.busColor : AppColors.carColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (_isNavigating) {
              _stopNavigation();
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: Column(
        children: [
          // 지도 영역 (실제 지도)
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                // 실제 지도 표시
                NavigationMapWidget(
                  origin: widget.origin,
                  destination: widget.destination,
                  routeType: widget.routeType,
                  progress: _progress,
                  height: double.infinity,
                ),

                // 상단 경로 정보 오버레이
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              isTransit ? Icons.directions_transit : Icons.directions_car,
                              color: isTransit ? AppColors.busColor : AppColors.carColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${widget.origin} → ${widget.destination}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${(_progress * 100).toInt()}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isTransit ? AppColors.busColor : AppColors.carColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: _progress,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isTransit ? AppColors.busColor : AppColors.carColor,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        if (isTransit && widget.segments != null && widget.segments!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildTransitSegmentsPreview(),
                        ],
                      ],
                    ),
                  ),
                ),

                // 안내 시작 전 오버레이
                if (!_isNavigating)
                  Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isTransit ? Icons.directions_transit : Icons.directions_car,
                              size: 48,
                              color: isTransit ? AppColors.busColor : AppColors.carColor,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              isTransit ? '대중교통 경로' : '자동차 경로',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${widget.distanceKm.toStringAsFixed(1)}km, 약 ${widget.durationMinutes}분',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'CO₂ ${widget.co2Kg.toStringAsFixed(2)}kg',
                              style: TextStyle(
                                color: isTransit ? AppColors.success : AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 정보 패널
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                // 핸들 바
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                // 실시간 통계
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColumn(
                      icon: Icons.straighten,
                      label: '이동 거리',
                      value: '${_distanceTraveled.toStringAsFixed(1)} km',
                    ),
                    _buildStatColumn(
                      icon: Icons.cloud_outlined,
                      label: 'CO₂ 배출',
                      value: '${_co2Emitted.toStringAsFixed(2)} kg',
                      valueColor: isTransit ? AppColors.success : AppColors.warning,
                    ),
                    _buildStatColumn(
                      icon: Icons.stars,
                      label: '적립 포인트',
                      value: '+$_earnedPoints P',
                      valueColor: AppColors.accent,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // 시작/정지 버튼
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isNavigating ? _stopNavigation : _startNavigation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isNavigating
                          ? AppColors.error
                          : (isTransit ? AppColors.busColor : AppColors.carColor),
                    ),
                    child: Text(
                      _isNavigating ? '안내 종료' : '안내 시작',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransitSegmentsPreview() {
    if (widget.segments == null || widget.segments!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < widget.segments!.length; i++) ...[
            if (i > 0) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.arrow_forward, size: 14, color: AppColors.textTertiary),
              ),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: widget.segments![i]['type'] == 'subway'
                    ? AppColors.subwayColor
                    : AppColors.busColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.segments![i]['line'] ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatColumn({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Icon(icon, size: 24, color: AppColors.textSecondary),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
