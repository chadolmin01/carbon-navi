import 'dart:math' as math;

/// VSP (Vehicle Specific Power) 계산기
///
/// VSP는 차량의 순간 출력을 계산하여 배출량을 추정하는 모델입니다.
/// EPA MOVES 모델을 기반으로 15개 빈(bin)으로 단순화했습니다.
///
/// VSP = v × (1.1a + 9.81 × sin(grade) + 0.132) + 0.000302 × v³
///
/// 단위:
/// - v: 속도 (m/s)
/// - a: 가속도 (m/s²)
/// - grade: 도로 경사 (라디안)
/// - VSP: kW/ton

class VSPCalculator {
  VSPCalculator._();

  /// VSP 계산
  ///
  /// [speedMps] 속도 (m/s)
  /// [accelerationMps2] 가속도 (m/s²)
  /// [gradePercent] 도로 경사 (%, 예: 5% = 5.0)
  static double calculateVSP({
    required double speedMps,
    required double accelerationMps2,
    double gradePercent = 0.0,
  }) {
    // 경사도를 라디안으로 변환
    final gradeRadians = math.atan(gradePercent / 100);

    // VSP 공식
    // v × (1.1a + 9.81 × sin(grade) + 0.132) + 0.000302 × v³
    final vsp = speedMps * (
      1.1 * accelerationMps2 +
      9.81 * math.sin(gradeRadians) +
      0.132
    ) + 0.000302 * math.pow(speedMps, 3);

    return vsp;
  }

  /// km/h 속도를 m/s로 변환
  static double kmhToMps(double kmh) => kmh / 3.6;

  /// m/s 속도를 km/h로 변환
  static double mpsToKmh(double mps) => mps * 3.6;

  /// VSP 값을 빈(bin) 번호로 변환 (1-15)
  ///
  /// EPA MOVES 모델 기반 15-bin 분류
  static int getVSPBin(double vsp) {
    if (vsp < -2) return 1;        // 강한 감속/내리막
    if (vsp < 0) return 2;         // 약한 감속
    if (vsp < 1) return 3;         // 아이들링/정지
    if (vsp < 4) return 4;         // 매우 낮은 출력
    if (vsp < 7) return 5;         // 낮은 출력
    if (vsp < 10) return 6;        // 낮은-중간 출력
    if (vsp < 13) return 7;        // 중간 출력
    if (vsp < 16) return 8;        // 중간-높은 출력
    if (vsp < 19) return 9;        // 높은 출력
    if (vsp < 23) return 10;       // 높은 출력
    if (vsp < 28) return 11;       // 매우 높은 출력
    if (vsp < 33) return 12;       // 매우 높은 출력
    if (vsp < 39) return 13;       // 극히 높은 출력
    if (vsp < 45) return 14;       // 극히 높은 출력
    return 15;                      // 최대 출력
  }

  /// VSP 빈에 따른 배출률 (g CO₂/sec)
  ///
  /// 가솔린 중형차 기준 배출률
  /// 실제 값은 차량 유형, 연식, 배기량에 따라 달라집니다.
  static double getEmissionRateByBin(int bin) {
    const emissionRates = <int, double>{
      1: 0.5,    // 강한 감속 - 연료 차단
      2: 0.8,    // 약한 감속
      3: 1.0,    // 아이들링
      4: 1.5,    // 매우 낮은 출력
      5: 2.0,    // 낮은 출력
      6: 2.5,    // 낮은-중간 출력
      7: 3.0,    // 중간 출력
      8: 3.5,    // 중간-높은 출력
      9: 4.0,    // 높은 출력
      10: 4.5,   // 높은 출력
      11: 5.5,   // 매우 높은 출력
      12: 6.5,   // 매우 높은 출력
      13: 7.5,   // 극히 높은 출력
      14: 8.5,   // 극히 높은 출력
      15: 10.0,  // 최대 출력
    };

    return emissionRates[bin] ?? 3.0;
  }

  /// 주행 조건에 따른 CO₂ 배출량 계산 (g/sec)
  static double calculateInstantEmission({
    required double speedKmh,
    required double accelerationMps2,
    double gradePercent = 0.0,
  }) {
    final speedMps = kmhToMps(speedKmh);
    final vsp = calculateVSP(
      speedMps: speedMps,
      accelerationMps2: accelerationMps2,
      gradePercent: gradePercent,
    );
    final bin = getVSPBin(vsp);
    return getEmissionRateByBin(bin);
  }

  /// VSP 빈 설명 반환
  static String getBinDescription(int bin) {
    const descriptions = <int, String>{
      1: '강한 감속/내리막',
      2: '약한 감속',
      3: '정지/아이들링',
      4: '매우 낮은 출력',
      5: '낮은 출력 (경제 운전)',
      6: '낮은-중간 출력',
      7: '중간 출력 (일반 주행)',
      8: '중간-높은 출력',
      9: '높은 출력',
      10: '높은 출력 (급가속)',
      11: '매우 높은 출력',
      12: '매우 높은 출력',
      13: '극히 높은 출력',
      14: '극히 높은 출력',
      15: '최대 출력 (급출발)',
    };

    return descriptions[bin] ?? '알 수 없음';
  }

  /// 에코 주행 여부 판단 (빈 3-6이 에코 주행)
  static bool isEcoDriving(int bin) {
    return bin >= 3 && bin <= 6;
  }

  /// VSP 빈에 따른 에코 점수 (0-100)
  static double getEcoScoreByBin(int bin) {
    const scores = <int, double>{
      1: 70.0,   // 감속 - 좋음
      2: 80.0,   // 약한 감속 - 매우 좋음
      3: 90.0,   // 아이들링 - 최고
      4: 95.0,   // 매우 낮은 출력 - 최고
      5: 100.0,  // 낮은 출력 - 최고 (경제 운전)
      6: 90.0,   // 낮은-중간 - 매우 좋음
      7: 75.0,   // 중간 출력 - 좋음
      8: 60.0,   // 중간-높은 - 보통
      9: 45.0,   // 높은 출력 - 나쁨
      10: 35.0,  // 높은 출력 - 나쁨
      11: 25.0,  // 매우 높은 - 매우 나쁨
      12: 20.0,  // 매우 높은 - 매우 나쁨
      13: 15.0,  // 극히 높은 - 최악
      14: 10.0,  // 극히 높은 - 최악
      15: 5.0,   // 최대 출력 - 최악
    };

    return scores[bin] ?? 50.0;
  }
}

/// VSP 분석 결과
class VSPAnalysisResult {
  final double vsp;
  final int bin;
  final double emissionRate;
  final double ecoScore;
  final String description;
  final bool isEcoDriving;

  const VSPAnalysisResult({
    required this.vsp,
    required this.bin,
    required this.emissionRate,
    required this.ecoScore,
    required this.description,
    required this.isEcoDriving,
  });

  factory VSPAnalysisResult.calculate({
    required double speedKmh,
    required double accelerationMps2,
    double gradePercent = 0.0,
  }) {
    final speedMps = VSPCalculator.kmhToMps(speedKmh);
    final vsp = VSPCalculator.calculateVSP(
      speedMps: speedMps,
      accelerationMps2: accelerationMps2,
      gradePercent: gradePercent,
    );
    final bin = VSPCalculator.getVSPBin(vsp);

    return VSPAnalysisResult(
      vsp: vsp,
      bin: bin,
      emissionRate: VSPCalculator.getEmissionRateByBin(bin),
      ecoScore: VSPCalculator.getEcoScoreByBin(bin),
      description: VSPCalculator.getBinDescription(bin),
      isEcoDriving: VSPCalculator.isEcoDriving(bin),
    );
  }

  @override
  String toString() {
    return 'VSP: ${vsp.toStringAsFixed(2)} kW/ton, '
        'Bin: $bin, '
        'Emission: ${emissionRate.toStringAsFixed(2)} g/s, '
        'Eco Score: ${ecoScore.toStringAsFixed(0)}';
  }
}
