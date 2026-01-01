/// NDVI Mock 데이터 - 경기 지역 녹지 분석 데이터
/// NDVI 값: -1 ~ 1 (높을수록 녹지 많음)
/// - 0.6 이상: 매우 좋음 (산림)
/// - 0.3 ~ 0.6: 양호 (공원, 녹지)
/// - 0.1 ~ 0.3: 보통 (도시 녹지)
/// - 0 ~ 0.1: 낮음 (도심)
/// - 0 미만: 매우 낮음 (콘크리트, 아스팔트)

class NdviZone {
  final String id;
  final String name;
  final double ndviValue;
  final List<List<double>> polygon; // [[lng, lat], ...]
  final String description;
  final double co2ImpactPercent; // CO2 추가 예상 %

  const NdviZone({
    required this.id,
    required this.name,
    required this.ndviValue,
    required this.polygon,
    required this.description,
    required this.co2ImpactPercent,
  });

  /// NDVI 값에 따른 색상 (초록 ~ 빨강)
  int get colorValue {
    if (ndviValue >= 0.5) return 0xFF4CAF50; // 짙은 초록
    if (ndviValue >= 0.3) return 0xFF8BC34A; // 연한 초록
    if (ndviValue >= 0.15) return 0xFFFFEB3B; // 노랑
    if (ndviValue >= 0.05) return 0xFFFF9800; // 주황
    return 0xFFF44336; // 빨강
  }

  /// NDVI 등급
  String get grade {
    if (ndviValue >= 0.5) return '매우 좋음';
    if (ndviValue >= 0.3) return '양호';
    if (ndviValue >= 0.15) return '보통';
    if (ndviValue >= 0.05) return '낮음';
    return '매우 낮음';
  }

  /// 열섬 영향 설명
  String get heatIslandEffect {
    if (ndviValue >= 0.5) return '열섬 영향 최소';
    if (ndviValue >= 0.3) return '열섬 영향 낮음';
    if (ndviValue >= 0.15) return '열섬 영향 보통';
    if (ndviValue >= 0.05) return '열섬 영향 높음';
    return '열섬 영향 매우 높음';
  }
}

/// 경기도 지역 NDVI Mock 데이터
class NdviMockData {
  static const List<NdviZone> zones = [
    // 1. 수원역 주변 - 도심 지역 (NDVI 낮음)
    NdviZone(
      id: 'suwon_station',
      name: '수원역 상권',
      ndviValue: 0.08,
      polygon: [
        [127.0015, 37.2655],
        [127.0085, 37.2655],
        [127.0085, 37.2595],
        [127.0015, 37.2595],
      ],
      description: '도심 상업지구로 녹지 부족. 열섬 효과로 교통 정체 시 CO₂ 배출 증가 예상',
      co2ImpactPercent: 18.0,
    ),

    // 2. 광교호수공원 - 녹지 풍부 (NDVI 높음)
    NdviZone(
      id: 'gwanggyo_lake',
      name: '광교호수공원',
      ndviValue: 0.62,
      polygon: [
        [127.0450, 37.2900],
        [127.0580, 37.2900],
        [127.0580, 37.2800],
        [127.0450, 37.2800],
      ],
      description: '대규모 녹지와 호수로 공기질 양호. 쾌적한 운행 환경으로 연비 효율 증가',
      co2ImpactPercent: -8.0,
    ),

    // 3. 수원 영통구 도심 - 중간
    NdviZone(
      id: 'yeongtong',
      name: '영통 중심지',
      ndviValue: 0.18,
      polygon: [
        [127.0350, 37.2550],
        [127.0450, 37.2550],
        [127.0450, 37.2450],
        [127.0350, 37.2450],
      ],
      description: '주거·상업 혼합 지역. 적당한 녹지 확보로 보통 수준의 환경',
      co2ImpactPercent: 8.0,
    ),

    // 4. 판교 테크노밸리 - 도심 (NDVI 낮음)
    NdviZone(
      id: 'pangyo_techno',
      name: '판교 테크노밸리',
      ndviValue: 0.12,
      polygon: [
        [127.0950, 37.4050],
        [127.1100, 37.4050],
        [127.1100, 37.3900],
        [127.0950, 37.3900],
      ],
      description: '업무지구로 녹지 부족. 출퇴근 시간 정체 + 열섬으로 CO₂ 증가',
      co2ImpactPercent: 15.0,
    ),

    // 5. 분당 중앙공원 - 녹지 좋음
    NdviZone(
      id: 'bundang_central',
      name: '분당 중앙공원',
      ndviValue: 0.52,
      polygon: [
        [127.1150, 37.3780],
        [127.1250, 37.3780],
        [127.1250, 37.3700],
        [127.1150, 37.3700],
      ],
      description: '대규모 도심 공원으로 녹지 풍부. 주변 온도 낮아 쾌적한 환경',
      co2ImpactPercent: -5.0,
    ),

    // 6. 강남역 주변 - 서울 도심 (NDVI 매우 낮음)
    NdviZone(
      id: 'gangnam_station',
      name: '강남역 일대',
      ndviValue: 0.03,
      polygon: [
        [127.0250, 37.5020],
        [127.0350, 37.5020],
        [127.0350, 37.4950],
        [127.0250, 37.4950],
      ],
      description: '고밀도 상업지구. 콘크리트·아스팔트로 열섬 심각, 정체 빈번',
      co2ImpactPercent: 22.0,
    ),

    // 7. 양재 시민의 숲 - 녹지 풍부
    NdviZone(
      id: 'yangjae_forest',
      name: '양재 시민의 숲',
      ndviValue: 0.58,
      polygon: [
        [127.0320, 37.4720],
        [127.0420, 37.4720],
        [127.0420, 37.4650],
        [127.0320, 37.4650],
      ],
      description: '도심 속 대규모 녹지. 공기정화 효과로 쾌적, CO₂ 감소 기대',
      co2ImpactPercent: -7.0,
    ),

    // 8. 인천공항 고속도로 주변 - 녹지 양호
    NdviZone(
      id: 'airport_highway',
      name: '인천공항 고속도로',
      ndviValue: 0.35,
      polygon: [
        [126.7500, 37.5200],
        [126.8000, 37.5200],
        [126.8000, 37.4800],
        [126.7500, 37.4800],
      ],
      description: '고속도로 주변 녹지대 양호. 원활한 흐름으로 연비 효율적',
      co2ImpactPercent: -3.0,
    ),

    // 9. 구로 디지털단지 - 도심 (NDVI 낮음)
    NdviZone(
      id: 'guro_digital',
      name: '구로 디지털단지',
      ndviValue: 0.07,
      polygon: [
        [126.8850, 37.4850],
        [126.9000, 37.4850],
        [126.9000, 37.4750],
        [126.8850, 37.4750],
      ],
      description: '고밀도 업무지구. 콘크리트 열섬으로 에어컨 사용 증가, CO₂ ↑',
      co2ImpactPercent: 20.0,
    ),

    // 10. 일산 호수공원 - 녹지 매우 좋음
    NdviZone(
      id: 'ilsan_lake',
      name: '일산 호수공원',
      ndviValue: 0.65,
      polygon: [
        [126.7650, 37.6750],
        [126.7850, 37.6750],
        [126.7850, 37.6600],
        [126.7650, 37.6600],
      ],
      description: '경기 북부 최대 호수공원. 맑은 공기와 녹음으로 친환경 운행 최적',
      co2ImpactPercent: -10.0,
    ),
  ];

  /// 특정 좌표가 어느 NDVI 존에 속하는지 확인
  static NdviZone? getZoneAtLocation(double lat, double lng) {
    for (final zone in zones) {
      if (_isPointInPolygon(lat, lng, zone.polygon)) {
        return zone;
      }
    }
    return null;
  }

  /// 경로가 지나는 NDVI 존들 분석
  static List<NdviZone> analyzeRoute(List<List<double>> routePoints) {
    final Set<String> foundZoneIds = {};
    final List<NdviZone> result = [];

    for (final point in routePoints) {
      final zone = getZoneAtLocation(point[1], point[0]); // [lng, lat]
      if (zone != null && !foundZoneIds.contains(zone.id)) {
        foundZoneIds.add(zone.id);
        result.add(zone);
      }
    }

    return result;
  }

  /// 경로 전체의 평균 NDVI 및 CO2 영향 계산
  static Map<String, dynamic> calculateRouteImpact(List<NdviZone> zones) {
    if (zones.isEmpty) {
      return {
        'avgNdvi': 0.2,
        'totalCo2Impact': 5.0,
        'summary': '분석 데이터 없음',
        'recommendation': '일반 운행',
      };
    }

    final avgNdvi = zones.map((z) => z.ndviValue).reduce((a, b) => a + b) / zones.length;
    final totalCo2Impact = zones.map((z) => z.co2ImpactPercent).reduce((a, b) => a + b) / zones.length;

    String summary;
    String recommendation;

    if (avgNdvi >= 0.4) {
      summary = '녹지 풍부 구간 다수 포함';
      recommendation = '쾌적한 환경으로 친환경 운행 최적';
    } else if (avgNdvi >= 0.2) {
      summary = '녹지 보통 수준';
      recommendation = '에코 드라이빙으로 효율 개선 가능';
    } else {
      summary = '녹지 부족 구간 다수 포함';
      recommendation = '열섬·정체 주의, 대중교통 권장';
    }

    return {
      'avgNdvi': avgNdvi,
      'totalCo2Impact': totalCo2Impact,
      'summary': summary,
      'recommendation': recommendation,
      'zones': zones,
    };
  }

  /// Point in Polygon 알고리즘
  static bool _isPointInPolygon(double lat, double lng, List<List<double>> polygon) {
    int intersections = 0;
    final int n = polygon.length;

    for (int i = 0; i < n; i++) {
      final x1 = polygon[i][0];
      final y1 = polygon[i][1];
      final x2 = polygon[(i + 1) % n][0];
      final y2 = polygon[(i + 1) % n][1];

      if ((y1 <= lat && lat < y2) || (y2 <= lat && lat < y1)) {
        final xIntersect = x1 + (lat - y1) / (y2 - y1) * (x2 - x1);
        if (lng < xIntersect) {
          intersections++;
        }
      }
    }

    return intersections % 2 == 1;
  }

  /// GeoJSON 형식으로 변환 (flutter_map용)
  static Map<String, dynamic> toGeoJson() {
    final features = zones.map((zone) {
      final coordinates = [...zone.polygon, zone.polygon.first]; // 폴리곤 닫기
      return {
        'type': 'Feature',
        'properties': {
          'id': zone.id,
          'name': zone.name,
          'ndvi': zone.ndviValue,
          'co2Impact': zone.co2ImpactPercent,
          'grade': zone.grade,
          'color': zone.colorValue,
        },
        'geometry': {
          'type': 'Polygon',
          'coordinates': [coordinates],
        },
      };
    }).toList();

    return {
      'type': 'FeatureCollection',
      'features': features,
    };
  }
}
