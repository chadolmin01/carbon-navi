import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/kakao_mobility_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../../shared/data/ndvi_mock_data.dart';

/// 이동 수단 타입
enum TransportMode {
  transit,  // 대중교통
  car,      // 자동차
  bike,     // 자전거
  walk,     // 도보
}

/// 경로 구간 정보
class RouteSegmentInfo {
  final String type;
  final String? lineName;
  final double distanceKm;
  final int durationMinutes;
  final double co2Kg;
  final Color color;
  final TrafficState? traffic; // 교통 상황 (자동차용)
  final int? stationCount; // 정거장 수 (대중교통용)

  const RouteSegmentInfo({
    required this.type,
    this.lineName,
    required this.distanceKm,
    required this.durationMinutes,
    required this.co2Kg,
    required this.color,
    this.traffic,
    this.stationCount,
  });
}

/// 경로 옵션 정보
class RouteOption {
  final String id;
  final TransportMode mode;
  final int totalMinutes;
  final double totalDistanceKm;
  final double totalCo2Kg;
  final int cost;
  final int points;
  final List<RouteSegmentInfo> segments;
  final bool isRecommended;
  final String? tag;
  final TrafficState? overallTraffic; // 전체 교통 상황
  final KakaoRouteResult? kakaoResult; // 원본 카카오 결과

  const RouteOption({
    required this.id,
    required this.mode,
    required this.totalMinutes,
    required this.totalDistanceKm,
    required this.totalCo2Kg,
    required this.cost,
    required this.points,
    required this.segments,
    this.isRecommended = false,
    this.tag,
    this.overallTraffic,
    this.kakaoResult,
  });

  int get co2Level {
    if (totalCo2Kg < 0.3) return 0;
    if (totalCo2Kg < 0.8) return 1;
    if (totalCo2Kg < 2.0) return 2;
    return 3;
  }

  Color get co2Color {
    switch (co2Level) {
      case 0: return const Color(0xFF10B981);
      case 1: return const Color(0xFF34D399);
      case 2: return const Color(0xFFF59E0B);
      default: return const Color(0xFFEF4444);
    }
  }
}

/// 경로 결과 플로팅 바텀시트 - 모던 UI
class RouteResultSheet extends ConsumerStatefulWidget {
  final String origin;
  final String destination;
  final VoidCallback onClose;
  final void Function(String routeType, Map<String, dynamic> routeData) onStartNavigation;
  final void Function(String locationType)? onEditLocation;
  final MapController? mapController;
  final void Function(List<LatLng> points, LatLng origin, LatLng destination)? onRouteSelected;

  const RouteResultSheet({
    super.key,
    required this.origin,
    required this.destination,
    required this.onClose,
    required this.onStartNavigation,
    this.onEditLocation,
    this.mapController,
    this.onRouteSelected,
  });

  @override
  ConsumerState<RouteResultSheet> createState() => _RouteResultSheetState();
}

class _RouteResultSheetState extends ConsumerState<RouteResultSheet>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  TransportMode _selectedMode = TransportMode.transit;
  String? _selectedRouteId;
  String? _expandedRouteId;

  late AnimationController _sheetController;
  late AnimationController _contentController;
  late AnimationController _tabController;

  late Animation<double> _sheetAnimation;
  late Animation<double> _contentAnimation;

  double _sheetHeight = 0.52;
  final double _minHeight = 0.28;
  final double _maxHeight = 0.88;

  Map<TransportMode, List<RouteOption>> _routeOptions = {};

  // 모던한 컬러 팔레트
  static const _cardBg = Color(0xFFFAFAFA);
  static const _cardBorder = Color(0xFFE5E7EB);
  static const _primaryGradientStart = Color(0xFF6366F1);
  static const _primaryGradientEnd = Color(0xFF8B5CF6);

  @override
  void initState() {
    super.initState();

    _sheetController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _contentController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _tabController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _sheetAnimation = CurvedAnimation(
      parent: _sheetController,
      curve: Curves.easeOutExpo,
    );

    _contentAnimation = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeOutCubic,
    );

    _sheetController.forward();
    _loadRouteOptions();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _contentController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // 카카오 API 경로 결과 저장
  MultiRouteResult? _kakaoRoutes;

  // 출발지/도착지 좌표 저장
  LatLng? _originLatLng;
  LatLng? _destLatLng;

  Future<void> _loadRouteOptions() async {
    try {
      // 현재 위치 가져오기 (출발지가 "현재 위치"인 경우)
      LatLng? originLatLng;
      LatLng? destLatLng;

      if (widget.origin == '현재 위치' || widget.origin.isEmpty) {
        final locationService = LocationService();
        originLatLng = await locationService.getCurrentLocation();
      }

      // 장소 검색으로 좌표 가져오기
      if (originLatLng == null) {
        final originPlaces = await KakaoMobilityService.searchPlaces(widget.origin);
        if (originPlaces.isNotEmpty) {
          originLatLng = originPlaces.first.location;
        }
      }

      final destPlaces = await KakaoMobilityService.searchPlaces(widget.destination);
      if (destPlaces.isNotEmpty) {
        destLatLng = destPlaces.first.location;
      }

      // 기본 좌표 (서울)
      originLatLng ??= const LatLng(37.5665, 126.9780);
      destLatLng ??= const LatLng(37.4979, 127.0276);

      // 좌표 저장
      _originLatLng = originLatLng;
      _destLatLng = destLatLng;

      // 카카오 API로 모든 경로 조회
      _kakaoRoutes = await KakaoMobilityService.getAllRoutes(
        origin: originLatLng,
        destination: destLatLng,
      );

      if (mounted) {
        setState(() {
          _routeOptions = _convertKakaoToRouteOptions(_kakaoRoutes!);
          _isLoading = false;
          if (_routeOptions[_selectedMode]?.isNotEmpty == true) {
            _selectedRouteId = _routeOptions[_selectedMode]!.first.id;
            // 첫 번째 경로를 지도에 표시
            _notifyRouteSelected(_routeOptions[_selectedMode]!.first);
          }
        });
        _contentController.forward();
        _focusMapOnRoute();
      }
    } catch (e) {
      print('[RouteResultSheet] 경로 로딩 오류: $e');
      // 오류 시 Mock 데이터 사용
      if (mounted) {
        setState(() {
          _routeOptions = _generateMockRouteOptions();
          _isLoading = false;
          if (_routeOptions[_selectedMode]?.isNotEmpty == true) {
            _selectedRouteId = _routeOptions[_selectedMode]!.first.id;
          }
        });
        _contentController.forward();
        _focusMapOnRoute();
      }
    }
  }

  /// 카카오 API 결과를 RouteOption으로 변환 (여러 경로 지원)
  Map<TransportMode, List<RouteOption>> _convertKakaoToRouteOptions(MultiRouteResult routes) {
    // 자동차 경로들 변환
    final carOptions = routes.carRoutes.isNotEmpty
        ? routes.carRoutes.asMap().entries.map((entry) {
            final i = entry.key;
            final route = entry.value;
            return _kakaoToRouteOption(
              route,
              'car_$i',
              TransportMode.car,
              '자동차',
              isRecommended: i == 0 && routes.fastest.transportType == TransportType.car,
              tag: route.routeTag,
            );
          }).toList()
        : [_kakaoToRouteOption(routes.car, 'car_0', TransportMode.car, '자동차')];

    // 대중교통 경로들 변환
    final transitOptions = routes.transitRoutes.isNotEmpty
        ? routes.transitRoutes.asMap().entries.map((entry) {
            final i = entry.key;
            final route = entry.value;
            return _kakaoToRouteOption(
              route,
              'transit_$i',
              TransportMode.transit,
              '대중교통',
              isRecommended: i == 0 && routes.fastest.transportType == TransportType.transit,
              tag: route.routeTag,
            );
          }).toList()
        : [_kakaoToRouteOption(routes.transit, 'transit_0', TransportMode.transit, '대중교통')];

    return {
      TransportMode.transit: transitOptions,
      TransportMode.car: carOptions,
      TransportMode.bike: [_kakaoToRouteOption(routes.bicycle, 'bike_0', TransportMode.bike, '자전거', tag: 'Zero CO2')],
      TransportMode.walk: [_kakaoToRouteOption(routes.walking, 'walk_0', TransportMode.walk, '도보', tag: 'Zero CO2')],
    };
  }

  RouteOption _kakaoToRouteOption(
    KakaoRouteResult kakao,
    String id,
    TransportMode mode,
    String modeName, {
    bool isRecommended = false,
    String? tag,
  }) {
    // CO2 절감량 계산 (자동차 대비)
    final carCo2 = _kakaoRoutes?.car.co2Emission ?? kakao.co2Emission;
    final savings = carCo2 - kakao.co2Emission;
    final rawPoints = savings / 10;
    final points = (rawPoints.isNaN || rawPoints.isInfinite ? 0.0 : rawPoints).round().clamp(0, 500);

    // NaN 체크
    final distanceKm = kakao.distanceKm.isNaN ? 0.0 : kakao.distanceKm;
    final durationMinutes = kakao.durationMinutes;
    final co2Kg = kakao.co2Emission.isNaN ? 0.0 : kakao.co2Emission / 1000;

    // 세그먼트 생성
    List<RouteSegmentInfo> segments = [];

    if (mode == TransportMode.car && kakao.roadSections.isNotEmpty) {
      // 자동차: 도로 구간별 정보 사용
      segments = kakao.roadSections.map((section) {
        return RouteSegmentInfo(
          type: 'car',
          lineName: section.name.isNotEmpty ? section.name : null,
          distanceKm: section.distance / 1000,
          durationMinutes: (section.duration / 60).round(),
          co2Kg: section.co2Emission / 1000,
          color: Color(section.traffic.colorValue),
          traffic: section.traffic,
        );
      }).toList();
    } else if (mode == TransportMode.transit && kakao.transitLegs.isNotEmpty) {
      // 대중교통: 구간별 정보 사용
      segments = kakao.transitLegs.map((leg) {
        return RouteSegmentInfo(
          type: leg.mode,
          lineName: leg.lineName,
          distanceKm: leg.distance / 1000,
          durationMinutes: (leg.duration / 60).round(),
          co2Kg: leg.co2Emission / 1000,
          color: leg.lineColor != null
              ? Color(int.parse(leg.lineColor!.replaceFirst('#', '0xFF')))
              : _getModeColor(mode),
          stationCount: leg.stationCount,
        );
      }).toList();
    } else {
      // 기본: 단일 세그먼트
      segments = [
        RouteSegmentInfo(
          type: modeName,
          distanceKm: distanceKm,
          durationMinutes: durationMinutes,
          co2Kg: co2Kg,
          color: _getModeColor(mode),
        ),
      ];
    }

    // 교통 상황 기반 태그 생성
    String? trafficTag = tag;
    if (mode == TransportMode.car && kakao.overallTraffic != TrafficState.unknown) {
      if (kakao.overallTraffic == TrafficState.jam) {
        trafficTag = '정체 구간 있음';
      } else if (kakao.overallTraffic == TrafficState.normal) {
        trafficTag = tag ?? '원활';
      }
    }

    return RouteOption(
      id: id,
      mode: mode,
      totalMinutes: durationMinutes,
      totalDistanceKm: distanceKm,
      totalCo2Kg: co2Kg,
      cost: kakao.taxiFare ?? kakao.tollFare ?? 0,
      points: points,
      isRecommended: isRecommended || kakao.co2Emission == 0,
      tag: trafficTag ?? (kakao.co2Emission == 0 ? '탄소 제로' : null),
      segments: segments,
      overallTraffic: kakao.overallTraffic,
      kakaoResult: kakao,
    );
  }

  Color _getModeColor(TransportMode mode) {
    switch (mode) {
      case TransportMode.transit:
        return const Color(0xFF0068B7);
      case TransportMode.car:
        return const Color(0xFF6B7280);
      case TransportMode.bike:
        return const Color(0xFF10B981);
      case TransportMode.walk:
        return const Color(0xFF8B5CF6);
    }
  }

  Map<TransportMode, List<RouteOption>> _generateMockRouteOptions() {
    final random = Random(widget.origin.hashCode + widget.destination.hashCode);
    final baseDistance = 5.0 + random.nextDouble() * 15.0;

    return {
      TransportMode.transit: _generateTransitOptions(baseDistance, random),
      TransportMode.car: _generateCarOptions(baseDistance, random),
      TransportMode.bike: _generateBikeOptions(baseDistance, random),
      TransportMode.walk: _generateWalkOptions(baseDistance, random),
    };
  }

  List<RouteOption> _generateTransitOptions(double baseDistance, Random random) {
    return [
      RouteOption(
        id: 'transit_1',
        mode: TransportMode.transit,
        totalMinutes: 25 + random.nextInt(15),
        totalDistanceKm: baseDistance * 0.95,
        totalCo2Kg: 0.15 + random.nextDouble() * 0.2,
        cost: 1400,
        points: 150 + random.nextInt(50),
        isRecommended: true,
        tag: '최소 탄소',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: 0.3, durationMinutes: 4, co2Kg: 0, color: Colors.grey),
          RouteSegmentInfo(type: 'subway', lineName: '2호선', distanceKm: baseDistance * 0.6, durationMinutes: 15, co2Kg: 0.08, color: const Color(0xFF00A84D)),
          RouteSegmentInfo(type: 'bus', lineName: '370', distanceKm: baseDistance * 0.25, durationMinutes: 8, co2Kg: 0.12, color: const Color(0xFF0068B7)),
          RouteSegmentInfo(type: 'walk', distanceKm: 0.2, durationMinutes: 3, co2Kg: 0, color: Colors.grey),
        ],
      ),
      RouteOption(
        id: 'transit_2',
        mode: TransportMode.transit,
        totalMinutes: 35 + random.nextInt(10),
        totalDistanceKm: baseDistance * 1.1,
        totalCo2Kg: 0.25 + random.nextDouble() * 0.15,
        cost: 1400,
        points: 140 + random.nextInt(30),
        tag: '환승 적음',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: 0.4, durationMinutes: 5, co2Kg: 0, color: Colors.grey),
          RouteSegmentInfo(type: 'bus', lineName: '143', distanceKm: baseDistance * 0.9, durationMinutes: 25, co2Kg: 0.22, color: const Color(0xFF0068B7)),
          RouteSegmentInfo(type: 'walk', distanceKm: 0.15, durationMinutes: 2, co2Kg: 0, color: Colors.grey),
        ],
      ),
      RouteOption(
        id: 'transit_3',
        mode: TransportMode.transit,
        totalMinutes: 20 + random.nextInt(10),
        totalDistanceKm: baseDistance * 0.9,
        totalCo2Kg: 0.35 + random.nextDouble() * 0.2,
        cost: 2800,
        points: 120 + random.nextInt(40),
        tag: '최단 시간',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: 0.2, durationMinutes: 3, co2Kg: 0, color: Colors.grey),
          RouteSegmentInfo(type: 'subway', lineName: '9호선(급행)', distanceKm: baseDistance * 0.7, durationMinutes: 12, co2Kg: 0.06, color: const Color(0xFFD4A03F)),
          RouteSegmentInfo(type: 'walk', distanceKm: 0.3, durationMinutes: 4, co2Kg: 0, color: Colors.grey),
        ],
      ),
    ];
  }

  List<RouteOption> _generateCarOptions(double baseDistance, Random random) {
    return [
      RouteOption(
        id: 'car_1',
        mode: TransportMode.car,
        totalMinutes: 15 + random.nextInt(10),
        totalDistanceKm: baseDistance * 0.85,
        totalCo2Kg: 1.8 + random.nextDouble() * 0.8,
        cost: 3500 + random.nextInt(2000),
        points: 30 + random.nextInt(20),
        tag: '최단 시간',
        segments: [
          RouteSegmentInfo(type: 'car', distanceKm: baseDistance * 0.85, durationMinutes: 18, co2Kg: 2.1, color: AppColors.carColor),
        ],
      ),
      RouteOption(
        id: 'car_2',
        mode: TransportMode.car,
        totalMinutes: 20 + random.nextInt(8),
        totalDistanceKm: baseDistance * 1.0,
        totalCo2Kg: 1.5 + random.nextDouble() * 0.6,
        cost: 2800 + random.nextInt(1500),
        points: 40 + random.nextInt(20),
        isRecommended: true,
        tag: '최소 탄소',
        segments: [
          RouteSegmentInfo(type: 'car', distanceKm: baseDistance * 1.0, durationMinutes: 22, co2Kg: 1.7, color: AppColors.carColor),
        ],
      ),
      RouteOption(
        id: 'car_3',
        mode: TransportMode.car,
        totalMinutes: 25 + random.nextInt(10),
        totalDistanceKm: baseDistance * 1.2,
        totalCo2Kg: 2.2 + random.nextDouble() * 0.5,
        cost: 2000 + random.nextInt(1000),
        points: 25 + random.nextInt(15),
        tag: '최저 요금',
        segments: [
          RouteSegmentInfo(type: 'car', distanceKm: baseDistance * 1.2, durationMinutes: 28, co2Kg: 2.5, color: AppColors.carColor),
        ],
      ),
    ];
  }

  List<RouteOption> _generateBikeOptions(double baseDistance, Random random) {
    return [
      RouteOption(
        id: 'bike_1',
        mode: TransportMode.bike,
        totalMinutes: (baseDistance * 4).round() + random.nextInt(10),
        totalDistanceKm: baseDistance * 0.9,
        totalCo2Kg: 0,
        cost: 1000,
        points: 200 + random.nextInt(50),
        isRecommended: true,
        tag: '탄소 제로',
        segments: [
          RouteSegmentInfo(type: 'bike', distanceKm: baseDistance * 0.9, durationMinutes: (baseDistance * 4).round(), co2Kg: 0, color: const Color(0xFF10B981)),
        ],
      ),
      RouteOption(
        id: 'bike_2',
        mode: TransportMode.bike,
        totalMinutes: (baseDistance * 3.5).round() + random.nextInt(8),
        totalDistanceKm: baseDistance * 0.85,
        totalCo2Kg: 0,
        cost: 1000,
        points: 180 + random.nextInt(40),
        tag: '최단 경로',
        segments: [
          RouteSegmentInfo(type: 'bike', distanceKm: baseDistance * 0.85, durationMinutes: (baseDistance * 3.5).round(), co2Kg: 0, color: const Color(0xFF10B981)),
        ],
      ),
      RouteOption(
        id: 'bike_3',
        mode: TransportMode.bike,
        totalMinutes: (baseDistance * 4.5).round() + random.nextInt(10),
        totalDistanceKm: baseDistance * 1.0,
        totalCo2Kg: 0,
        cost: 1000,
        points: 220 + random.nextInt(60),
        tag: '자전거 도로',
        segments: [
          RouteSegmentInfo(type: 'bike', distanceKm: baseDistance * 1.0, durationMinutes: (baseDistance * 4.5).round(), co2Kg: 0, color: const Color(0xFF10B981)),
        ],
      ),
    ];
  }

  List<RouteOption> _generateWalkOptions(double baseDistance, Random random) {
    final walkableDistance = baseDistance > 5 ? 3 : baseDistance;

    return [
      RouteOption(
        id: 'walk_1',
        mode: TransportMode.walk,
        totalMinutes: (walkableDistance * 15).round(),
        totalDistanceKm: walkableDistance * 0.9,
        totalCo2Kg: 0,
        cost: 0,
        points: 250 + random.nextInt(50),
        isRecommended: true,
        tag: '탄소 제로',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: walkableDistance * 0.9, durationMinutes: (walkableDistance * 15).round(), co2Kg: 0, color: Colors.grey),
        ],
      ),
      RouteOption(
        id: 'walk_2',
        mode: TransportMode.walk,
        totalMinutes: (walkableDistance * 13).round(),
        totalDistanceKm: walkableDistance * 0.85,
        totalCo2Kg: 0,
        cost: 0,
        points: 230 + random.nextInt(40),
        tag: '최단 경로',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: walkableDistance * 0.85, durationMinutes: (walkableDistance * 13).round(), co2Kg: 0, color: Colors.grey),
        ],
      ),
      RouteOption(
        id: 'walk_3',
        mode: TransportMode.walk,
        totalMinutes: (walkableDistance * 18).round(),
        totalDistanceKm: walkableDistance * 1.1,
        totalCo2Kg: 0,
        cost: 0,
        points: 280 + random.nextInt(60),
        tag: '공원 경유',
        segments: [
          RouteSegmentInfo(type: 'walk', distanceKm: walkableDistance * 1.1, durationMinutes: (walkableDistance * 18).round(), co2Kg: 0, color: Colors.grey),
        ],
      ),
    ];
  }

  void _focusMapOnRoute() {
    if (widget.mapController != null && _originLatLng != null && _destLatLng != null) {
      // 출발지와 도착지를 포함하는 경계 계산
      final minLat = _originLatLng!.latitude < _destLatLng!.latitude
          ? _originLatLng!.latitude
          : _destLatLng!.latitude;
      final maxLat = _originLatLng!.latitude > _destLatLng!.latitude
          ? _originLatLng!.latitude
          : _destLatLng!.latitude;
      final minLng = _originLatLng!.longitude < _destLatLng!.longitude
          ? _originLatLng!.longitude
          : _destLatLng!.longitude;
      final maxLng = _originLatLng!.longitude > _destLatLng!.longitude
          ? _originLatLng!.longitude
          : _destLatLng!.longitude;

      // 약간의 패딩 추가
      final latPadding = (maxLat - minLat) * 0.15;
      final lngPadding = (maxLng - minLng) * 0.15;

      final bounds = LatLngBounds(
        LatLng(minLat - latPadding, minLng - lngPadding),
        LatLng(maxLat + latPadding, maxLng + lngPadding),
      );

      widget.mapController!.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: EdgeInsets.fromLTRB(50, 120, 50, MediaQuery.of(context).size.height * _sheetHeight + 30),
        ),
      );
    }
  }

  /// 경로 선택 시 지도에 폴리라인 표시
  void _notifyRouteSelected(RouteOption route) {
    if (widget.onRouteSelected == null || _originLatLng == null || _destLatLng == null) {
      return;
    }

    // 카카오 경로 결과에서 폴리라인 포인트 추출
    List<LatLng> points = [];

    if (route.kakaoResult != null && route.kakaoResult!.polylinePoints.isNotEmpty) {
      points = route.kakaoResult!.polylinePoints;
    } else {
      // 폴리라인이 없으면 출발지-도착지 직선 (Mock용)
      points = _generateMockRoutePoints(_originLatLng!, _destLatLng!);
    }

    widget.onRouteSelected!(points, _originLatLng!, _destLatLng!);
  }

  /// Mock 경로 포인트 생성 (곡선 효과)
  List<LatLng> _generateMockRoutePoints(LatLng origin, LatLng destination) {
    final points = <LatLng>[];
    const segments = 20;

    for (int i = 0; i <= segments; i++) {
      final t = i / segments;
      // 약간의 곡선 효과를 위한 베지어 곡선 시뮬레이션
      final midLat = (origin.latitude + destination.latitude) / 2 + 0.005 * sin(t * 3.14159);
      final midLng = (origin.longitude + destination.longitude) / 2 + 0.008 * sin(t * 3.14159 * 2);

      final lat = origin.latitude * (1 - t) * (1 - t) +
          2 * midLat * t * (1 - t) +
          destination.latitude * t * t;
      final lng = origin.longitude * (1 - t) * (1 - t) +
          2 * midLng * t * (1 - t) +
          destination.longitude * t * t;

      points.add(LatLng(lat, lng));
    }

    return points;
  }

  void _handleClose() {
    HapticService.light();
    _sheetController.reverse().then((_) {
      widget.onClose();
    });
  }

  void _selectMode(TransportMode mode) {
    if (_selectedMode == mode) return;

    HapticService.selection();
    _tabController.forward(from: 0);

    setState(() {
      _selectedMode = mode;
      _expandedRouteId = null;
      if (_routeOptions[mode]?.isNotEmpty == true) {
        _selectedRouteId = _routeOptions[mode]!.first.id;
      }
    });
  }

  void _selectRoute(String routeId) {
    HapticService.light();
    setState(() {
      _selectedRouteId = routeId;
    });
  }

  void _toggleRouteExpand(String routeId) {
    HapticService.selection();
    setState(() {
      if (_expandedRouteId == routeId) {
        _expandedRouteId = null;
        _sheetHeight = 0.52;
      } else {
        _expandedRouteId = routeId;
        _sheetHeight = 0.78;
      }
    });
  }

  void _startNavigation() {
    HapticService.medium();

    final selectedRoute = _routeOptions[_selectedMode]?.firstWhere(
      (r) => r.id == _selectedRouteId,
      orElse: () => _routeOptions[_selectedMode]!.first,
    );

    if (selectedRoute == null) return;

    final routeData = {
      'routeType': _selectedMode.name,
      'origin': widget.origin,
      'destination': widget.destination,
      'distanceKm': selectedRoute.totalDistanceKm,
      'durationMinutes': selectedRoute.totalMinutes,
      'co2Kg': selectedRoute.totalCo2Kg,
      'points': selectedRoute.points,
    };

    widget.onStartNavigation(_selectedMode.name, routeData);
  }

  void _onEditLocation(String type) {
    HapticService.light();
    widget.onEditLocation?.call(type);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return AnimatedBuilder(
      animation: _sheetAnimation,
      builder: (context, child) {
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Transform.translate(
            offset: Offset(0, (1 - _sheetAnimation.value) * screenHeight * 0.6),
            child: Opacity(
              opacity: _sheetAnimation.value.clamp(0.0, 1.0),
              child: GestureDetector(
                onVerticalDragUpdate: (details) {
                  setState(() {
                    _sheetHeight -= details.delta.dy / screenHeight;
                    _sheetHeight = _sheetHeight.clamp(_minHeight, _maxHeight);
                  });
                },
                onVerticalDragEnd: (details) {
                  if (_sheetHeight < _minHeight + 0.06) {
                    _handleClose();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  height: screenHeight * _sheetHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 30,
                        spreadRadius: 0,
                        offset: const Offset(0, -8),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        spreadRadius: 0,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                    child: Column(
                      children: [
                        _buildHeader(),
                        Expanded(
                          child: _isLoading
                              ? _buildLoadingState()
                              : _buildContent(bottomPadding),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
      child: Column(
        children: [
          // 드래그 핸들
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          // 출발지/도착지
          Row(
            children: [
              Expanded(child: _buildLocationChip(widget.origin, true)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _cardBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: Colors.grey[500],
                  ),
                ),
              ),
              Expanded(child: _buildLocationChip(widget.destination, false)),
              const SizedBox(width: 10),
              _buildCloseButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationChip(String text, bool isOrigin) {
    return GestureDetector(
      onTap: () => _onEditLocation(isOrigin ? 'origin' : 'destination'),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _cardBorder, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isOrigin
                      ? [_primaryGradientStart, _primaryGradientEnd]
                      : [const Color(0xFFEF4444), const Color(0xFFF87171)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (isOrigin ? _primaryGradientStart : const Color(0xFFEF4444)).withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.edit_outlined,
              size: 14,
              color: Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton() {
    return GestureDetector(
      onTap: _handleClose,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _cardBorder, width: 1),
        ),
        child: Icon(
          Icons.close_rounded,
          size: 18,
          color: Colors.grey[500],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _primaryGradientStart.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation(_primaryGradientStart),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '최적 경로를 찾고 있어요',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(double bottomPadding) {
    return FadeTransition(
      opacity: _contentAnimation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(_contentAnimation),
        child: Column(
          children: [
            _buildModeTabBar(),
            Expanded(child: _buildRouteList()),
            _buildStartButton(bottomPadding),
          ],
        ),
      ),
    );
  }

  Widget _buildModeTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildModeTab(TransportMode.transit, Icons.directions_subway_rounded, '대중교통'),
          _buildModeTab(TransportMode.car, Icons.directions_car_rounded, '자동차'),
          _buildModeTab(TransportMode.bike, Icons.pedal_bike_rounded, '자전거'),
          _buildModeTab(TransportMode.walk, Icons.directions_walk_rounded, '도보'),
        ],
      ),
    );
  }

  Widget _buildModeTab(TransportMode mode, IconData icon, String label) {
    final isSelected = _selectedMode == mode;
    final routes = _routeOptions[mode] ?? [];
    final hasEcoRoute = routes.any((r) => r.totalCo2Kg == 0);

    return Expanded(
      child: GestureDetector(
        onTap: () => _selectMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      icon,
                      color: isSelected ? _primaryGradientStart : Colors.grey[500],
                      size: 22,
                    ),
                  ),
                  if (hasEcoRoute)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF10B981), Color(0xFF34D399)],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF10B981).withValues(alpha: 0.4),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? _primaryGradientStart : Colors.grey[500],
                  letterSpacing: -0.2,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRouteList() {
    final routes = _routeOptions[_selectedMode] ?? [];

    if (routes.isEmpty) {
      return Center(
        child: Text(
          '이용 가능한 경로가 없습니다',
          style: TextStyle(color: Colors.grey[500]),
        ),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: ListView.builder(
        key: ValueKey(_selectedMode),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: routes.length,
        itemBuilder: (context, index) {
          final route = routes[index];
          final isSelected = route.id == _selectedRouteId;
          final isExpanded = route.id == _expandedRouteId;

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(milliseconds: 300 + (index * 80)),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 20 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: _buildRouteCard(route, isSelected, isExpanded),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildRouteCard(RouteOption route, bool isSelected, bool isExpanded) {
    return GestureDetector(
      onTap: () {
        HapticService.light();
        // 카드 클릭 시 선택 + 확장/축소 토글
        setState(() {
          _selectedRouteId = route.id;
          if (_expandedRouteId == route.id) {
            // 이미 확장된 카드 클릭 시 축소
            _expandedRouteId = null;
            _sheetHeight = 0.52;
          } else {
            // 새 카드 클릭 시 확장
            _expandedRouteId = route.id;
            _sheetHeight = 0.78;
          }
        });

        // 경로 선택 시 지도에 표시
        _notifyRouteSelected(route);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : _cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? route.co2Color.withValues(alpha: 0.5) : _cardBorder,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: route.co2Color.withValues(alpha: 0.15),
                    blurRadius: 20,
                    spreadRadius: 0,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // 노선 정보 요약 (대중교통일 때 상단에 표시)
                  if (route.mode == TransportMode.transit && route.segments.isNotEmpty)
                    _buildTransitLineSummary(route),

                  // 상단 행
                  Row(
                    children: [
                      if (route.tag != null) _buildTag(route),
                      if (route.tag != null) const SizedBox(width: 8),
                      // 교통 상황 배지 (자동차용)
                      if (route.mode == TransportMode.car && route.overallTraffic != null && route.overallTraffic != TrafficState.unknown)
                        _buildTrafficBadge(route.overallTraffic!),
                      if (route.mode == TransportMode.car && route.overallTraffic != null && route.overallTraffic != TrafficState.unknown)
                        const SizedBox(width: 8),
                      Text(
                        '${route.totalMinutes}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2937),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const Text(
                        '분',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const Spacer(),
                      _buildPointsBadge(route.points),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 구간 바
                  _buildSegmentBar(route),
                  const SizedBox(height: 10),

                  // 간략한 경로 요약 (대중교통일 때)
                  if (route.mode == TransportMode.transit && route.kakaoResult != null && route.kakaoResult!.transitLegs.isNotEmpty)
                    _buildQuickRouteSummary(route.kakaoResult!.transitLegs),

                  // 자동차 간략 요약
                  if (route.mode == TransportMode.car && route.kakaoResult != null && route.kakaoResult!.roadSections.isNotEmpty)
                    _buildQuickCarSummary(route.kakaoResult!.roadSections),

                  const SizedBox(height: 12),

                  // 하단 정보
                  Row(
                    children: [
                      _buildInfoPill(Icons.straighten_rounded, '${route.totalDistanceKm.toStringAsFixed(1)}km'),
                      const SizedBox(width: 8),
                      _buildInfoPill(
                        Icons.account_balance_wallet_outlined,
                        route.cost > 0 ? '${_formatCost(route.cost)}' : '무료',
                      ),
                      const SizedBox(width: 8),
                      _buildCo2Badge(route),
                      const Spacer(),
                      // 확장 상태 표시 아이콘
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 22,
                          color: isSelected ? const Color(0xFF6366F1) : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // 확장 상세 (상세 경로 안내로 통합)
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: _buildExpandedDetailUnified(route),
              crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 300),
              sizeCurve: Curves.easeOutCubic,
            ),
          ],
        ),
      ),
    );
  }

  String _formatCost(int cost) {
    if (cost >= 1000) {
      return '${(cost / 1000).toStringAsFixed(cost % 1000 == 0 ? 0 : 1)}천원';
    }
    return '${cost}원';
  }

  Widget _buildTag(RouteOption route) {
    final isEco = route.tag?.contains('탄소') ?? false;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: route.isRecommended
            ? LinearGradient(
                colors: isEco
                    ? [const Color(0xFF10B981), const Color(0xFF34D399)]
                    : [_primaryGradientStart, _primaryGradientEnd],
              )
            : null,
        color: route.isRecommended ? null : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(8),
        boxShadow: route.isRecommended
            ? [
                BoxShadow(
                  color: (isEco ? const Color(0xFF10B981) : _primaryGradientStart).withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        route.tag!,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: route.isRecommended ? Colors.white : const Color(0xFF6B7280),
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  /// 대중교통 노선 요약 (지도 앱 스타일)
  Widget _buildTransitLineSummary(RouteOption route) {
    // 도보 제외한 대중교통 세그먼트만 추출
    final transitSegs = route.segments.where((s) =>
        s.type == 'subway' || s.type == 'bus').toList();

    if (transitSegs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // 노선 배지들
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: transitSegs.map((seg) {
                final isSubway = seg.type == 'subway';
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: seg.color,
                    borderRadius: BorderRadius.circular(isSubway ? 4 : 12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSubway ? Icons.subway : Icons.directions_bus,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        seg.lineName ?? (isSubway ? '지하철' : '버스'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          // 환승 횟수
          if (transitSegs.length > 1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '환승 ${transitSegs.length - 1}회',
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 간략한 대중교통 경로 요약 (카드에 바로 표시)
  Widget _buildQuickRouteSummary(List<TransitLeg> legs) {
    // 도보 제외한 대중교통 구간만
    final transitLegs = legs.where((l) => l.mode != 'walk').toList();
    if (transitLegs.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          // 출발역/정류장
          if (legs.isNotEmpty && legs.first.mode == 'walk')
            _buildQuickStopChip(legs.first.endName, Icons.directions_walk, Colors.grey),
          if (legs.isNotEmpty && legs.first.mode == 'walk')
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFF9CA3AF)),
            ),
          // 대중교통 노선들
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: transitLegs.asMap().entries.expand((entry) {
                  final leg = entry.value;
                  final isLast = entry.key == transitLegs.length - 1;

                  Color lineColor;
                  try {
                    lineColor = leg.lineColor != null
                        ? Color(int.parse(leg.lineColor!.replaceAll('#', '0xFF')))
                        : (leg.mode == 'subway' ? const Color(0xFF00A84D) : const Color(0xFF0068B7));
                  } catch (_) {
                    lineColor = leg.mode == 'subway' ? const Color(0xFF00A84D) : const Color(0xFF0068B7);
                  }

                  return [
                    _buildQuickTransitChip(
                      leg.lineName ?? (leg.mode == 'subway' ? '지하철' : '버스'),
                      leg.startName,
                      lineColor,
                      leg.mode == 'subway',
                    ),
                    if (!isLast)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(Icons.arrow_forward_ios, size: 10, color: Color(0xFF9CA3AF)),
                      ),
                  ];
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStopChip(String name, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 2),
        Text(
          name.length > 6 ? '${name.substring(0, 6)}...' : name,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickTransitChip(String lineName, String stationName, Color color, bool isSubway) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(isSubway ? 3 : 8),
          ),
          child: Text(
            lineName,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          stationName.length > 5 ? '${stationName.substring(0, 5)}..' : stationName,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF374151),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  /// 간략한 자동차 경로 요약
  Widget _buildQuickCarSummary(List<RoadSection> sections) {
    if (sections.isEmpty) return const SizedBox.shrink();

    // 주요 도로 추출 (가장 긴 구간 2-3개)
    final sortedSections = List<RoadSection>.from(sections)
      ..sort((a, b) => b.distance.compareTo(a.distance));
    final mainRoads = sortedSections.take(3).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_car, size: 14, color: Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mainRoads.map((r) => r.name).where((n) => n.isNotEmpty).take(2).join(' → '),
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF374151),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// 교통 상황 배지
  Widget _buildTrafficBadge(TrafficState traffic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Color(traffic.colorValue).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Color(traffic.colorValue).withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Color(traffic.colorValue),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            traffic.koreanName,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Color(traffic.colorValue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsBadge(int points) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_rounded, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            '+$points',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentBar(RouteOption route) {
    final totalDistance = route.segments.fold<double>(0, (sum, s) => sum + s.distanceKm);

    return Container(
      height: 32,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFFF3F4F6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Row(
          children: route.segments.asMap().entries.map((entry) {
            final index = entry.key;
            final segment = entry.value;
            final widthRatio = segment.distanceKm / totalDistance;
            final isFirst = index == 0;
            final isLast = index == route.segments.length - 1;

            return Expanded(
              flex: (widthRatio * 100).round().clamp(8, 92),
              child: Container(
                margin: EdgeInsets.only(
                  left: isFirst ? 0 : 1.5,
                  right: isLast ? 0 : 1.5,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _getSegmentColor(segment),
                      _getSegmentColor(segment).withValues(alpha: 0.85),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.horizontal(
                    left: isFirst ? const Radius.circular(10) : Radius.zero,
                    right: isLast ? const Radius.circular(10) : Radius.zero,
                  ),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getSegmentIcon(segment.type),
                        size: 13,
                        color: Colors.white,
                      ),
                      if (segment.lineName != null && widthRatio > 0.18) ...[
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            segment.lineName!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Color _getSegmentColor(RouteSegmentInfo segment) {
    if (segment.co2Kg == 0) {
      return const Color(0xFF10B981);
    } else if (segment.co2Kg < 0.1) {
      return const Color(0xFF3B82F6);
    } else if (segment.co2Kg < 0.2) {
      return const Color(0xFFF59E0B);
    } else {
      return const Color(0xFFEF4444);
    }
  }

  IconData _getSegmentIcon(String type) {
    switch (type) {
      case 'walk': return Icons.directions_walk_rounded;
      case 'bike': return Icons.pedal_bike_rounded;
      case 'subway': return Icons.subway_rounded;
      case 'bus': return Icons.directions_bus_rounded;
      case 'car': return Icons.directions_car_rounded;
      default: return Icons.circle;
    }
  }

  Widget _buildInfoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF6B7280)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4B5563),
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCo2Badge(RouteOption route) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: route.co2Color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: route.co2Color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: route.co2Color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: route.co2Color.withValues(alpha: 0.4),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            route.totalCo2Kg > 0 ? '${route.totalCo2Kg.toStringAsFixed(2)}kg' : '0kg',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: route.co2Color,
              letterSpacing: -0.2,
            ),
          ),
          Text(
            ' CO₂',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: route.co2Color.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  /// 통합된 확장 상세 (기존 경로 상세 + 상세경로안내 통합)
  Widget _buildExpandedDetailUnified(RouteOption route) {
    // Mock NDVI 영향 구간
    final random = Random(route.id.hashCode);
    final affectedZones = NdviMockData.zones
        .where((z) => random.nextBool())
        .take(3)
        .toList();
    final impact = NdviMockData.calculateRouteImpact(affectedZones);
    final rawNdvi = impact['avgNdvi'] as double? ?? 0.2;
    final rawCo2Impact = impact['totalCo2Impact'] as double? ?? 5.0;
    final avgNdvi = rawNdvi.isNaN ? 0.2 : rawNdvi;
    final totalCo2Impact = rawCo2Impact.isNaN ? 5.0 : rawCo2Impact;
    final isPositive = totalCo2Impact < 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAFA),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),

          // 대중교통: 상세 경로 안내 (타임라인 스타일)
          if (route.mode == TransportMode.transit && route.kakaoResult != null && route.kakaoResult!.transitLegs.isNotEmpty)
            _buildTransitSummary(route.kakaoResult!.transitLegs),

          // 자동차: 교통 현황 + 주요 도로
          if (route.mode == TransportMode.car && route.kakaoResult != null && route.kakaoResult!.roadSections.isNotEmpty) ...[
            _buildTrafficSummary(route.kakaoResult!.roadSections),
          ],

          // CO2 범례
          const SizedBox(height: 16),
          _buildCo2Legend(),

          // 기후위성 영향 분석 섹션
          const SizedBox(height: 16),
          _buildClimateImpactSection(affectedZones, avgNdvi, totalCo2Impact, isPositive),
        ],
      ),
    );
  }

  Widget _buildExpandedDetail(RouteOption route) {
    // Mock NDVI 영향 구간 (2-3개 랜덤 선택)
    final random = Random(route.id.hashCode);
    final affectedZones = NdviMockData.zones
        .where((z) => random.nextBool())
        .take(3)
        .toList();
    final impact = NdviMockData.calculateRouteImpact(affectedZones);
    final rawNdvi = impact['avgNdvi'] as double? ?? 0.2;
    final rawCo2Impact = impact['totalCo2Impact'] as double? ?? 5.0;
    final avgNdvi = rawNdvi.isNaN ? 0.2 : rawNdvi;
    final totalCo2Impact = rawCo2Impact.isNaN ? 5.0 : rawCo2Impact;
    final isPositive = totalCo2Impact < 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAFA),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1, color: Color(0xFFE5E7EB)),
          const SizedBox(height: 16),
          const Text(
            '경로 상세',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F2937),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          ...route.segments.asMap().entries.map((entry) {
            final index = entry.key;
            final segment = entry.value;
            final isLast = index == route.segments.length - 1;

            return _buildSegmentDetail(segment, isLast);
          }),

          // 교통 현황 요약 (자동차용)
          if (route.mode == TransportMode.car && route.kakaoResult != null && route.kakaoResult!.roadSections.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildTrafficSummary(route.kakaoResult!.roadSections),
          ],

          // 대중교통 요약
          if (route.mode == TransportMode.transit && route.kakaoResult != null && route.kakaoResult!.transitLegs.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildTransitSummary(route.kakaoResult!.transitLegs),
          ],

          const SizedBox(height: 16),
          _buildCo2Legend(),

          // 기후위성 영향 분석 섹션
          const SizedBox(height: 16),
          _buildClimateImpactSection(affectedZones, avgNdvi, totalCo2Impact, isPositive),
        ],
      ),
    );
  }

  /// 교통 현황 요약 (자동차용)
  Widget _buildTrafficSummary(List<RoadSection> sections) {
    // 교통 상황별 거리 집계
    final trafficStats = <TrafficState, int>{};
    int totalDistance = 0;

    for (final section in sections) {
      totalDistance += section.distance;
      trafficStats[section.traffic] = (trafficStats[section.traffic] ?? 0) + section.distance;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.traffic,
                  size: 16,
                  color: Color(0xFF3B82F6),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '실시간 교통 현황',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 교통 상황 바
          Container(
            height: 12,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: const Color(0xFFF3F4F6),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Row(
                children: [TrafficState.normal, TrafficState.slow, TrafficState.delay, TrafficState.jam]
                    .where((state) => (trafficStats[state] ?? 0) > 0)
                    .map((state) {
                  final distance = trafficStats[state] ?? 0;
                  final ratio = distance / totalDistance;
                  return Expanded(
                    flex: (ratio * 100).round().clamp(5, 95),
                    child: Container(
                      color: Color(state.colorValue),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 범례
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [TrafficState.normal, TrafficState.slow, TrafficState.delay, TrafficState.jam]
                .where((state) => (trafficStats[state] ?? 0) > 0)
                .map((state) {
              final distance = trafficStats[state] ?? 0;
              final ratio = (distance / totalDistance * 100).round();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Color(state.colorValue),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${state.koreanName} $ratio%',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),

          // CO2 영향 설명
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: Color(0xFFD97706)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '정체/지체 구간 통과 시 CO₂ 배출량이 최대 80% 증가합니다',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.amber[800],
                      height: 1.3,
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

  /// 대중교통 요약
  /// 대중교통 상세 경로 (카카오맵/네이버지도 스타일)
  Widget _buildTransitSummary(List<TransitLeg> legs) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.route_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                '상세 경로 안내',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              // 환승 횟수 뱃지
              if (legs.where((l) => l.mode != 'walk').length > 1)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.swap_horiz, size: 14, color: Color(0xFFD97706)),
                      const SizedBox(width: 4),
                      Text(
                        '환승 ${legs.where((l) => l.mode != 'walk').length - 1}회',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // 단계별 경로 리스트
          ...legs.asMap().entries.expand((entry) {
            final index = entry.key;
            final leg = entry.value;
            final isFirst = index == 0;
            final isLast = index == legs.length - 1;

            return _buildTransitStep(leg, isFirst, isLast, index);
          }),
        ],
      ),
    );
  }

  /// 대중교통 한 단계 (도보/승차/하차)
  List<Widget> _buildTransitStep(TransitLeg leg, bool isFirst, bool isLast, int index) {
    final widgets = <Widget>[];
    final durationMin = (leg.duration / 60).round();

    // 노선 색상 파싱
    Color lineColor;
    try {
      lineColor = leg.lineColor != null
          ? Color(int.parse(leg.lineColor!.replaceAll('#', '0xFF')))
          : (leg.mode == 'subway' ? const Color(0xFF00A84D) : const Color(0xFF0068B7));
    } catch (_) {
      lineColor = leg.mode == 'subway' ? const Color(0xFF00A84D) : const Color(0xFF0068B7);
    }

    if (leg.mode == 'walk') {
      // 도보 구간
      widgets.add(_buildWalkStep(
        startName: leg.startName,
        endName: leg.endName,
        durationMin: durationMin,
        distanceM: leg.distance,
        isFirst: isFirst,
        isLast: isLast,
      ));
    } else {
      // 대중교통 승차
      widgets.add(_buildBoardingStep(
        mode: leg.mode,
        lineName: leg.lineName ?? (leg.mode == 'subway' ? '지하철' : '버스'),
        stationName: leg.startName,
        lineColor: lineColor,
      ));

      // 이동 중 (역/정류장 수)
      if (leg.stationCount > 0) {
        widgets.add(_buildRidingStep(
          mode: leg.mode,
          lineName: leg.lineName ?? '',
          stationCount: leg.stationCount,
          durationMin: durationMin,
          lineColor: lineColor,
        ));
      }

      // 대중교통 하차
      widgets.add(_buildAlightingStep(
        mode: leg.mode,
        stationName: leg.endName,
        lineColor: lineColor,
        isLast: isLast,
      ));
    }

    return widgets;
  }

  /// 도보 단계
  Widget _buildWalkStep({
    required String startName,
    required String endName,
    required int durationMin,
    required int distanceM,
    required bool isFirst,
    required bool isLast,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 타임라인 (아이콘 + 선)
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFD1D5DB), width: 2),
                  ),
                  child: const Icon(
                    Icons.directions_walk_rounded,
                    size: 18,
                    color: Color(0xFF6B7280),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 24,
                    color: const Color(0xFFE5E7EB),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 내용
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        isFirst ? '$startName에서' : '$startName 방면으로',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${durationMin > 0 ? durationMin : 1}분',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '도보 ${distanceM}m ${isLast ? "이동 후 도착" : "이동"}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 승차 단계
  Widget _buildBoardingStep({
    required String mode,
    required String lineName,
    required String stationName,
    required Color lineColor,
  }) {
    final isSubway = mode == 'subway';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 타임라인
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [lineColor, lineColor.withValues(alpha: 0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(isSubway ? 10 : 18),
                    boxShadow: [
                      BoxShadow(
                        color: lineColor.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    isSubway ? Icons.subway_rounded : Icons.directions_bus_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                Container(
                  width: 3,
                  height: 30,
                  decoration: BoxDecoration(
                    color: lineColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 내용
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // 노선 배지
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: lineColor,
                          borderRadius: BorderRadius.circular(isSubway ? 6 : 14),
                        ),
                        child: Text(
                          lineName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '승차',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: lineColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        stationName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 이동 중 단계
  Widget _buildRidingStep({
    required String mode,
    required String lineName,
    required int stationCount,
    required int durationMin,
    required Color lineColor,
  }) {
    final isSubway = mode == 'subway';
    final stationLabel = isSubway ? '정거장' : '정류장';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 타임라인 (점선)
          SizedBox(
            width: 40,
            child: Column(
              children: List.generate(3, (i) => Container(
                width: 3,
                height: 8,
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: lineColor.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              )),
            ),
          ),
          const SizedBox(width: 12),
          // 내용
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: lineColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: lineColor.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: lineColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$stationCount$stationLabel 이동',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: lineColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '약 ${durationMin > 0 ? durationMin : 1}분',
                    style: TextStyle(
                      fontSize: 12,
                      color: lineColor.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 하차 단계
  Widget _buildAlightingStep({
    required String mode,
    required String stationName,
    required Color lineColor,
    required bool isLast,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 타임라인
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: lineColor, width: 3),
                  ),
                  child: Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: lineColor,
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 20,
                    color: const Color(0xFFE5E7EB),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // 내용
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: lineColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    stationName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '하차',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClimateImpactSection(
    List<NdviZone> zones,
    double avgNdvi,
    double totalCo2Impact,
    bool isPositive,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.satellite_alt,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '기후위성 영향 분석',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F2937),
                  letterSpacing: -0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPositive ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'CO₂ ${isPositive ? "" : "+"}${totalCo2Impact.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPositive ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // NDVI 바
          Row(
            children: [
              Text(
                '평균 NDVI',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFF44336),
                        Color(0xFFFF9800),
                        Color(0xFFFFEB3B),
                        Color(0xFF8BC34A),
                        Color(0xFF4CAF50),
                      ],
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final safeNdvi = avgNdvi.isNaN ? 0.3 : avgNdvi.clamp(0.0, 0.7);
                      final leftPos = (safeNdvi / 0.7) * (constraints.maxWidth - 12);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: leftPos.clamp(0.0, constraints.maxWidth - 12),
                            top: -2,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: _getNdviColor(safeNdvi), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                (avgNdvi.isNaN ? 0.3 : avgNdvi).toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _getNdviColor(avgNdvi.isNaN ? 0.3 : avgNdvi),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 영향 구간들
          if (zones.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: zones.take(3).map((zone) {
                final zoneIsPositive = zone.co2ImpactPercent < 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Color(zone.colorValue).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Color(zone.colorValue).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Color(zone.colorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        zone.name,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${zoneIsPositive ? "" : "+"}${zone.co2ImpactPercent.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: zoneIsPositive ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],

          // 설명
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  isPositive ? Icons.eco : Icons.warning_amber_rounded,
                  size: 14,
                  color: isPositive ? AppColors.success : AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPositive
                        ? '녹지 구간 통과로 쾌적한 환경, CO₂ 감소 기대'
                        : '녹지 부족 구간 → 열섬·정체로 CO₂ ${totalCo2Impact.abs().toStringAsFixed(0)}% 추가 예상',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 데이터 출처
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.info_outline, size: 10, color: Colors.grey[400]),
              const SizedBox(width: 4),
              Text(
                '데이터: 경기기후위성 플랫폼 NDVI (간접 영향)',
                style: TextStyle(fontSize: 9, color: Colors.grey[400]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getNdviColor(double ndvi) {
    if (ndvi >= 0.5) return const Color(0xFF4CAF50);
    if (ndvi >= 0.3) return const Color(0xFF8BC34A);
    if (ndvi >= 0.15) return const Color(0xFFFFEB3B);
    if (ndvi >= 0.05) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  Widget _buildSegmentDetail(RouteSegmentInfo segment, bool isLast) {
    // 교통 상황이 있는 경우 색상 사용
    final segmentColor = segment.traffic != null
        ? Color(segment.traffic!.colorValue)
        : _getSegmentColor(segment);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      segmentColor,
                      segmentColor.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: segmentColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _getSegmentIcon(segment.type),
                  size: 16,
                  color: Colors.white,
                ),
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 28,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          segment.lineName ?? _getSegmentLabel(segment.type),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1F2937),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // 교통 상황 표시 (자동차용)
                      if (segment.traffic != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Color(segment.traffic!.colorValue).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            segment.traffic!.koreanName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(segment.traffic!.colorValue),
                            ),
                          ),
                        ),
                      // 정거장 수 표시 (대중교통용)
                      if (segment.stationCount != null && segment.stationCount! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '${segment.stationCount}정거장',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${segment.durationMinutes}분',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${segment.distanceKm.toStringAsFixed(1)}km',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: segmentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        segment.co2Kg > 0
                            ? '${segment.co2Kg.toStringAsFixed(2)}kg CO₂'
                            : '탄소 제로',
                        style: TextStyle(
                          fontSize: 12,
                          color: segmentColor,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getSegmentLabel(String type) {
    switch (type) {
      case 'walk': return '도보';
      case 'bike': return '자전거';
      case 'subway': return '지하철';
      case 'bus': return '버스';
      case 'car': return '자동차';
      default: return type;
    }
  }

  Widget _buildCo2Legend() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildLegendItem(const Color(0xFF10B981), '양호'),
          _buildLegendItem(const Color(0xFF3B82F6), '적음'),
          _buildLegendItem(const Color(0xFFF59E0B), '보통'),
          _buildLegendItem(const Color(0xFFEF4444), '많음'),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF6B7280),
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildStartButton(double bottomPadding) {
    final selectedRoute = _routeOptions[_selectedMode]?.firstWhere(
      (r) => r.id == _selectedRouteId,
      orElse: () => _routeOptions[_selectedMode]!.first,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 14 + bottomPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: _startNavigation,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_primaryGradientStart, _primaryGradientEnd],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _primaryGradientStart.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.navigation_rounded,
                size: 20,
                color: Colors.white,
              ),
              const SizedBox(width: 10),
              const Text(
                '안내 시작',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              if (selectedRoute != null) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${selectedRoute.totalMinutes}분',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
