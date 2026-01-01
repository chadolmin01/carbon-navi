import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/constants/emission_factors.dart';
import '../../../../core/constants/point_rules.dart';
import '../../../../core/utils/co2_calculator.dart';
import '../../../../shared/services/mock_route_service.dart';
import '../../../../shared/models/route_segment.dart';
import '../../../../shared/widgets/animated_widgets.dart';
import '../../../../shared/widgets/shimmer_loading.dart';
import '../../../../shared/widgets/route_map_widget.dart';
import '../../../../shared/widgets/co2_segment_chart.dart';
import '../providers/route_compare_provider.dart';

/// 경로 비교 결과 페이지 - 자동차 vs 대중교통 CO₂ 비교
class RouteResultPage extends ConsumerStatefulWidget {
  final String origin;
  final String destination;

  const RouteResultPage({
    super.key,
    required this.origin,
    required this.destination,
  });

  @override
  ConsumerState<RouteResultPage> createState() => _RouteResultPageState();
}

class _RouteResultPageState extends ConsumerState<RouteResultPage>
    with TickerProviderStateMixin {
  MockRouteComparison? _comparison;
  CarRouteAnalysis? _carSegmentAnalysis;
  bool _isLoading = true;
  late AnimationController _counterController;
  late Animation<double> _co2Animation;

  @override
  void initState() {
    super.initState();
    _counterController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _loadRouteComparison();
  }

  @override
  void dispose() {
    _counterController.dispose();
    super.dispose();
  }

  Future<void> _loadRouteComparison() async {
    // 약간의 딜레이로 로딩 UX 제공
    await Future.delayed(const Duration(milliseconds: 800));

    final comparison = MockRouteService.generateRouteComparison(
      origin: widget.origin,
      destination: widget.destination,
      fuelType: FuelType.gasoline,
      vehicleSize: VehicleSize.medium,
    );

    // 구간별 CO₂ 분석 데이터 생성
    final segmentAnalysis = MockRouteService.generateSegmentAnalysis(
      totalDistanceKm: comparison.carRoute.distanceKm,
      segmentSizeKm: comparison.carRoute.distanceKm > 15 ? 2.0 : 1.0,
    );

    if (mounted) {
      _co2Animation = Tween<double>(
        begin: 0,
        end: comparison.co2SavedKg,
      ).animate(CurvedAnimation(
        parent: _counterController,
        curve: Curves.easeOutCubic,
      ));

      setState(() {
        _comparison = comparison;
        _carSegmentAnalysis = segmentAnalysis;
        _isLoading = false;
      });

      _counterController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('경로 비교 결과'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: _buildLoadingState(),
      );
    }

    final comparison = _comparison!;
    final carRoute = comparison.carRoute;
    final transitRoute = comparison.transitRoute;
    final savingPercentage = comparison.co2SavedPercent.toInt();

    return Scaffold(
      appBar: AppBar(
        title: const Text('경로 비교 결과'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 경로 요약 헤더
            FadeSlideIn(
              delayMs: 0,
              child: _buildRouteHeader(context),
            ),

            // CO₂ 절감 효과 배너
            FadeSlideIn(
              delayMs: 100,
              child: _buildSavingsBanner(context, savingPercentage),
            ),

            // 지도 미리보기
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: FadeSlideIn(
                delayMs: 150,
                child: RouteCompareMapWidget(
                  origin: widget.origin,
                  destination: widget.destination,
                  selectedRoute: 'transit',
                ),
              ),
            ),

            // 구간별 CO₂ 분석 (ExpansionTile - 기본 접힘)
            if (_carSegmentAnalysis != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: FadeSlideIn(
                  delayMs: 180,
                  child: Co2AnalysisSection(
                    segments: _carSegmentAnalysis!.segments,
                    totalDistanceKm: _carSegmentAnalysis!.totalDistanceKm,
                    initiallyExpanded: false,
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeSlideIn(
                    delayMs: 200,
                    child: Text(
                      '경로 옵션',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 대중교통 경로 (추천)
                  FadeSlideIn(
                    delayMs: 300,
                    child: TapBounce(
                      onTap: () => _navigateToRoute('transit', transitRoute),
                      child: _buildTransitRouteCard(
                        context,
                        transitRoute,
                        comparison.pointsResult,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 자동차 경로
                  FadeSlideIn(
                    delayMs: 400,
                    child: TapBounce(
                      onTap: () => _navigateToCarRoute(carRoute),
                      child: _buildCarRouteCard(
                        context,
                        carRoute,
                        comparison.pointsResult,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      children: [
        // 로딩 헤더
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.primary,
          ),
          child: Column(
            children: [
              const ShimmerLoading(width: 150, height: 20),
              const SizedBox(height: 12),
              const Icon(Icons.arrow_downward, color: Colors.white54, size: 20),
              const SizedBox(height: 12),
              const ShimmerLoading(width: 150, height: 20),
            ],
          ),
        ),

        // 로딩 배너
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    ShimmerLoading(width: 120, height: 14),
                    SizedBox(height: 8),
                    ShimmerLoading(width: 180, height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              ShimmerLoading(width: 80, height: 24),
              SizedBox(height: 16),
              SkeletonCard(height: 200),
              SizedBox(height: 12),
              SkeletonCard(height: 180),
            ],
          ),
        ),

        // 로딩 메시지
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              PulseAnimation(
                animate: true,
                child: const Text(
                  'CO₂ 배출량 계산 중...',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRouteHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primary,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.my_location, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(
                widget.origin,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Icon(Icons.arrow_downward, color: Colors.white54, size: 20),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(
                widget.destination,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsBanner(BuildContext context, int percentage) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.success.withValues(alpha: 0.1),
            AppColors.success.withValues(alpha: 0.05),
          ],
        ),
      ),
      child: Row(
        children: [
          ScaleIn(
            delayMs: 200,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco,
                color: AppColors.success,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '대중교통 이용 시 절감',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _co2Animation,
                  builder: (context, child) {
                    return Text(
                      'CO₂ ${_co2Animation.value.toStringAsFixed(2)}kg 절감 (-$percentage%)',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          ScaleIn(
            delayMs: 300,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '추천',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransitRouteCard(
    BuildContext context,
    MockTransitRoute route,
    RoutePointsResult pointsResult,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.success.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.busColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.directions_transit,
                    color: AppColors.busColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '대중교통',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _getTransitTypeDescription(route.segments),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AnimatedCounter(
                      value: pointsResult.transitPoints,
                      prefix: '+',
                      suffix: ' P',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      durationMs: 1000,
                    ),
                    const Text(
                      '3배 보너스',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const Divider(height: 24),

            // 상세 정보
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRouteDetail(
                  icon: Icons.access_time,
                  label: '소요시간',
                  value: '${route.durationMinutes}분',
                ),
                _buildRouteDetail(
                  icon: Icons.straighten,
                  label: '거리',
                  value: '${route.distanceKm.toStringAsFixed(1)}km',
                ),
                _buildRouteDetail(
                  icon: Icons.cloud_outlined,
                  label: 'CO₂ 배출',
                  value: '${route.co2Kg.toStringAsFixed(2)}kg',
                  valueColor: AppColors.success,
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 대중교통 상세 경로
            _buildTransitDetails(route.segments),

            const SizedBox(height: 12),

            // 선택 버튼
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _navigateToRoute('transit', route),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.navigation, size: 20),
                    SizedBox(width: 8),
                    Text(
                      '이 경로로 안내 시작',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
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

  Widget _buildCarRouteCard(
    BuildContext context,
    MockCarRoute route,
    RoutePointsResult pointsResult,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.carColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.directions_car,
                    color: AppColors.carColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '자동차',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '최단 경로',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedCounter(
                  value: pointsResult.carPoints,
                  prefix: '+',
                  suffix: ' P',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  durationMs: 1000,
                ),
              ],
            ),

            const Divider(height: 24),

            // 상세 정보
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRouteDetail(
                  icon: Icons.access_time,
                  label: '소요시간',
                  value: '${route.durationMinutes}분',
                ),
                _buildRouteDetail(
                  icon: Icons.straighten,
                  label: '거리',
                  value: '${route.distanceKm.toStringAsFixed(1)}km',
                ),
                _buildRouteDetail(
                  icon: Icons.cloud_outlined,
                  label: 'CO₂ 배출',
                  value: '${route.co2Kg.toStringAsFixed(2)}kg',
                  valueColor: AppColors.error,
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 선택 버튼 (2개: 시뮬레이션 / 실시간 주행)
            Row(
              children: [
                // 시뮬레이션 (기존)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _navigateToCarRoute(route),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.navigation, size: 18),
                        SizedBox(width: 6),
                        Text(
                          '시뮬레이션',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // 실시간 주행 (센서 기반)
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _navigateToLiveDriving(route),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.carColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.sensors, size: 18, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          '실시간 주행',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToRoute(String routeType, MockTransitRoute route) {
    context.push(
      AppRoutes.navigation,
      extra: {
        'routeType': routeType,
        'origin': widget.origin,
        'destination': widget.destination,
        'distanceKm': route.distanceKm,
        'durationMinutes': route.durationMinutes,
        'co2Kg': route.co2Kg,
        'points': route.points,
        'segments': route.segments.map((s) => {
          'type': s.transitType.name,
          'line': s.lineName,
          'stops': s.stops,
          'distanceKm': s.distanceKm,
        }).toList(),
      },
    );
  }

  void _navigateToCarRoute(MockCarRoute route) {
    context.push(
      AppRoutes.navigation,
      extra: {
        'routeType': 'car',
        'origin': widget.origin,
        'destination': widget.destination,
        'distanceKm': route.distanceKm,
        'durationMinutes': route.durationMinutes,
        'co2Kg': route.co2Kg,
        'points': route.points,
      },
    );
  }

  /// 실시간 주행 페이지로 이동 (센서 기반 이벤트 감지)
  void _navigateToLiveDriving(MockCarRoute route) {
    context.push(
      AppRoutes.liveDriving,
      extra: {
        'origin': widget.origin,
        'destination': widget.destination,
        'distanceKm': route.distanceKm,
        'durationMinutes': route.durationMinutes,
        'expectedCo2Kg': route.co2Kg,
        'basePoints': route.points,
      },
    );
  }

  String _getTransitTypeDescription(List<TransitSegment> segments) {
    final types = segments.map((s) {
      switch (s.transitType) {
        case TransitType.subway:
          return '지하철';
        case TransitType.cityBus:
          return '시내버스';
        case TransitType.expressBus:
          return '광역버스';
        case TransitType.ktx:
          return 'KTX';
        case TransitType.taxi:
          return '택시';
        case TransitType.train:
          return '기차';
        case TransitType.walking:
          return '도보';
        case TransitType.cycling:
          return '자전거';
      }
    }).toSet().toList();
    return types.join(' + ');
  }

  Widget _buildRouteDetail({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildTransitDetails(List<TransitSegment> segments) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < segments.length; i++) ...[
            if (i > 0) ...[
              const Icon(Icons.arrow_forward, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: segments[i].transitType == TransitType.subway
                    ? AppColors.subwayColor
                    : AppColors.busColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    segments[i].transitType == TransitType.subway
                        ? Icons.subway
                        : Icons.directions_bus,
                    color: Colors.white,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    segments[i].lineName ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
