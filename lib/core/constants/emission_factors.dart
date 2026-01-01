/// CO₂ 배출 계수 상수
///
/// 출처:
/// - UK BEIS 2024 (영국 환경부)
/// - 한국 환경부 교통수단별 배출계수
/// - EPA MOVES 모델

class EmissionFactors {
  EmissionFactors._();

  // ============================================
  // 연료별 CO₂ 배출 계수 (kg CO₂/L)
  // ============================================

  /// 가솔린 (휘발유) - 2.31 kg CO₂/L
  static const double gasolineKgPerLiter = 2.31;

  /// 디젤 (경유) - 2.68 kg CO₂/L
  static const double dieselKgPerLiter = 2.68;

  /// LPG - 1.51 kg CO₂/L
  static const double lpgKgPerLiter = 1.51;

  /// CNG (압축천연가스) - 2.75 kg CO₂/kg
  static const double cngKgPerKg = 2.75;

  // ============================================
  // 전기차 배출 계수
  // ============================================

  /// 한국 전력 그리드 탄소 집약도 (kg CO₂/kWh) - 2024년 기준
  static const double koreaGridIntensity = 0.459;

  /// 전기차 평균 에너지 소비 (kWh/km)
  static const double evEnergyPerKm = 0.15;

  /// 전기차 CO₂ 배출 (kg/km) = 0.459 * 0.15 = 0.069
  static const double evCO2PerKm = 0.069;

  // ============================================
  // 차량 타입별 평균 CO₂ 배출 (g/km)
  // ============================================

  /// 소형차 (가솔린) - 120 g/km
  static const double smallCarGasoline = 120.0;

  /// 중형차 (가솔린) - 150 g/km
  static const double mediumCarGasoline = 150.0;

  /// 대형차/SUV (가솔린) - 200 g/km
  static const double largeCarGasoline = 200.0;

  /// 소형차 (디젤) - 110 g/km
  static const double smallCarDiesel = 110.0;

  /// 중형차 (디젤) - 140 g/km
  static const double mediumCarDiesel = 140.0;

  /// 대형차/SUV (디젤) - 180 g/km
  static const double largeCarDiesel = 180.0;

  /// 하이브리드 - 90 g/km
  static const double hybridCar = 90.0;

  /// 플러그인 하이브리드 - 50 g/km
  static const double pluginHybrid = 50.0;

  /// 전기차 - 69 g/km (한국 그리드 기준)
  static const double electricCar = 69.0;

  // ============================================
  // 대중교통 배출 계수 (g CO₂/인·km)
  // ============================================

  /// 지하철/전철 - 20 g/pkm
  static const double subwayPerPkm = 20.0;

  /// 시내버스 - 50 g/pkm
  static const double cityBusPerPkm = 50.0;

  /// 광역버스/고속버스 - 30 g/pkm
  static const double expressBusPerPkm = 30.0;

  /// 일반철도 (무궁화, 새마을) - 25 g/pkm
  static const double trainPerPkm = 25.0;

  /// KTX/고속철도 - 15 g/pkm
  static const double ktxPerPkm = 15.0;

  /// 택시 - 150 g/pkm (1인 탑승 기준)
  static const double taxiPerPkm = 150.0;

  // ============================================
  // 도보/자전거
  // ============================================

  /// 도보 - 0 g/km
  static const double walkingPerKm = 0.0;

  /// 자전거 - 0 g/km
  static const double cyclingPerKm = 0.0;

  /// 전동킥보드 - 10 g/km (충전 전기 기준)
  static const double eScooterPerKm = 10.0;

  // ============================================
  // 평균 자동차 배출 (한국 기준)
  // ============================================

  /// 한국 승용차 평균 CO₂ 배출 - 180 g/km
  static const double koreaAverageCarPerKm = 180.0;

  /// 연료 타입에 따른 배출 계수 반환 (g/km)
  static double getEmissionFactor({
    required FuelType fuelType,
    required VehicleSize vehicleSize,
  }) {
    switch (fuelType) {
      case FuelType.gasoline:
        switch (vehicleSize) {
          case VehicleSize.small:
            return smallCarGasoline;
          case VehicleSize.medium:
            return mediumCarGasoline;
          case VehicleSize.large:
            return largeCarGasoline;
        }
      case FuelType.diesel:
        switch (vehicleSize) {
          case VehicleSize.small:
            return smallCarDiesel;
          case VehicleSize.medium:
            return mediumCarDiesel;
          case VehicleSize.large:
            return largeCarDiesel;
        }
      case FuelType.lpg:
        // LPG는 가솔린 대비 약 10% 낮음
        switch (vehicleSize) {
          case VehicleSize.small:
            return smallCarGasoline * 0.9;
          case VehicleSize.medium:
            return mediumCarGasoline * 0.9;
          case VehicleSize.large:
            return largeCarGasoline * 0.9;
        }
      case FuelType.hybrid:
        return hybridCar;
      case FuelType.pluginHybrid:
        return pluginHybrid;
      case FuelType.electric:
        return electricCar;
    }
  }

  /// 대중교통 타입에 따른 배출 계수 반환 (g/pkm)
  static double getTransitEmissionFactor(TransitType transitType) {
    switch (transitType) {
      case TransitType.subway:
        return subwayPerPkm;
      case TransitType.cityBus:
        return cityBusPerPkm;
      case TransitType.expressBus:
        return expressBusPerPkm;
      case TransitType.train:
        return trainPerPkm;
      case TransitType.ktx:
        return ktxPerPkm;
      case TransitType.taxi:
        return taxiPerPkm;
      case TransitType.walking:
        return walkingPerKm;
      case TransitType.cycling:
        return cyclingPerKm;
    }
  }
}

/// 연료 타입
enum FuelType {
  gasoline,
  diesel,
  lpg,
  hybrid,
  pluginHybrid,
  electric,
}

/// 차량 크기
enum VehicleSize {
  small,   // 소형 (경차, 소형 세단)
  medium,  // 중형 (중형 세단, 소형 SUV)
  large,   // 대형 (대형 세단, 중대형 SUV)
}

/// 대중교통 타입
enum TransitType {
  subway,      // 지하철/전철
  cityBus,     // 시내버스
  expressBus,  // 광역/고속버스
  train,       // 일반철도
  ktx,         // KTX/고속철도
  taxi,        // 택시
  walking,     // 도보
  cycling,     // 자전거
}

/// 연료 타입 확장
extension FuelTypeExtension on FuelType {
  String get displayName {
    switch (this) {
      case FuelType.gasoline:
        return '가솔린';
      case FuelType.diesel:
        return '디젤';
      case FuelType.lpg:
        return 'LPG';
      case FuelType.hybrid:
        return '하이브리드';
      case FuelType.pluginHybrid:
        return '플러그인 하이브리드';
      case FuelType.electric:
        return '전기';
    }
  }
}

/// 차량 크기 확장
extension VehicleSizeExtension on VehicleSize {
  String get displayName {
    switch (this) {
      case VehicleSize.small:
        return '소형';
      case VehicleSize.medium:
        return '중형';
      case VehicleSize.large:
        return '대형';
    }
  }
}

/// 대중교통 타입 확장
extension TransitTypeExtension on TransitType {
  String get displayName {
    switch (this) {
      case TransitType.subway:
        return '지하철';
      case TransitType.cityBus:
        return '시내버스';
      case TransitType.expressBus:
        return '광역버스';
      case TransitType.train:
        return '일반철도';
      case TransitType.ktx:
        return 'KTX';
      case TransitType.taxi:
        return '택시';
      case TransitType.walking:
        return '도보';
      case TransitType.cycling:
        return '자전거';
    }
  }
}
