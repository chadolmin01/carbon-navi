import 'dart:math';

import '../../core/constants/emission_factors.dart';
import '../../core/constants/point_rules.dart';
import '../../core/utils/co2_calculator.dart';
import '../models/route_segment.dart';

/// Mock 경로 서비스
///
/// 실제 API 없이 테스트용 Mock 데이터를 생성합니다.
/// 해커톤 MVP에서 사용합니다.

class MockRouteService {
  MockRouteService._();

  static final _random = Random();

  /// 두 지점 간 Mock 경로 비교 데이터 생성
  static MockRouteComparison generateRouteComparison({
    required String origin,
    required String destination,
    FuelType fuelType = FuelType.gasoline,
    VehicleSize vehicleSize = VehicleSize.medium,
  }) {
    // 랜덤 거리 생성 (5~30km)
    final baseDistance = 5.0 + _random.nextDouble() * 25.0;

    // 자동차 경로
    final carRoute = _generateCarRoute(
      origin: origin,
      destination: destination,
      baseDistance: baseDistance,
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );

    // 대중교통 경로 (약간 더 긴 거리)
    final transitRoute = _generateTransitRoute(
      origin: origin,
      destination: destination,
      baseDistance: baseDistance * (1.1 + _random.nextDouble() * 0.2),
    );

    // 포인트 계산
    final pointsResult = PointRules.calculateRoutePoints(
      carDistanceKm: carRoute.distanceKm,
      transitDistanceKm: transitRoute.distanceKm,
      carCO2Kg: carRoute.co2Kg,
      transitCO2Kg: transitRoute.co2Kg,
    );

    return MockRouteComparison(
      origin: origin,
      destination: destination,
      carRoute: carRoute,
      transitRoute: transitRoute,
      pointsResult: pointsResult,
    );
  }

  /// 자동차 경로 생성
  static MockCarRoute _generateCarRoute({
    required String origin,
    required String destination,
    required double baseDistance,
    required FuelType fuelType,
    required VehicleSize vehicleSize,
  }) {
    final distanceKm = baseDistance;
    // 평균 속도 30-50 km/h 기준 소요시간
    final durationMinutes = (distanceKm / (30 + _random.nextDouble() * 20) * 60).round();

    final co2Kg = CO2Calculator.calculateByDistance(
      distanceKm: distanceKm,
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );

    return MockCarRoute(
      origin: origin,
      destination: destination,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      co2Kg: co2Kg,
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );
  }

  /// 대중교통 경로 생성
  static MockTransitRoute _generateTransitRoute({
    required String origin,
    required String destination,
    required double baseDistance,
  }) {
    final segments = <TransitSegment>[];

    // 랜덤하게 1-3개 구간 생성
    final segmentCount = 1 + _random.nextInt(3);
    double remainingDistance = baseDistance;

    final transitTypes = [
      TransitType.subway,
      TransitType.cityBus,
      TransitType.expressBus,
    ];

    final lineNames = {
      TransitType.subway: ['1호선', '2호선', '3호선', '4호선', '5호선', '6호선', '7호선', '9호선'],
      TransitType.cityBus: ['146번', '360번', '472번', '540번', '753번'],
      TransitType.expressBus: ['9000번', '9100번', 'M5107번'],
    };

    for (int i = 0; i < segmentCount; i++) {
      final isLast = i == segmentCount - 1;
      final segmentDistance = isLast
          ? remainingDistance
          : remainingDistance * (0.3 + _random.nextDouble() * 0.4);

      final transitType = transitTypes[_random.nextInt(transitTypes.length)];
      final lines = lineNames[transitType] ?? ['노선'];
      final lineName = lines[_random.nextInt(lines.length)];
      final stops = (segmentDistance / 0.8).round().clamp(2, 15); // 대략 800m당 1정거장

      segments.add(TransitSegment(
        transitType: transitType,
        distanceKm: segmentDistance,
        lineName: lineName,
        stops: stops,
      ));

      remainingDistance -= segmentDistance;
    }

    final totalDistance = segments.fold<double>(0, (sum, s) => sum + s.distanceKm);
    final totalCO2 = CO2Calculator.calculateTransitEmission(segments);

    // 대중교통은 자동차보다 시간이 더 걸림 (1.2~1.5배)
    final averageSpeed = 20 + _random.nextDouble() * 10; // 20-30 km/h
    final durationMinutes = (totalDistance / averageSpeed * 60).round();

    return MockTransitRoute(
      origin: origin,
      destination: destination,
      distanceKm: totalDistance,
      durationMinutes: durationMinutes,
      co2Kg: totalCO2,
      segments: segments,
    );
  }

  /// 최근 이용 기록 Mock 데이터 생성
  static List<MockTripHistory> generateRecentTrips({int count = 5}) {
    final locations = [
      '서울역', '강남역', '홍대입구', '여의도', '잠실역',
      '판교역', '신촌역', '건대입구', '합정역', '종로3가',
    ];

    final trips = <MockTripHistory>[];

    for (int i = 0; i < count; i++) {
      final origin = locations[_random.nextInt(locations.length)];
      var destination = locations[_random.nextInt(locations.length)];
      while (destination == origin) {
        destination = locations[_random.nextInt(locations.length)];
      }

      final isTransit = _random.nextBool();
      final distanceKm = 5.0 + _random.nextDouble() * 20.0;

      double co2Kg;
      int points;

      if (isTransit) {
        // 대중교통
        co2Kg = (distanceKm * EmissionFactors.subwayPerPkm * 0.7 +
                 distanceKm * EmissionFactors.cityBusPerPkm * 0.3) / 1000;
        points = PointRules.calculateTransitPoints(
          distanceKm: distanceKm,
          co2SavedKg: (distanceKm * EmissionFactors.koreaAverageCarPerKm / 1000) - co2Kg,
        );
      } else {
        // 자동차
        co2Kg = CO2Calculator.calculateByDistanceDefault(distanceKm);
        points = PointRules.calculateCarPoints(
          distanceKm: distanceKm,
          ecoScore: 50 + _random.nextDouble() * 40,
        );
      }

      trips.add(MockTripHistory(
        origin: origin,
        destination: destination,
        isTransit: isTransit,
        distanceKm: distanceKm,
        co2Kg: co2Kg,
        points: points,
        timestamp: DateTime.now().subtract(Duration(days: i, hours: _random.nextInt(12))),
      ));
    }

    return trips;
  }

  /// 구간별 CO₂ 배출 분석 Mock 데이터 생성
  static CarRouteAnalysis generateSegmentAnalysis({
    required double totalDistanceKm,
    double segmentSizeKm = 1.0,
    bool isTransit = false,
  }) {
    final segments = <RouteSegment>[];
    double currentKm = 0;
    double totalCo2 = 0;

    // 구간별 배출 원인과 패턴 (대중교통은 훨씬 낮은 배출)
    final causes = isTransit
        ? [
            (EmissionCause.ecodriving, 15.0, 25.0, EmissionLevel.low),
            (EmissionCause.normal, 20.0, 35.0, EmissionLevel.low),
            (EmissionCause.congestion, 30.0, 45.0, EmissionLevel.medium),
          ]
        : [
            (EmissionCause.normal, 80.0, 100.0, EmissionLevel.low),
            (EmissionCause.congestion, 160.0, 200.0, EmissionLevel.high),
            (EmissionCause.uphill, 130.0, 160.0, EmissionLevel.medium),
            (EmissionCause.acceleration, 180.0, 220.0, EmissionLevel.high),
            (EmissionCause.ecodriving, 60.0, 80.0, EmissionLevel.low),
            (EmissionCause.idling, 140.0, 170.0, EmissionLevel.medium),
            (EmissionCause.downhill, 40.0, 60.0, EmissionLevel.low),
          ];

    int highCount = 0;
    int lowCount = 0;

    while (currentKm < totalDistanceKm) {
      final endKm = (currentKm + segmentSizeKm).clamp(0.0, totalDistanceKm);
      final segmentDistance = endKm - currentKm;

      // 랜덤 원인 선택 (정상 주행 확률 높게)
      final causeIndex = _random.nextDouble() < 0.5
          ? 0 // 50% 확률로 정상 주행
          : _random.nextInt(causes.length);

      final (cause, minCo2, maxCo2, level) = causes[causeIndex];

      // CO₂ 배출량 계산 (g/km)
      final co2PerKm = minCo2 + _random.nextDouble() * (maxCo2 - minCo2);
      final co2Grams = co2PerKm * segmentDistance;

      // VSP bin 계산 (1-14)
      final vspBin = _calculateVspBin(level);

      segments.add(RouteSegment(
        startKm: currentKm,
        endKm: endKm,
        co2Grams: co2Grams,
        co2PerKm: co2PerKm,
        cause: cause,
        vspBin: vspBin,
        level: level,
      ));

      totalCo2 += co2Grams;
      if (level == EmissionLevel.high) highCount++;
      if (level == EmissionLevel.low) lowCount++;

      currentKm = endKm;
    }

    return CarRouteAnalysis(
      segments: segments,
      totalCo2Grams: totalCo2,
      avgCo2PerKm: totalCo2 / totalDistanceKm,
      totalDistanceKm: totalDistanceKm,
      highEmissionSegments: highCount,
      lowEmissionSegments: lowCount,
    );
  }

  /// VSP bin 계산 (배출 수준에 따라)
  static int _calculateVspBin(EmissionLevel level) {
    switch (level) {
      case EmissionLevel.low:
        return 1 + _random.nextInt(4); // bin 1-4
      case EmissionLevel.medium:
        return 5 + _random.nextInt(5); // bin 5-9
      case EmissionLevel.high:
        return 10 + _random.nextInt(5); // bin 10-14
    }
  }

  /// 월별 포인트 통계 Mock 데이터
  static List<MockMonthlyStats> generateMonthlyStats({int months = 6}) {
    final stats = <MockMonthlyStats>[];

    for (int i = months - 1; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i * 30));
      final totalPoints = 500 + _random.nextInt(1000);
      final totalCO2Saved = 5.0 + _random.nextDouble() * 15.0;
      final transitCount = 5 + _random.nextInt(15);
      final carCount = 3 + _random.nextInt(10);

      stats.add(MockMonthlyStats(
        month: date,
        totalPoints: totalPoints,
        totalCO2SavedKg: totalCO2Saved,
        transitTripCount: transitCount,
        carTripCount: carCount,
      ));
    }

    return stats;
  }
}

/// Mock 경로 비교 결과
class MockRouteComparison {
  final String origin;
  final String destination;
  final MockCarRoute carRoute;
  final MockTransitRoute transitRoute;
  final RoutePointsResult pointsResult;

  const MockRouteComparison({
    required this.origin,
    required this.destination,
    required this.carRoute,
    required this.transitRoute,
    required this.pointsResult,
  });

  /// CO₂ 절감량 (kg)
  double get co2SavedKg => carRoute.co2Kg - transitRoute.co2Kg;

  /// CO₂ 절감률 (%)
  double get co2SavedPercent =>
      carRoute.co2Kg > 0 ? (co2SavedKg / carRoute.co2Kg) * 100 : 0;
}

/// Mock 자동차 경로
class MockCarRoute {
  final String origin;
  final String destination;
  final double distanceKm;
  final int durationMinutes;
  final double co2Kg;
  final FuelType fuelType;
  final VehicleSize vehicleSize;

  const MockCarRoute({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.durationMinutes,
    required this.co2Kg,
    required this.fuelType,
    required this.vehicleSize,
  });

  /// 포인트 계산
  int get points => PointRules.calculateCarPoints(distanceKm: distanceKm);
}

/// Mock 대중교통 경로
class MockTransitRoute {
  final String origin;
  final String destination;
  final double distanceKm;
  final int durationMinutes;
  final double co2Kg;
  final List<TransitSegment> segments;

  const MockTransitRoute({
    required this.origin,
    required this.destination,
    required this.distanceKm,
    required this.durationMinutes,
    required this.co2Kg,
    required this.segments,
  });

  /// 포인트 계산
  int get points => PointRules.calculateTransitPoints(distanceKm: distanceKm);
}

/// Mock 이용 기록
class MockTripHistory {
  final String origin;
  final String destination;
  final bool isTransit;
  final double distanceKm;
  final double co2Kg;
  final int points;
  final DateTime timestamp;

  const MockTripHistory({
    required this.origin,
    required this.destination,
    required this.isTransit,
    required this.distanceKm,
    required this.co2Kg,
    required this.points,
    required this.timestamp,
  });
}

/// Mock 월별 통계
class MockMonthlyStats {
  final DateTime month;
  final int totalPoints;
  final double totalCO2SavedKg;
  final int transitTripCount;
  final int carTripCount;

  const MockMonthlyStats({
    required this.month,
    required this.totalPoints,
    required this.totalCO2SavedKg,
    required this.transitTripCount,
    required this.carTripCount,
  });

  /// 총 이용 횟수
  int get totalTripCount => transitTripCount + carTripCount;

  /// 대중교통 비율 (%)
  double get transitRatio =>
      totalTripCount > 0 ? (transitTripCount / totalTripCount) * 100 : 0;
}
