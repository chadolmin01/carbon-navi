import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';

/// 서울 주요 지점 좌표 (Mock 데이터)
class SeoulLocations {
  static const LatLng gangnam = LatLng(37.4979, 127.0276);
  static const LatLng seoul = LatLng(37.5546, 126.9706);  // 서울역
  static const LatLng hongdae = LatLng(37.5563, 126.9220);
  static const LatLng yeouido = LatLng(37.5219, 126.9245);
  static const LatLng jamsil = LatLng(37.5133, 127.1001);
  static const LatLng pangyo = LatLng(37.3947, 127.1112);
  static const LatLng sinchon = LatLng(37.5597, 126.9368);
  static const LatLng itaewon = LatLng(37.5344, 126.9948);
  static const LatLng center = LatLng(37.5665, 126.9780); // 서울 중심

  /// 지역명으로 좌표 반환
  static LatLng getLocation(String name) {
    final normalized = name.replaceAll('역', '').replaceAll(' ', '').toLowerCase();
    switch (normalized) {
      case '강남':
        return gangnam;
      case '서울':
        return seoul;
      case '홍대':
      case '홍대입구':
        return hongdae;
      case '여의도':
        return yeouido;
      case '잠실':
        return jamsil;
      case '판교':
        return pangyo;
      case '신촌':
        return sinchon;
      case '이태원':
        return itaewon;
      default:
        return center;
    }
  }
}

/// Mock 경로 생성기
class MockRouteGenerator {
  /// 두 지점 사이의 mock 경로 생성 (곡선 효과)
  static List<LatLng> generateRoute(LatLng start, LatLng end, {bool isTransit = false}) {
    final points = <LatLng>[];
    points.add(start);

    // 중간 지점들 추가 (약간의 곡선 효과)
    final steps = isTransit ? 8 : 5;
    for (int i = 1; i < steps; i++) {
      final t = i / steps;
      final lat = start.latitude + (end.latitude - start.latitude) * t;
      final lng = start.longitude + (end.longitude - start.longitude) * t;

      // 약간의 변동 추가 (실제 도로처럼 보이게)
      final offset = isTransit
          ? (i % 2 == 0 ? 0.002 : -0.002)  // 대중교통은 직선에 가깝게
          : (i % 2 == 0 ? 0.005 : -0.003); // 자동차는 더 구불구불

      points.add(LatLng(lat + offset * (1 - t), lng + offset * t));
    }

    points.add(end);
    return points;
  }

  /// 자동차 경로 (빨간/보라 계열)
  static List<LatLng> generateCarRoute(String origin, String destination) {
    return generateRoute(
      SeoulLocations.getLocation(origin),
      SeoulLocations.getLocation(destination),
      isTransit: false,
    );
  }

  /// 대중교통 경로 (파란/초록 계열)
  static List<LatLng> generateTransitRoute(String origin, String destination) {
    return generateRoute(
      SeoulLocations.getLocation(origin),
      SeoulLocations.getLocation(destination),
      isTransit: true,
    );
  }
}

/// 경로 지도 위젯
class RouteMapWidget extends StatelessWidget {
  final String origin;
  final String destination;
  final bool showCarRoute;
  final bool showTransitRoute;
  final double height;
  final bool interactive;
  final String? highlightedRoute; // 'car' or 'transit'

  const RouteMapWidget({
    super.key,
    required this.origin,
    required this.destination,
    this.showCarRoute = true,
    this.showTransitRoute = true,
    this.height = 200,
    this.interactive = true,
    this.highlightedRoute,
  });

  @override
  Widget build(BuildContext context) {
    final originLatLng = SeoulLocations.getLocation(origin);
    final destLatLng = SeoulLocations.getLocation(destination);

    // 지도 중심점 계산
    final centerLat = (originLatLng.latitude + destLatLng.latitude) / 2;
    final centerLng = (originLatLng.longitude + destLatLng.longitude) / 2;
    final center = LatLng(centerLat, centerLng);

    // 줌 레벨 계산 (거리에 따라)
    final distance = const Distance().as(
      LengthUnit.Kilometer,
      originLatLng,
      destLatLng,
    );
    final zoom = _calculateZoom(distance);

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          interactionOptions: InteractionOptions(
            flags: interactive
                ? InteractiveFlag.all
                : InteractiveFlag.none,
          ),
        ),
        children: [
          // 기본 타일 레이어 (CartoDB Voyager - 깔끔한 스타일)
          TileLayer(
            urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
            userAgentPackageName: 'com.hackathon.carbon_navi',
            maxZoom: 20,
          ),

          // 경로 폴리라인
          PolylineLayer(
            polylines: [
              // 자동차 경로
              if (showCarRoute)
                Polyline(
                  points: MockRouteGenerator.generateCarRoute(origin, destination),
                  color: highlightedRoute == 'car'
                      ? AppColors.carColor
                      : AppColors.carColor.withValues(alpha: 0.5),
                  strokeWidth: highlightedRoute == 'car' ? 5 : 3,
                ),
              // 대중교통 경로
              if (showTransitRoute)
                Polyline(
                  points: MockRouteGenerator.generateTransitRoute(origin, destination),
                  color: highlightedRoute == 'transit'
                      ? AppColors.busColor
                      : AppColors.busColor.withValues(alpha: 0.5),
                  strokeWidth: highlightedRoute == 'transit' ? 5 : 3,
                ),
            ],
          ),

          // 마커 레이어
          MarkerLayer(
            markers: [
              // 출발지 마커
              Marker(
                point: originLatLng,
                width: 40,
                height: 40,
                child: _buildMarker(
                  icon: Icons.my_location,
                  color: AppColors.primary,
                  label: '출발',
                ),
              ),
              // 도착지 마커
              Marker(
                point: destLatLng,
                width: 40,
                height: 40,
                child: _buildMarker(
                  icon: Icons.location_on,
                  color: AppColors.error,
                  label: '도착',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMarker({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ],
    );
  }

  double _calculateZoom(double distanceKm) {
    if (distanceKm < 2) return 14.5;
    if (distanceKm < 5) return 13.5;
    if (distanceKm < 10) return 12.5;
    if (distanceKm < 20) return 11.5;
    return 10.5;
  }
}

/// 내비게이션용 지도 위젯 (실시간 위치 표시)
class NavigationMapWidget extends StatelessWidget {
  final String origin;
  final String destination;
  final String routeType; // 'car' or 'transit'
  final double progress; // 0.0 ~ 1.0
  final double height;

  const NavigationMapWidget({
    super.key,
    required this.origin,
    required this.destination,
    required this.routeType,
    this.progress = 0.0,
    this.height = 250,
  });

  @override
  Widget build(BuildContext context) {
    final originLatLng = SeoulLocations.getLocation(origin);
    final destLatLng = SeoulLocations.getLocation(destination);

    // 현재 위치 계산 (progress에 따라)
    final currentLat = originLatLng.latitude +
        (destLatLng.latitude - originLatLng.latitude) * progress;
    final currentLng = originLatLng.longitude +
        (destLatLng.longitude - originLatLng.longitude) * progress;
    final currentPosition = LatLng(currentLat, currentLng);

    // 경로 생성
    final routePoints = routeType == 'car'
        ? MockRouteGenerator.generateCarRoute(origin, destination)
        : MockRouteGenerator.generateTransitRoute(origin, destination);

    // 남은 경로만 표시
    final remainingIndex = (routePoints.length * progress).floor();
    final remainingRoute = remainingIndex < routePoints.length
        ? [currentPosition, ...routePoints.sublist(remainingIndex + 1)]
        : [currentPosition, destLatLng];

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: FlutterMap(
        options: MapOptions(
          initialCenter: currentPosition,
          initialZoom: 14.5,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
            userAgentPackageName: 'com.hackathon.carbon_navi',
            maxZoom: 20,
          ),

          // 남은 경로
          PolylineLayer(
            polylines: [
              Polyline(
                points: remainingRoute,
                color: routeType == 'car' ? AppColors.carColor : AppColors.busColor,
                strokeWidth: 5,
              ),
            ],
          ),

          // 마커
          MarkerLayer(
            markers: [
              // 현재 위치
              Marker(
                point: currentPosition,
                width: 50,
                height: 50,
                child: _buildCurrentLocationMarker(routeType),
              ),
              // 도착지
              Marker(
                point: destLatLng,
                width: 40,
                height: 40,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.flag, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLocationMarker(String type) {
    final color = type == 'car' ? AppColors.carColor : AppColors.busColor;
    final icon = type == 'car' ? Icons.directions_car : Icons.directions_transit;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

/// 경로 비교 미니 지도 (RouteResultPage용)
class RouteCompareMapWidget extends StatelessWidget {
  final String origin;
  final String destination;
  final String selectedRoute; // 'car' or 'transit' or 'none'

  const RouteCompareMapWidget({
    super.key,
    required this.origin,
    required this.destination,
    this.selectedRoute = 'none',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.map, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                '경로 미리보기',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              // 범례
              _buildLegendItem(AppColors.carColor, '자동차'),
              const SizedBox(width: 12),
              _buildLegendItem(AppColors.busColor, '대중교통'),
            ],
          ),
        ),
        RouteMapWidget(
          origin: origin,
          destination: destination,
          showCarRoute: true,
          showTransitRoute: true,
          height: 180,
          interactive: false,
          highlightedRoute: selectedRoute,
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
