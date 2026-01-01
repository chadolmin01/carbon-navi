import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/widgets/route_map_widget.dart';
import '../../../../shared/widgets/climate_data_overlay.dart';

/// 홈 화면용 전체 지도 위젯 (구글/카카오 네비 스타일)
class HomeMapWidget extends StatefulWidget {
  final LatLng? center;
  final double initialZoom;
  final void Function(LatLng)? onMapTap;
  final void Function(LatLng)? onMapLongPress;
  final void Function(MapController)? onMapReady;
  final void Function(LatLng)? onLocationUpdate;
  final bool showCarbonLayer;
  final CarbonLayerType carbonLayerType;
  final bool enableGPS;

  // 경로 표시용 데이터
  final List<LatLng>? routePoints;
  final LatLng? originMarker;
  final LatLng? destinationMarker;
  final Color? routeColor;

  const HomeMapWidget({
    super.key,
    this.center,
    this.initialZoom = 14.0,
    this.onMapTap,
    this.onMapLongPress,
    this.onMapReady,
    this.onLocationUpdate,
    this.showCarbonLayer = false,
    this.carbonLayerType = CarbonLayerType.park,
    this.enableGPS = true,
    this.routePoints,
    this.originMarker,
    this.destinationMarker,
    this.routeColor,
  });

  @override
  State<HomeMapWidget> createState() => _HomeMapWidgetState();
}

class _HomeMapWidgetState extends State<HomeMapWidget>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  final LocationService _locationService = LocationService();
  StreamSubscription<LatLng>? _locationSubscription;

  LatLng? _currentLocation;
  bool _isGPSInitialized = false;
  bool _isFollowingUser = true;

  // 펄스 애니메이션
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _currentLocation = widget.center ?? SeoulLocations.center;

    // 펄스 애니메이션 설정
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // GPS 초기화
    if (widget.enableGPS) {
      _initializeGPS();
    }

    // 지도 준비 완료 시 콜백
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onMapReady?.call(_mapController);
    });
  }

  Future<void> _initializeGPS() async {
    print('[HomeMapWidget] GPS 초기화 시작...');

    try {
      // 현재 위치 가져오기
      final location = await _locationService.getCurrentLocation();
      print('[HomeMapWidget] 위치 결과: $location');

      if (location != null && mounted) {
        setState(() {
          _currentLocation = location;
          _isGPSInitialized = true;
        });

        // 지도 이동 (약간 딜레이 후)
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted && _isFollowingUser) {
          _mapController.move(location, widget.initialZoom);
          print('[HomeMapWidget] 지도 이동 완료: $location, zoom: ${widget.initialZoom}');
        }

        widget.onLocationUpdate?.call(location);
      }

      // 실시간 추적 시작
      await _locationService.startTracking(distanceFilter: 5);
      _locationSubscription = _locationService.locationStream.listen((location) {
        if (mounted) {
          setState(() {
            _currentLocation = location;
            _isGPSInitialized = true;
          });

          // 사용자 따라가기 모드일 때만 지도 이동
          if (_isFollowingUser) {
            _mapController.move(location, _mapController.camera.zoom);
          }

          widget.onLocationUpdate?.call(location);
        }
      });

      print('[HomeMapWidget] 실시간 추적 시작됨');
    } catch (e) {
      print('[HomeMapWidget] GPS 초기화 오류: $e');
      // 오류 발생 시에도 기본 위치 표시
      if (mounted) {
        setState(() {
          _isGPSInitialized = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _locationSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _currentLocation ?? SeoulLocations.center,
        initialZoom: widget.initialZoom,
        minZoom: 10,
        maxZoom: 18,
        onTap: (tapPosition, latLng) {
          widget.onMapTap?.call(latLng);
        },
        onLongPress: (tapPosition, latLng) {
          widget.onMapLongPress?.call(latLng);
        },
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
      ),
      children: [
        // CartoDB Voyager 타일 (깔끔한 스타일)
        TileLayer(
          urlTemplate: 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
          userAgentPackageName: 'com.hackathon.carbon_navi',
          maxZoom: 20,
        ),

        // CO2 기후 데이터 오버레이 (통합)
        CarbonDataOverlay(
          isVisible: widget.showCarbonLayer,
          layerType: widget.carbonLayerType,
          opacity: 0.5,
        ),

        // 경로 폴리라인 (그림자 효과)
        if (widget.routePoints != null && widget.routePoints!.length >= 2)
          PolylineLayer(
            polylines: [
              // 그림자 라인
              Polyline(
                points: widget.routePoints!,
                strokeWidth: 8.0,
                color: Colors.black.withValues(alpha: 0.2),
              ),
              // 메인 라인
              Polyline(
                points: widget.routePoints!,
                strokeWidth: 5.0,
                color: widget.routeColor ?? const Color(0xFF6366F1),
                borderStrokeWidth: 2.0,
                borderColor: Colors.white,
              ),
            ],
          ),

        // 출발지/도착지 마커
        if (widget.originMarker != null || widget.destinationMarker != null)
          MarkerLayer(
            markers: [
              // 출발지 마커
              if (widget.originMarker != null)
                Marker(
                  point: widget.originMarker!,
                  width: 50,
                  height: 60,
                  child: _buildRouteMarker(isOrigin: true),
                ),
              // 도착지 마커
              if (widget.destinationMarker != null)
                Marker(
                  point: widget.destinationMarker!,
                  width: 50,
                  height: 60,
                  child: _buildRouteMarker(isOrigin: false),
                ),
            ],
          ),

        // 현재 위치 마커
        if (_currentLocation != null)
          MarkerLayer(
            markers: [
              Marker(
                point: _currentLocation!,
                width: 80,
                height: 80,
                child: _buildCurrentLocationMarker(),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildCurrentLocationMarker() {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // 외곽 펄스 효과 (애니메이션)
            Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(
                    alpha: 0.15 * (1.2 - _pulseAnimation.value + 0.8),
                  ),
                ),
              ),
            ),
            // 중간 원
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            // 중앙 포인트
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isGPSInitialized ? AppColors.primary : Colors.grey,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: (_isGPSInitialized ? AppColors.primary : Colors.grey)
                        .withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
            // GPS 상태 표시
            if (!_isGPSInitialized)
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'GPS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// 출발지/도착지 마커 위젯
  Widget _buildRouteMarker({required bool isOrigin}) {
    final color = isOrigin ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final label = isOrigin ? '출발' : '도착';
    final icon = isOrigin ? Icons.trip_origin_rounded : Icons.location_on_rounded;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 라벨
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        // 핀 포인트
        Container(
          width: 4,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(2)),
          ),
        ),
        // 아이콘 핀
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            icon,
            size: 16,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  /// 현재 위치로 이동
  void moveToCurrentLocation() {
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 15.0);
      setState(() {
        _isFollowingUser = true;
      });
    }
  }
}

/// 홈 화면 검색창 (구글맵 스타일)
class HomeSearchBar extends StatelessWidget {
  final VoidCallback onTap;
  final String hintText;

  const HomeSearchBar({
    super.key,
    required this.onTap,
    this.hintText = '어디로 갈까요?',
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.search,
              color: AppColors.primary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hintText,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Container(
              width: 1,
              height: 24,
              color: Colors.grey.withValues(alpha: 0.3),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.mic,
              color: AppColors.textSecondary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
