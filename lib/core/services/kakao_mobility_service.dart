import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// 카카오 모빌리티 API 서비스
/// 자동차 길찾기, 대중교통, 도보 경로 탐색
class KakaoMobilityService {
  static const String _apiKey = '0955f8716a96694203dedd71bc2b3e93';

  static const String _baseUrl = 'https://apis-navi.kakaomobility.com/v1';
  static const String _localBaseUrl = 'https://dapi.kakao.com/v2/local';

  /// API 키 설정 여부 확인
  static bool get isConfigured => _apiKey.isNotEmpty;

  // ============ 자동차 경로 탐색 ============

  /// 자동차 경로 탐색 (카카오내비) - 단일 경로
  static Future<KakaoRouteResult> getCarRoute({
    required LatLng origin,
    required LatLng destination,
    List<LatLng>? waypoints,
    String priority = 'RECOMMEND',
  }) async {
    final routes = await getCarRoutes(
      origin: origin,
      destination: destination,
      waypoints: waypoints,
    );
    return routes.isNotEmpty ? routes.first : KakaoRouteResult.mock(
      origin: origin,
      destination: destination,
      transportType: TransportType.car,
    );
  }

  /// 자동차 경로 탐색 - 여러 경로 (최대 5개)
  /// priority 옵션: RECOMMEND, TIME, DISTANCE
  static Future<List<KakaoRouteResult>> getCarRoutes({
    required LatLng origin,
    required LatLng destination,
    List<LatLng>? waypoints,
  }) async {
    if (!isConfigured) {
      return _generateMockCarRoutes(origin, destination);
    }

    final results = <KakaoRouteResult>[];

    // 여러 우선순위로 경로 요청
    final priorities = ['RECOMMEND', 'TIME', 'DISTANCE'];

    for (final priority in priorities) {
      try {
        final url = '$_baseUrl/directions';

        final params = {
          'origin': '${origin.longitude},${origin.latitude}',
          'destination': '${destination.longitude},${destination.latitude}',
          'priority': priority,
          'alternatives': 'true', // 대안 경로 요청
        };

        if (waypoints != null && waypoints.isNotEmpty) {
          params['waypoints'] = waypoints
              .map((w) => '${w.longitude},${w.latitude}')
              .join('|');
        }

        final uri = Uri.parse(url).replace(queryParameters: params);
        final response = await http.get(
          uri,
          headers: {'Authorization': 'KakaoAK $_apiKey'},
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final routes = data['routes'] as List? ?? [];

          for (int i = 0; i < routes.length && results.length < 5; i++) {
            final routeData = {'routes': [routes[i]]};
            final result = KakaoRouteResult.fromCarJson(
              routeData,
              origin,
              destination,
              routeTag: _getRouteTag(priority, i),
            );

            // 중복 경로 제외 (거리와 시간이 비슷하면 중복)
            final isDuplicate = results.any((r) =>
                (r.distanceMeters - result.distanceMeters).abs() < 500 &&
                (r.durationSeconds - result.durationSeconds).abs() < 120);

            if (!isDuplicate) {
              results.add(result);
            }
          }
        }
      } catch (e) {
        print('[KakaoMobility] Car route ($priority) error: $e');
      }
    }

    // 결과가 없으면 Mock 데이터
    if (results.isEmpty) {
      return _generateMockCarRoutes(origin, destination);
    }

    // CO2 기준 정렬
    results.sort((a, b) => a.co2Emission.compareTo(b.co2Emission));

    return results.take(5).toList();
  }

  static String _getRouteTag(String priority, int index) {
    if (index == 0) {
      switch (priority) {
        case 'RECOMMEND':
          return '추천';
        case 'TIME':
          return '최단 시간';
        case 'DISTANCE':
          return '최단 거리';
      }
    }
    return '대안 ${index + 1}';
  }

  /// Mock 자동차 경로들 생성
  static List<KakaoRouteResult> _generateMockCarRoutes(LatLng origin, LatLng destination) {
    final distance = const Distance();
    final meters = distance.as(LengthUnit.Meter, origin, destination);

    return [
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.car,
        routeTag: '추천',
      ),
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.car,
        distanceMultiplier: 0.9,
        routeTag: '최단 거리',
      ),
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.car,
        speedMultiplier: 1.2,
        routeTag: '최단 시간',
      ),
      if (meters > 5000)
        KakaoRouteResult.mock(
          origin: origin,
          destination: destination,
          transportType: TransportType.car,
          distanceMultiplier: 1.1,
          routeTag: '고속도로',
        ),
      if (meters > 3000)
        KakaoRouteResult.mock(
          origin: origin,
          destination: destination,
          transportType: TransportType.car,
          speedMultiplier: 0.9,
          routeTag: '일반도로',
        ),
    ].take(5).toList();
  }

  // ============ 대중교통 경로 탐색 ============

  /// 대중교통 경로 탐색 - 단일 경로
  static Future<KakaoRouteResult> getTransitRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final routes = await getTransitRoutes(origin: origin, destination: destination);
    return routes.isNotEmpty ? routes.first : KakaoRouteResult.mock(
      origin: origin,
      destination: destination,
      transportType: TransportType.transit,
    );
  }

  /// 대중교통 경로 탐색 - 여러 경로 (최대 5개)
  static Future<List<KakaoRouteResult>> getTransitRoutes({
    required LatLng origin,
    required LatLng destination,
  }) async {
    // 카카오 대중교통 API는 별도 신청 필요 - Mock 데이터 반환
    return _generateMockTransitRoutes(origin, destination);
  }

  /// Mock 대중교통 경로들 생성
  static List<KakaoRouteResult> _generateMockTransitRoutes(LatLng origin, LatLng destination) {
    final distance = const Distance();
    final meters = distance.as(LengthUnit.Meter, origin, destination);

    return [
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.transit,
        routeTag: '최소 배출',
        transitType: 'subway_main', // 지하철 위주
      ),
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.transit,
        speedMultiplier: 1.1,
        routeTag: '최단 시간',
        transitType: 'express', // 급행
      ),
      KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.transit,
        routeTag: '환승 적음',
        transitType: 'bus_main', // 버스 위주
      ),
      if (meters > 5000)
        KakaoRouteResult.mock(
          origin: origin,
          destination: destination,
          transportType: TransportType.transit,
          distanceMultiplier: 0.95,
          routeTag: '지하철 직행',
          transitType: 'subway_direct',
        ),
      if (meters > 3000)
        KakaoRouteResult.mock(
          origin: origin,
          destination: destination,
          transportType: TransportType.transit,
          speedMultiplier: 0.9,
          routeTag: '버스 환승',
          transitType: 'bus_transfer',
        ),
    ].take(5).toList();
  }

  // ============ 도보 경로 탐색 ============

  /// 도보 경로 탐색
  static Future<KakaoRouteResult> getWalkingRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    // 카카오 도보 API
    // 직선 거리 기반 계산
    final distance = const Distance();
    final meters = distance.as(LengthUnit.Meter, origin, destination);

    // 도보 평균 속도: 4km/h = 66.67m/min
    final durationMinutes = (meters / 66.67).round();

    return KakaoRouteResult(
      origin: origin,
      destination: destination,
      transportType: TransportType.walking,
      distanceMeters: meters.round(),
      durationSeconds: durationMinutes * 60,
      routes: [
        RoutePoint(location: origin, instruction: '출발'),
        RoutePoint(location: destination, instruction: '도착'),
      ],
      polylinePoints: [origin, destination],
      co2Emission: 0, // 도보는 CO2 배출 없음
    );
  }

  // ============ 자전거 경로 탐색 ============

  /// 자전거 경로 탐색
  static Future<KakaoRouteResult> getBicycleRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final distance = const Distance();
    final meters = distance.as(LengthUnit.Meter, origin, destination);

    // 자전거 평균 속도: 15km/h = 250m/min
    final durationMinutes = (meters / 250).round();

    return KakaoRouteResult(
      origin: origin,
      destination: destination,
      transportType: TransportType.bicycle,
      distanceMeters: meters.round(),
      durationSeconds: durationMinutes * 60,
      routes: [
        RoutePoint(location: origin, instruction: '출발'),
        RoutePoint(location: destination, instruction: '도착'),
      ],
      polylinePoints: [origin, destination],
      co2Emission: 0, // 자전거도 CO2 배출 없음
    );
  }

  // ============ 주소 검색 ============

  /// 키워드로 장소 검색
  static Future<List<KakaoPlace>> searchPlaces(String query) async {
    if (!isConfigured || query.isEmpty) {
      return _getMockPlaces(query);
    }

    try {
      final url = '$_localBaseUrl/search/keyword.json';
      final params = {
        'query': query,
        'size': '10',
      };

      final uri = Uri.parse(url).replace(queryParameters: params);
      final response = await http.get(
        uri,
        headers: {'Authorization': 'KakaoAK $_apiKey'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final documents = data['documents'] as List? ?? [];
        return documents.map((d) => KakaoPlace.fromJson(d)).toList();
      }
    } catch (e) {
      print('[KakaoMobility] Search error: $e');
    }

    return _getMockPlaces(query);
  }

  /// Mock 장소 데이터
  static List<KakaoPlace> _getMockPlaces(String query) {
    return [
      KakaoPlace(
        id: '1',
        name: '$query 관련 장소 1',
        address: '경기도 수원시 영통구',
        roadAddress: '경기도 수원시 영통구 123',
        location: const LatLng(37.2636, 127.0286),
        category: '장소',
      ),
      KakaoPlace(
        id: '2',
        name: '$query 관련 장소 2',
        address: '서울특별시 강남구',
        roadAddress: '서울특별시 강남구 456',
        location: const LatLng(37.4979, 127.0276),
        category: '장소',
      ),
    ];
  }

  // ============ 모든 교통수단 경로 비교 ============

  /// 모든 교통수단 경로 한번에 조회 (여러 경로 포함)
  static Future<MultiRouteResult> getAllRoutes({
    required LatLng origin,
    required LatLng destination,
  }) async {
    // 병렬로 모든 경로 조회
    final results = await Future.wait([
      getCarRoutes(origin: origin, destination: destination),      // 자동차 여러 경로
      getTransitRoutes(origin: origin, destination: destination),  // 대중교통 여러 경로
      getWalkingRoute(origin: origin, destination: destination),
      getBicycleRoute(origin: origin, destination: destination),
    ]);

    final carRoutes = results[0] as List<KakaoRouteResult>;
    final transitRoutes = results[1] as List<KakaoRouteResult>;
    final walking = results[2] as KakaoRouteResult;
    final bicycle = results[3] as KakaoRouteResult;

    return MultiRouteResult(
      car: carRoutes.isNotEmpty ? carRoutes.first : KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.car,
      ),
      transit: transitRoutes.isNotEmpty ? transitRoutes.first : KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.transit,
      ),
      walking: walking,
      bicycle: bicycle,
      carRoutes: carRoutes,
      transitRoutes: transitRoutes,
    );
  }
}

/// 교통수단 타입
enum TransportType {
  car,      // 자동차
  transit,  // 대중교통
  walking,  // 도보
  bicycle,  // 자전거
}

extension TransportTypeExtension on TransportType {
  String get koreanName {
    switch (this) {
      case TransportType.car:
        return '자동차';
      case TransportType.transit:
        return '대중교통';
      case TransportType.walking:
        return '도보';
      case TransportType.bicycle:
        return '자전거';
    }
  }

  String get icon {
    switch (this) {
      case TransportType.car:
        return '🚗';
      case TransportType.transit:
        return '🚌';
      case TransportType.walking:
        return '🚶';
      case TransportType.bicycle:
        return '🚴';
    }
  }

  /// CO2 배출 계수 (g/km)
  double get co2PerKm {
    switch (this) {
      case TransportType.car:
        return 192.0; // 승용차 평균
      case TransportType.transit:
        return 50.0; // 버스/지하철 평균
      case TransportType.walking:
        return 0.0;
      case TransportType.bicycle:
        return 0.0;
    }
  }
}

/// 카카오 경로 탐색 결과
class KakaoRouteResult {
  final LatLng origin;
  final LatLng destination;
  final TransportType transportType;
  final int distanceMeters;
  final int durationSeconds;
  final List<RoutePoint> routes;
  final List<LatLng> polylinePoints;
  final double co2Emission; // gCO2
  final int? tollFare; // 통행료 (자동차)
  final int? taxiFare; // 택시비 예상 (자동차)
  final List<RoadSection> roadSections; // 도로 구간별 정보 (자동차)
  final List<TransitLeg> transitLegs; // 대중교통 구간 정보
  final TrafficState overallTraffic; // 전체 교통 상황
  final String? routeTag; // 경로 태그 (추천, 최단시간 등)

  KakaoRouteResult({
    required this.origin,
    required this.destination,
    required this.transportType,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.routes,
    required this.polylinePoints,
    required this.co2Emission,
    this.tollFare,
    this.taxiFare,
    this.roadSections = const [],
    this.transitLegs = const [],
    this.overallTraffic = TrafficState.unknown,
    this.routeTag,
  });

  /// 거리 (km)
  double get distanceKm {
    final km = distanceMeters / 1000;
    return km.isNaN || km.isInfinite ? 0.0 : km;
  }

  /// 소요 시간 (분)
  int get durationMinutes {
    final mins = (durationSeconds / 60).round();
    return mins.isNaN || mins.isInfinite ? 0 : mins;
  }

  /// 소요 시간 포맷
  String get durationFormatted {
    final hours = durationSeconds ~/ 3600;
    final minutes = (durationSeconds % 3600) ~/ 60;
    if (hours > 0) {
      return '$hours시간 $minutes분';
    }
    return '$minutes분';
  }

  /// 거리 포맷
  String get distanceFormatted {
    if (distanceMeters < 1000) {
      return '${distanceMeters}m';
    }
    return '${distanceKm.toStringAsFixed(1)}km';
  }

  /// CO2 배출량 포맷
  String get co2Formatted {
    if (co2Emission < 1000) {
      return '${co2Emission.toStringAsFixed(0)}g';
    }
    return '${(co2Emission / 1000).toStringAsFixed(1)}kg';
  }

  /// 자동차 API 응답에서 파싱
  factory KakaoRouteResult.fromCarJson(
    Map<String, dynamic> json,
    LatLng origin,
    LatLng destination, {
    String? routeTag,
  }) {
    final routes = json['routes'] as List? ?? [];
    if (routes.isEmpty) {
      return KakaoRouteResult.mock(
        origin: origin,
        destination: destination,
        transportType: TransportType.car,
        routeTag: routeTag,
      );
    }

    final route = routes.first;
    final summary = route['summary'] ?? {};
    final sections = route['sections'] as List? ?? [];

    // 폴리라인 추출 및 도로 구간 파싱
    final polylinePoints = <LatLng>[];
    final routePoints = <RoutePoint>[];
    final roadSections = <RoadSection>[];

    // 교통 상황 집계용
    int totalDistance = 0;
    Map<TrafficState, int> trafficDistances = {
      for (var state in TrafficState.values) state: 0
    };

    for (final section in sections) {
      final roads = section['roads'] as List? ?? [];
      for (final road in roads) {
        final vertexes = road['vertexes'] as List? ?? [];
        final sectionPoints = <LatLng>[];

        for (int i = 0; i < vertexes.length; i += 2) {
          if (i + 1 < vertexes.length) {
            final point = LatLng(
              (vertexes[i + 1] as num).toDouble(),
              (vertexes[i] as num).toDouble(),
            );
            polylinePoints.add(point);
            sectionPoints.add(point);
          }
        }

        // 도로 구간 정보 추출
        final roadSection = RoadSection.fromJson(road);
        if (sectionPoints.isNotEmpty) {
          roadSections.add(RoadSection(
            name: roadSection.name,
            distance: roadSection.distance,
            duration: roadSection.duration,
            traffic: roadSection.traffic,
            speed: roadSection.speed,
            points: sectionPoints,
          ));

          // 교통 상황 집계
          totalDistance += roadSection.distance;
          trafficDistances[roadSection.traffic] =
              (trafficDistances[roadSection.traffic] ?? 0) + roadSection.distance;
        }
      }

      // 안내 지점
      final guides = section['guides'] as List? ?? [];
      for (final guide in guides) {
        routePoints.add(RoutePoint(
          location: LatLng(
            (guide['y'] as num).toDouble(),
            (guide['x'] as num).toDouble(),
          ),
          instruction: guide['guidance'] ?? '',
          distance: guide['distance'],
          duration: guide['duration'],
        ));
      }
    }

    // 전체 교통 상황 판단 (가장 많은 비중 차지하는 상태)
    TrafficState overallTraffic = TrafficState.unknown;
    if (totalDistance > 0) {
      int maxDistance = 0;
      trafficDistances.forEach((state, dist) {
        if (dist > maxDistance && state != TrafficState.unknown) {
          maxDistance = dist;
          overallTraffic = state;
        }
      });
    }

    final distanceMeters = (summary['distance'] as num?)?.toInt() ?? 0;

    // 교통 상황 반영한 CO2 계산
    double co2 = 0;
    if (roadSections.isNotEmpty) {
      co2 = roadSections.fold(0.0, (sum, section) => sum + section.co2Emission);
    } else {
      co2 = (distanceMeters / 1000) * TransportType.car.co2PerKm;
    }

    return KakaoRouteResult(
      origin: origin,
      destination: destination,
      transportType: TransportType.car,
      distanceMeters: distanceMeters,
      durationSeconds: (summary['duration'] as num?)?.toInt() ?? 0,
      routes: routePoints,
      polylinePoints: polylinePoints.isNotEmpty ? polylinePoints : [origin, destination],
      co2Emission: co2,
      tollFare: (summary['fare']?['toll'] as num?)?.toInt(),
      taxiFare: (summary['fare']?['taxi'] as num?)?.toInt(),
      roadSections: roadSections,
      overallTraffic: overallTraffic,
      routeTag: routeTag,
    );
  }

  /// Mock 데이터 생성
  factory KakaoRouteResult.mock({
    required LatLng origin,
    required LatLng destination,
    required TransportType transportType,
    double distanceMultiplier = 1.0,
    double speedMultiplier = 1.0,
    String? routeTag,
    String? transitType,
  }) {
    final distance = const Distance();
    final baseMeter = distance.as(LengthUnit.Meter, origin, destination);
    final meters = baseMeter * distanceMultiplier;

    // 교통수단별 예상 속도 (m/s)
    double baseSpeedMs;
    switch (transportType) {
      case TransportType.car:
        baseSpeedMs = 10.0; // ~36km/h (시내 평균)
        break;
      case TransportType.transit:
        baseSpeedMs = 7.0; // ~25km/h (대기시간 포함)
        break;
      case TransportType.walking:
        baseSpeedMs = 1.1; // ~4km/h
        break;
      case TransportType.bicycle:
        baseSpeedMs = 4.2; // ~15km/h
        break;
    }

    final speedMs = baseSpeedMs * speedMultiplier;
    final durationSeconds = (meters / speedMs).round();

    // 중간 경로 포인트 생성 (직선 보간)
    final polylinePoints = <LatLng>[];
    const steps = 10;
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      polylinePoints.add(LatLng(
        origin.latitude + (destination.latitude - origin.latitude) * t,
        origin.longitude + (destination.longitude - origin.longitude) * t,
      ));
    }

    // Mock 도로 구간 생성 (자동차용)
    final roadSections = <RoadSection>[];
    TrafficState overallTraffic = TrafficState.unknown;

    if (transportType == TransportType.car) {
      // 랜덤하게 교통 상황 배분
      final trafficStates = [
        TrafficState.normal,
        TrafficState.slow,
        TrafficState.normal,
        TrafficState.delay,
        TrafficState.normal,
      ];

      final distanceKm = meters / 1000;
      final sectionCount = (distanceKm / 2).clamp(2, 5).round(); // 2km당 1구간

      for (int i = 0; i < sectionCount; i++) {
        final sectionDistance = (meters / sectionCount).round();
        final traffic = trafficStates[i % trafficStates.length];
        final sectionDuration = (sectionDistance / (speedMs * (1 / traffic.co2Multiplier))).round();

        roadSections.add(RoadSection(
          name: _getMockRoadName(i),
          distance: sectionDistance,
          duration: sectionDuration,
          traffic: traffic,
          speed: (sectionDistance / sectionDuration) * 3.6, // m/s -> km/h
          points: polylinePoints.sublist(
            (i * polylinePoints.length / sectionCount).round(),
            ((i + 1) * polylinePoints.length / sectionCount).round(),
          ),
        ));
      }

      // 전체 교통 상황
      overallTraffic = roadSections.isNotEmpty
          ? roadSections.first.traffic
          : TrafficState.normal;
    }

    // Mock 대중교통 구간 생성
    final transitLegs = transportType == TransportType.transit
        ? TransitLeg.generateMockLegs(origin, destination, meters / 1000, transitType: transitType)
        : <TransitLeg>[];

    // CO2 계산 (교통 상황 반영)
    double co2;
    if (transportType == TransportType.car && roadSections.isNotEmpty) {
      co2 = roadSections.fold(0.0, (sum, section) => sum + section.co2Emission);
    } else if (transportType == TransportType.transit && transitLegs.isNotEmpty) {
      co2 = transitLegs.fold(0.0, (sum, leg) => sum + leg.co2Emission);
    } else {
      co2 = (meters / 1000) * transportType.co2PerKm;
    }

    return KakaoRouteResult(
      origin: origin,
      destination: destination,
      transportType: transportType,
      distanceMeters: meters.round(),
      durationSeconds: durationSeconds,
      routes: [
        RoutePoint(location: origin, instruction: '출발'),
        RoutePoint(location: destination, instruction: '도착'),
      ],
      polylinePoints: polylinePoints,
      co2Emission: co2,
      tollFare: transportType == TransportType.car ? 0 : null,
      taxiFare: transportType == TransportType.car ? (meters * 1.2).round() : null,
      roadSections: roadSections,
      transitLegs: transitLegs,
      overallTraffic: overallTraffic,
      routeTag: routeTag,
    );
  }

  /// Mock 도로명 생성
  static String _getMockRoadName(int index) {
    final roadNames = [
      '영동대로',
      '테헤란로',
      '강남대로',
      '경부고속도로',
      '올림픽대로',
      '수서로',
      '분당수서로',
      '성남대로',
    ];
    return roadNames[index % roadNames.length];
  }
}

/// 경로 포인트 (안내 지점)
class RoutePoint {
  final LatLng location;
  final String instruction;
  final int? distance;
  final int? duration;

  RoutePoint({
    required this.location,
    required this.instruction,
    this.distance,
    this.duration,
  });
}

/// 교통 혼잡도
enum TrafficState {
  unknown,  // 정보 없음
  jam,      // 정체
  delay,    // 지체
  slow,     // 서행
  normal,   // 원활
}

extension TrafficStateExtension on TrafficState {
  String get koreanName {
    switch (this) {
      case TrafficState.unknown: return '정보없음';
      case TrafficState.jam: return '정체';
      case TrafficState.delay: return '지체';
      case TrafficState.slow: return '서행';
      case TrafficState.normal: return '원활';
    }
  }

  int get colorValue {
    switch (this) {
      case TrafficState.unknown: return 0xFF9E9E9E;
      case TrafficState.jam: return 0xFFE53935;
      case TrafficState.delay: return 0xFFFF9800;
      case TrafficState.slow: return 0xFFFFC107;
      case TrafficState.normal: return 0xFF4CAF50;
    }
  }

  /// CO2 증가율 (혼잡도에 따른 배출량 증가)
  double get co2Multiplier {
    switch (this) {
      case TrafficState.unknown: return 1.0;
      case TrafficState.jam: return 1.8;      // 정체 시 80% 증가
      case TrafficState.delay: return 1.4;    // 지체 시 40% 증가
      case TrafficState.slow: return 1.2;     // 서행 시 20% 증가
      case TrafficState.normal: return 1.0;   // 원활 시 기본
    }
  }
}

/// 도로 구간 정보
class RoadSection {
  final String name;          // 도로명
  final int distance;         // 거리 (m)
  final int duration;         // 소요시간 (초)
  final TrafficState traffic; // 교통 상황
  final double speed;         // 평균 속도 (km/h)
  final List<LatLng> points;  // 구간 폴리라인

  RoadSection({
    required this.name,
    required this.distance,
    required this.duration,
    required this.traffic,
    required this.speed,
    required this.points,
  });

  /// 예상 CO2 배출량 (g)
  double get co2Emission {
    return (distance / 1000) * TransportType.car.co2PerKm * traffic.co2Multiplier;
  }

  factory RoadSection.fromJson(Map<String, dynamic> json) {
    final vertexes = json['vertexes'] as List? ?? [];
    final points = <LatLng>[];
    for (int i = 0; i < vertexes.length; i += 2) {
      if (i + 1 < vertexes.length) {
        points.add(LatLng(
          (vertexes[i + 1] as num).toDouble(),
          (vertexes[i] as num).toDouble(),
        ));
      }
    }

    // 교통 상황 파싱 (카카오 API: 0=정보없음, 1=정체, 2=지체, 3=서행, 4=원활)
    final trafficState = json['traffic_state'] as int? ?? 0;
    final traffic = _parseTrafficState(trafficState);

    return RoadSection(
      name: json['name'] ?? '',
      distance: (json['distance'] as num?)?.toInt() ?? 0,
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      traffic: traffic,
      speed: (json['traffic_speed'] as num?)?.toDouble() ?? 0,
      points: points,
    );
  }

  static TrafficState _parseTrafficState(int state) {
    switch (state) {
      case 1: return TrafficState.jam;
      case 2: return TrafficState.delay;
      case 3: return TrafficState.slow;
      case 4: return TrafficState.normal;
      default: return TrafficState.unknown;
    }
  }
}

/// 대중교통 구간 정보
class TransitLeg {
  final String mode;          // subway, bus, walk
  final String? lineName;     // 노선명 (2호선, 143번 등)
  final String? lineColor;    // 노선 색상
  final String startName;     // 출발 정류장/역
  final String endName;       // 도착 정류장/역
  final int distance;         // 거리 (m)
  final int duration;         // 소요시간 (초)
  final int stationCount;     // 정거장 수
  final List<LatLng> points;  // 구간 폴리라인

  TransitLeg({
    required this.mode,
    this.lineName,
    this.lineColor,
    required this.startName,
    required this.endName,
    required this.distance,
    required this.duration,
    required this.stationCount,
    required this.points,
  });

  /// 모드 아이콘
  String get modeIcon {
    switch (mode) {
      case 'subway': return '🚇';
      case 'bus': return '🚌';
      case 'walk': return '🚶';
      default: return '🚃';
    }
  }

  /// 모드 한글명
  String get modeKorean {
    switch (mode) {
      case 'subway': return '지하철';
      case 'bus': return '버스';
      case 'walk': return '도보';
      default: return '이동';
    }
  }

  /// CO2 배출량 (g)
  double get co2Emission {
    switch (mode) {
      case 'subway': return (distance / 1000) * 20; // 지하철 20g/km
      case 'bus': return (distance / 1000) * 80;    // 버스 80g/km
      case 'walk': return 0;
      default: return (distance / 1000) * 50;
    }
  }

  /// Mock 대중교통 구간 생성
  static List<TransitLeg> generateMockLegs(
    LatLng origin,
    LatLng destination,
    double distanceKm, {
    String? transitType,
  }) {
    final legs = <TransitLeg>[];

    // 타입에 따른 노선 정보
    final subwayLines = _getSubwayLines(transitType);
    final busLines = _getBusLines(transitType);

    // 도보 출발
    legs.add(TransitLeg(
      mode: 'walk',
      startName: '현재 위치',
      endName: subwayLines.isNotEmpty ? '${subwayLines.first['name']}역' : '정류장',
      distance: 300,
      duration: 240,
      stationCount: 0,
      points: [origin],
    ));

    // 지하철 (지하철 위주일 때)
    if (subwayLines.isNotEmpty && (transitType?.contains('subway') == true || distanceKm > 3)) {
      for (int i = 0; i < subwayLines.length; i++) {
        final line = subwayLines[i];
        legs.add(TransitLeg(
          mode: 'subway',
          lineName: line['line'] as String,
          lineColor: line['color'] as String,
          startName: '${line['name']}역',
          endName: i < subwayLines.length - 1 ? '${subwayLines[i + 1]['name']}역' : '환승역',
          distance: (distanceKm * 600 / subwayLines.length).round(),
          duration: (distanceKm * 2 * 60 / subwayLines.length).round(),
          stationCount: (distanceKm / 1.5 / subwayLines.length).round().clamp(1, 15),
          points: [],
        ));
      }
    }

    // 버스 (버스 위주일 때)
    if (busLines.isNotEmpty && (transitType?.contains('bus') == true || distanceKm <= 5)) {
      for (final line in busLines) {
        legs.add(TransitLeg(
          mode: 'bus',
          lineName: line['line'] as String,
          lineColor: line['color'] as String,
          startName: legs.isNotEmpty ? legs.last.endName : '정류장',
          endName: '${line['name']}',
          distance: (distanceKm * 300).round(),
          duration: (distanceKm * 1.5 * 60).round(),
          stationCount: (distanceKm / 0.8).round().clamp(1, 20),
          points: [],
        ));
      }
    }

    // 도보 도착
    legs.add(TransitLeg(
      mode: 'walk',
      startName: legs.isNotEmpty ? legs.last.endName : '정류장',
      endName: '목적지',
      distance: 200,
      duration: 180,
      stationCount: 0,
      points: [destination],
    ));

    return legs;
  }

  static List<Map<String, String>> _getSubwayLines(String? transitType) {
    switch (transitType) {
      case 'subway_main':
        return [
          {'line': '2호선', 'color': '#00A84D', 'name': '강남'},
        ];
      case 'subway_direct':
        return [
          {'line': '신분당선', 'color': '#D4003B', 'name': '판교'},
        ];
      case 'express':
        return [
          {'line': '9호선 급행', 'color': '#BDB092', 'name': '신논현'},
        ];
      default:
        return [
          {'line': '2호선', 'color': '#00A84D', 'name': '강남'},
        ];
    }
  }

  static List<Map<String, String>> _getBusLines(String? transitType) {
    switch (transitType) {
      case 'bus_main':
        return [
          {'line': '360', 'color': '#33CC99', 'name': '도착 정류장'},
        ];
      case 'bus_transfer':
        return [
          {'line': '143', 'color': '#0068B7', 'name': '환승 정류장'},
          {'line': '470', 'color': '#33CC99', 'name': '도착 정류장'},
        ];
      case 'express':
        return [
          {'line': 'M7106', 'color': '#B62367', 'name': '광역버스 정류장'},
        ];
      default:
        return [
          {'line': '143', 'color': '#0068B7', 'name': '도착 정류장'},
        ];
    }
  }
}

/// 복수 경로 결과 (모든 교통수단)
class MultiRouteResult {
  final KakaoRouteResult car;
  final KakaoRouteResult transit;
  final KakaoRouteResult walking;
  final KakaoRouteResult bicycle;
  final List<KakaoRouteResult> carRoutes;       // 자동차 여러 경로
  final List<KakaoRouteResult> transitRoutes;   // 대중교통 여러 경로

  MultiRouteResult({
    required this.car,
    required this.transit,
    required this.walking,
    required this.bicycle,
    this.carRoutes = const [],
    this.transitRoutes = const [],
  });

  /// 가장 빠른 경로
  KakaoRouteResult get fastest {
    final all = [car, transit, walking, bicycle];
    all.sort((a, b) => a.durationSeconds.compareTo(b.durationSeconds));
    return all.first;
  }

  /// 가장 친환경적인 경로
  KakaoRouteResult get greenest {
    final all = [car, transit, walking, bicycle];
    all.sort((a, b) => a.co2Emission.compareTo(b.co2Emission));
    return all.first;
  }

  /// CO2 절감량 (자동차 대비)
  double co2SavingsFor(TransportType type) {
    final carCo2 = car.co2Emission;
    switch (type) {
      case TransportType.car:
        return 0;
      case TransportType.transit:
        return carCo2 - transit.co2Emission;
      case TransportType.walking:
        return carCo2 - walking.co2Emission;
      case TransportType.bicycle:
        return carCo2 - bicycle.co2Emission;
    }
  }

  /// 모든 경로 리스트
  List<KakaoRouteResult> get all => [car, transit, walking, bicycle];
}

/// 카카오 장소 검색 결과
class KakaoPlace {
  final String id;
  final String name;
  final String address;
  final String roadAddress;
  final LatLng location;
  final String category;
  final String? phone;

  KakaoPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.roadAddress,
    required this.location,
    required this.category,
    this.phone,
  });

  factory KakaoPlace.fromJson(Map<String, dynamic> json) {
    return KakaoPlace(
      id: json['id'] ?? '',
      name: json['place_name'] ?? '',
      address: json['address_name'] ?? '',
      roadAddress: json['road_address_name'] ?? '',
      location: LatLng(
        double.tryParse(json['y'] ?? '0') ?? 0,
        double.tryParse(json['x'] ?? '0') ?? 0,
      ),
      category: json['category_group_name'] ?? '',
      phone: json['phone'],
    );
  }
}
