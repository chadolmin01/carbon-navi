import '../constants/emission_factors.dart';
import 'vsp_calculator.dart';

/// CO₂ 배출량 계산기
///
/// 다양한 방식으로 CO₂ 배출량을 계산합니다:
/// 1. 거리 기반 간단 계산
/// 2. VSP 기반 정밀 계산
/// 3. 대중교통 배출량 계산
/// 4. 경로 비교 계산

class CO2Calculator {
  CO2Calculator._();

  // ============================================
  // 거리 기반 계산 (간단)
  // ============================================

  /// 거리 기반 CO₂ 배출량 계산 (kg)
  ///
  /// [distanceKm] 이동 거리 (km)
  /// [fuelType] 연료 타입
  /// [vehicleSize] 차량 크기
  static double calculateByDistance({
    required double distanceKm,
    required FuelType fuelType,
    required VehicleSize vehicleSize,
  }) {
    final emissionFactor = EmissionFactors.getEmissionFactor(
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );

    // g/km → kg로 변환
    return (distanceKm * emissionFactor) / 1000;
  }

  /// 한국 평균 차량 기준 CO₂ 배출량 (kg)
  static double calculateByDistanceDefault(double distanceKm) {
    return (distanceKm * EmissionFactors.koreaAverageCarPerKm) / 1000;
  }

  // ============================================
  // 대중교통 배출량 계산
  // ============================================

  /// 대중교통 CO₂ 배출량 계산 (kg)
  ///
  /// [segments] 구간별 (교통수단, 거리) 리스트
  static double calculateTransitEmission(List<TransitSegment> segments) {
    double totalCO2Grams = 0;

    for (final segment in segments) {
      final emissionFactor = EmissionFactors.getTransitEmissionFactor(
        segment.transitType,
      );
      totalCO2Grams += segment.distanceKm * emissionFactor;
    }

    return totalCO2Grams / 1000; // g → kg
  }

  /// 단일 대중교통 수단 CO₂ 배출량 (kg)
  static double calculateSingleTransit({
    required TransitType transitType,
    required double distanceKm,
  }) {
    final emissionFactor = EmissionFactors.getTransitEmissionFactor(transitType);
    return (distanceKm * emissionFactor) / 1000;
  }

  // ============================================
  // 경로 비교 계산
  // ============================================

  /// 자동차 vs 대중교통 CO₂ 비교
  static RouteComparisonResult compareRoutes({
    required double carDistanceKm,
    required List<TransitSegment> transitSegments,
    FuelType fuelType = FuelType.gasoline,
    VehicleSize vehicleSize = VehicleSize.medium,
  }) {
    final carCO2 = calculateByDistance(
      distanceKm: carDistanceKm,
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );

    final transitCO2 = calculateTransitEmission(transitSegments);

    final transitDistanceKm = transitSegments.fold<double>(
      0,
      (sum, segment) => sum + segment.distanceKm,
    );

    return RouteComparisonResult(
      carDistanceKm: carDistanceKm,
      carCO2Kg: carCO2,
      transitDistanceKm: transitDistanceKm,
      transitCO2Kg: transitCO2,
      transitSegments: transitSegments,
    );
  }

  // ============================================
  // VSP 기반 정밀 계산
  // ============================================

  /// 주행 데이터로부터 총 CO₂ 배출량 계산 (kg)
  ///
  /// [drivingData] 초 단위 주행 데이터 리스트
  static double calculateFromDrivingData(List<DrivingDataPoint> drivingData) {
    double totalCO2Grams = 0;

    for (int i = 1; i < drivingData.length; i++) {
      final current = drivingData[i];
      final previous = drivingData[i - 1];

      // 가속도 계산 (m/s²)
      final timeDelta = current.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
      if (timeDelta <= 0) continue;

      final speedDelta = VSPCalculator.kmhToMps(current.speedKmh) -
                         VSPCalculator.kmhToMps(previous.speedKmh);
      final acceleration = speedDelta / timeDelta;

      // VSP 기반 순간 배출량
      final emissionRate = VSPCalculator.calculateInstantEmission(
        speedKmh: current.speedKmh,
        accelerationMps2: acceleration,
        gradePercent: current.gradePercent,
      );

      // 시간(초) × 배출률(g/s) = 배출량(g)
      totalCO2Grams += emissionRate * timeDelta;
    }

    return totalCO2Grams / 1000; // g → kg
  }

  /// 주행 데이터로부터 에코 점수 계산 (0-100)
  static double calculateEcoScoreFromDrivingData(List<DrivingDataPoint> drivingData) {
    if (drivingData.length < 2) return 50.0;

    double totalScore = 0;
    int count = 0;

    for (int i = 1; i < drivingData.length; i++) {
      final current = drivingData[i];
      final previous = drivingData[i - 1];

      final timeDelta = current.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
      if (timeDelta <= 0) continue;

      final speedDelta = VSPCalculator.kmhToMps(current.speedKmh) -
                         VSPCalculator.kmhToMps(previous.speedKmh);
      final acceleration = speedDelta / timeDelta;

      final analysis = VSPAnalysisResult.calculate(
        speedKmh: current.speedKmh,
        accelerationMps2: acceleration,
        gradePercent: current.gradePercent,
      );

      totalScore += analysis.ecoScore;
      count++;
    }

    return count > 0 ? totalScore / count : 50.0;
  }

  // ============================================
  // 유틸리티
  // ============================================

  /// CO₂ 배출량을 나무 그루 수로 환산
  /// 나무 1그루가 연간 약 22kg CO₂ 흡수
  static double co2ToTrees(double co2Kg) {
    return co2Kg / 22.0;
  }

  /// CO₂ 배출량을 휘발유 리터로 환산
  static double co2ToGasolineLiters(double co2Kg) {
    return co2Kg / EmissionFactors.gasolineKgPerLiter;
  }

  /// 절감된 CO₂를 걸음 수로 환산 (대략적)
  /// 1km 도보 = 약 0.18kg CO₂ 절감 (자동차 대비)
  static double co2SavedToSteps(double co2SavedKg) {
    // 평균 보폭 0.7m, 1km = 약 1,400보
    return (co2SavedKg / 0.18) * 1400;
  }
}

/// 대중교통 구간 정보
class TransitSegment {
  final TransitType transitType;
  final double distanceKm;
  final String? lineName; // 예: "2호선", "146번"
  final int? stops; // 정거장 수

  const TransitSegment({
    required this.transitType,
    required this.distanceKm,
    this.lineName,
    this.stops,
  });

  /// CO₂ 배출량 (kg)
  double get co2Kg => CO2Calculator.calculateSingleTransit(
    transitType: transitType,
    distanceKm: distanceKm,
  );
}

/// 경로 비교 결과
class RouteComparisonResult {
  final double carDistanceKm;
  final double carCO2Kg;
  final double transitDistanceKm;
  final double transitCO2Kg;
  final List<TransitSegment> transitSegments;

  const RouteComparisonResult({
    required this.carDistanceKm,
    required this.carCO2Kg,
    required this.transitDistanceKm,
    required this.transitCO2Kg,
    required this.transitSegments,
  });

  /// CO₂ 절감량 (kg) - 양수면 대중교통이 더 적게 배출
  double get co2SavingKg => carCO2Kg - transitCO2Kg;

  /// CO₂ 절감률 (%)
  double get co2SavingPercent =>
      carCO2Kg > 0 ? (co2SavingKg / carCO2Kg) * 100 : 0;

  /// 대중교통이 더 친환경적인지
  bool get isTransitGreener => transitCO2Kg < carCO2Kg;

  /// 자동차 CO₂ (g/km)
  double get carCO2PerKm => carDistanceKm > 0
      ? (carCO2Kg * 1000) / carDistanceKm
      : 0;

  /// 대중교통 CO₂ (g/km)
  double get transitCO2PerKm => transitDistanceKm > 0
      ? (transitCO2Kg * 1000) / transitDistanceKm
      : 0;

  @override
  String toString() {
    return '''
경로 비교 결과:
- 자동차: ${carDistanceKm.toStringAsFixed(1)}km, ${carCO2Kg.toStringAsFixed(2)}kg CO₂
- 대중교통: ${transitDistanceKm.toStringAsFixed(1)}km, ${transitCO2Kg.toStringAsFixed(2)}kg CO₂
- 절감량: ${co2SavingKg.toStringAsFixed(2)}kg (${co2SavingPercent.toStringAsFixed(0)}%)
''';
  }
}

/// 주행 데이터 포인트
class DrivingDataPoint {
  final DateTime timestamp;
  final double speedKmh;
  final double gradePercent;
  final double? latitude;
  final double? longitude;

  const DrivingDataPoint({
    required this.timestamp,
    required this.speedKmh,
    this.gradePercent = 0.0,
    this.latitude,
    this.longitude,
  });
}
