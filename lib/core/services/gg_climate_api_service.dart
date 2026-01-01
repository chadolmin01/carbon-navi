import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

/// 경기기후위성 플랫폼 API 서비스
/// https://climate.gg.go.kr/ols/api/geoserver/wfs
class GgClimateApiService {
  static const String _baseUrl = 'https://climate.gg.go.kr/ols/api/geoserver/wfs';
  static const String _apiKey = '4c58df36-82b2-40b2-b360-6450cca44b1e';

  /// 공원 데이터 조회
  static Future<GeoJsonResult> getParks({
    int maxFeatures = 100,
    String? sigungu,
  }) async {
    return _fetchLayer(
      typeName: 'park',
      maxFeatures: maxFeatures,
      cqlFilter: sigungu != null ? "sgg_nm LIKE '%$sigungu%'" : null,
    );
  }

  /// 녹지지역 데이터 조회
  static Future<GeoJsonResult> getGreenAreas({
    int maxFeatures = 100,
    String? sigungu,
  }) async {
    return _fetchLayer(
      typeName: 'green_area',
      maxFeatures: maxFeatures,
      cqlFilter: sigungu != null ? "sgg_nm LIKE '%$sigungu%'" : null,
    );
  }

  /// 비오톱 유형 평가 데이터 조회 (생태 분석)
  static Future<GeoJsonResult> getBiotopEvaluation({
    int maxFeatures = 100,
  }) async {
    return _fetchLayer(
      typeName: 'biotop_type_evl_5grd',
      maxFeatures: maxFeatures,
    );
  }

  /// 침수위험지도 데이터 조회
  static Future<GeoJsonResult> getFloodRiskMap({
    int maxFeatures = 100,
  }) async {
    return _fetchLayer(
      typeName: 'flood_risk_map',
      maxFeatures: maxFeatures,
    );
  }

  /// 국립공원 데이터 조회
  static Future<GeoJsonResult> getNationalParks({
    int maxFeatures = 50,
  }) async {
    return _fetchLayer(
      typeName: 'national_park',
      maxFeatures: maxFeatures,
    );
  }

  /// 문화재 데이터 조회
  static Future<GeoJsonResult> getCulturalProperties({
    int maxFeatures = 100,
    String? sigungu,
  }) async {
    return _fetchLayer(
      typeName: 'cultural_property',
      maxFeatures: maxFeatures,
      cqlFilter: sigungu != null ? "sgg_nm LIKE '%$sigungu%'" : null,
    );
  }

  /// 핵심 생태지역 (Lv1) 조회
  static Future<GeoJsonResult> getCoreEcoRegions({
    int maxFeatures = 100,
  }) async {
    return _fetchLayer(
      typeName: 'rgn_lv1_core_rgn',
      maxFeatures: maxFeatures,
    );
  }

  /// 개발제한구역 조회
  static Future<GeoJsonResult> getDevelopmentRestrictionZones({
    int maxFeatures = 100,
  }) async {
    return _fetchLayer(
      typeName: 'lsmd_cont_ud801_41',
      maxFeatures: maxFeatures,
    );
  }

  // ============ CO2 관련 핵심 레이어 ============

  /// 수송 탄소배출량 조회 (도로/교통)
  /// - anl_sum_ehqty: 연간 총 탄소배출량
  static Future<GeoJsonResult> getTransportCarbonEmission({
    int maxFeatures = 200,
  }) async {
    return _fetchLayer(
      typeName: 'trsp_lv6_cbn_ehqty',
      maxFeatures: maxFeatures,
    );
  }

  /// 비오톱 탄소흡수량 조회
  /// - biotop_whol_npp: 총 탄소흡수량
  static Future<GeoJsonResult> getBiotopCarbonAbsorption({
    int maxFeatures = 200,
  }) async {
    return _fetchLayer(
      typeName: 'biotop_cbn_abpvl',
      maxFeatures: maxFeatures,
    );
  }

  /// 산림 탄소흡수량 조회
  /// - cbn_abpvl: 탄소흡수량
  static Future<GeoJsonResult> getForestCarbonAbsorption({
    int maxFeatures = 200,
  }) async {
    return _fetchLayer(
      typeName: 'forest_cbn_abpvl',
      maxFeatures: maxFeatures,
    );
  }

  /// 개체목 수 조회 (나무 개수)
  static Future<GeoJsonResult> getTreeCount({
    int maxFeatures = 200,
  }) async {
    return _fetchLayer(
      typeName: 'tree_cnt',
      maxFeatures: maxFeatures,
    );
  }

  /// 건물 가스 탄소배출량 조회
  /// - anl_sum_ehqty: 연간 총 배출량
  static Future<GeoJsonResult> getBuildingGasCarbonEmission({
    int maxFeatures = 200,
  }) async {
    return _fetchLayer(
      typeName: 'bldg_gas_cbn_ehqty',
      maxFeatures: maxFeatures,
    );
  }

  /// 범용 레이어 조회
  static Future<GeoJsonResult> _fetchLayer({
    required String typeName,
    int maxFeatures = 100,
    String? cqlFilter,
  }) async {
    try {
      final params = {
        'apiKey': _apiKey,
        'service': 'WFS',
        'version': '1.1.0',
        'request': 'GetFeature',
        'typeName': typeName,
        'outputFormat': 'application/json',
        'maxFeatures': maxFeatures.toString(),
      };

      if (cqlFilter != null) {
        params['CQL_FILTER'] = cqlFilter;
      }

      final uri = Uri.parse(_baseUrl).replace(queryParameters: params);
      print('[GgClimateAPI] Fetching: $typeName');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('API 요청 시간 초과'),
      );

      print('[GgClimateAPI] Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = GeoJsonResult.fromJson(data, typeName);
        print('[GgClimateAPI] Loaded ${result.features.length} features for $typeName');
        return result;
      } else {
        throw Exception('API 오류: ${response.statusCode}');
      }
    } catch (e) {
      print('[GgClimateAPI] Error for $typeName: $e');
      return GeoJsonResult.empty(typeName);
    }
  }

  /// EPSG:3857 (Web Mercator) → WGS84 (EPSG:4326) 좌표 변환
  static List<double> convertFromEpsg3857ToWgs84(double x, double y) {
    const double earthRadius = 6378137.0;
    final double lon = (x / earthRadius) * (180 / math.pi);
    final double lat = (math.atan(math.exp(y / earthRadius)) * 2 - math.pi / 2) * (180 / math.pi);

    // NaN 체크
    if (lon.isNaN || lat.isNaN || lon.isInfinite || lat.isInfinite) {
      return [127.0, 37.5]; // 서울 기본 좌표
    }

    return [lon, lat];
  }

  /// 좌표계 자동 감지 및 변환
  static List<double> convertToWgs84Auto(double x, double y) {
    // EPSG:3857 감지 (좌표값이 매우 큼 - 1000만 이상)
    if (x.abs() > 1000000) {
      return convertFromEpsg3857ToWgs84(x, y);
    }
    // EPSG:5186 감지 (100000 ~ 400000 범위)
    if (x > 100000 && x < 400000) {
      return convertFromEpsg5186ToWgs84(x, y);
    }
    // 이미 WGS84인 경우
    return [x, y];
  }

  /// EPSG:5186 (한국 중부원점) → WGS84 (EPSG:4326) 좌표 변환
  /// 간단한 근사 변환 (정밀도: ~10m 오차)
  static List<double> convertFromEpsg5186ToWgs84(double x, double y) {
    // EPSG:5186 파라미터
    const double k0 = 1.0; // scale factor
    const double x0 = 200000.0; // false easting
    const double y0 = 600000.0; // false northing
    const double lon0 = 127.0 * math.pi / 180; // central meridian (radians)
    const double lat0 = 38.0 * math.pi / 180; // latitude of origin (radians)

    // GRS80 타원체
    const double a = 6378137.0; // semi-major axis
    const double f = 1 / 298.257222101; // flattening
    const double e2 = 2 * f - f * f; // eccentricity squared

    // 역변환
    final double xm = (x - x0) / k0;
    final double ym = (y - y0) / k0;

    // Footprint latitude 계산 (반복법)
    final double m0 = a * ((1 - e2 / 4 - 3 * e2 * e2 / 64) * lat0 -
        (3 * e2 / 8 + 3 * e2 * e2 / 32) * math.sin(2 * lat0) +
        (15 * e2 * e2 / 256) * math.sin(4 * lat0));

    final double m = m0 + ym;

    final double e1 = (1 - math.sqrt(1 - e2)) / (1 + math.sqrt(1 - e2));
    final double mu = m / (a * (1 - e2 / 4 - 3 * e2 * e2 / 64 - 5 * e2 * e2 * e2 / 256));

    final double phi1 = mu +
        (3 * e1 / 2 - 27 * e1 * e1 * e1 / 32) * math.sin(2 * mu) +
        (21 * e1 * e1 / 16 - 55 * e1 * e1 * e1 * e1 / 32) * math.sin(4 * mu) +
        (151 * e1 * e1 * e1 / 96) * math.sin(6 * mu);

    final double sinPhi1 = math.sin(phi1);
    final double cosPhi1 = math.cos(phi1);
    final double tanPhi1 = math.tan(phi1);

    final double n1 = a / math.sqrt(1 - e2 * sinPhi1 * sinPhi1);
    final double t1 = tanPhi1 * tanPhi1;
    final double c1 = e2 / (1 - e2) * cosPhi1 * cosPhi1;
    final double r1 = a * (1 - e2) / math.pow(1 - e2 * sinPhi1 * sinPhi1, 1.5);
    final double d = xm / n1;

    // 위도 계산
    final double lat = phi1 -
        (n1 * tanPhi1 / r1) *
            (d * d / 2 -
                (5 + 3 * t1 + 10 * c1 - 4 * c1 * c1 - 9 * e2 / (1 - e2)) *
                    d * d * d * d / 24 +
                (61 + 90 * t1 + 298 * c1 + 45 * t1 * t1 - 252 * e2 / (1 - e2) - 3 * c1 * c1) *
                    d * d * d * d * d * d / 720);

    // 경도 계산
    final double lon = lon0 +
        (d -
            (1 + 2 * t1 + c1) * d * d * d / 6 +
            (5 - 2 * c1 + 28 * t1 - 3 * c1 * c1 + 8 * e2 / (1 - e2) + 24 * t1 * t1) *
                d * d * d * d * d / 120) /
            cosPhi1;

    // 라디안 → 도
    final lonDeg = lon * 180 / math.pi;
    final latDeg = lat * 180 / math.pi;

    // NaN 체크 - 변환 실패 시 기본값 반환
    if (lonDeg.isNaN || latDeg.isNaN || lonDeg.isInfinite || latDeg.isInfinite) {
      return [127.0, 37.5]; // 서울 기본 좌표
    }

    return [lonDeg, latDeg];
  }

  /// GeoJSON Feature의 좌표를 WGS84로 변환
  static Map<String, dynamic> convertFeatureToWgs84(Map<String, dynamic> feature) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) return feature;

    final type = geometry['type'] as String?;
    final coordinates = geometry['coordinates'];

    if (coordinates == null) return feature;

    Map<String, dynamic> newGeometry;

    switch (type) {
      case 'Point':
        final coord = coordinates as List;
        final converted = convertToWgs84Auto(coord[0].toDouble(), coord[1].toDouble());
        newGeometry = {
          'type': 'Point',
          'coordinates': converted,
        };
        break;

      case 'Polygon':
        final rings = coordinates as List;
        final convertedRings = rings.map((ring) {
          return (ring as List).map((coord) {
            final c = coord as List;
            return convertToWgs84Auto(c[0].toDouble(), c[1].toDouble());
          }).toList();
        }).toList();
        newGeometry = {
          'type': 'Polygon',
          'coordinates': convertedRings,
        };
        break;

      case 'MultiPolygon':
        final polygons = coordinates as List;
        final convertedPolygons = polygons.map((polygon) {
          return (polygon as List).map((ring) {
            return (ring as List).map((coord) {
              final c = coord as List;
              return convertToWgs84Auto(c[0].toDouble(), c[1].toDouble());
            }).toList();
          }).toList();
        }).toList();
        newGeometry = {
          'type': 'MultiPolygon',
          'coordinates': convertedPolygons,
        };
        break;

      case 'LineString':
        final coords = coordinates as List;
        final convertedCoords = coords.map((coord) {
          final c = coord as List;
          return convertToWgs84Auto(c[0].toDouble(), c[1].toDouble());
        }).toList();
        newGeometry = {
          'type': 'LineString',
          'coordinates': convertedCoords,
        };
        break;

      default:
        return feature;
    }

    return {
      ...feature,
      'geometry': newGeometry,
    };
  }
}

/// GeoJSON 결과 래퍼 클래스
class GeoJsonResult {
  final String layerName;
  final int totalFeatures;
  final List<GeoFeature> features;
  final bool isSuccess;
  final String? errorMessage;

  GeoJsonResult({
    required this.layerName,
    required this.totalFeatures,
    required this.features,
    this.isSuccess = true,
    this.errorMessage,
  });

  factory GeoJsonResult.fromJson(Map<String, dynamic> json, String layerName) {
    final rawFeatures = json['features'] as List? ?? [];

    final features = rawFeatures.map((f) {
      // WGS84로 좌표 변환
      final converted = GgClimateApiService.convertFeatureToWgs84(f);
      return GeoFeature.fromJson(converted);
    }).toList();

    return GeoJsonResult(
      layerName: layerName,
      totalFeatures: json['totalFeatures'] ?? features.length,
      features: features,
    );
  }

  factory GeoJsonResult.empty(String layerName) {
    return GeoJsonResult(
      layerName: layerName,
      totalFeatures: 0,
      features: [],
      isSuccess: false,
      errorMessage: 'No data available',
    );
  }

  /// flutter_map용 GeoJSON으로 변환
  Map<String, dynamic> toGeoJson() {
    return {
      'type': 'FeatureCollection',
      'features': features.map((f) => f.toJson()).toList(),
    };
  }
}

/// GeoJSON Feature 클래스
class GeoFeature {
  final String? id;
  final String type;
  final Map<String, dynamic> geometry;
  final Map<String, dynamic> properties;

  GeoFeature({
    this.id,
    this.type = 'Feature',
    required this.geometry,
    required this.properties,
  });

  factory GeoFeature.fromJson(Map<String, dynamic> json) {
    return GeoFeature(
      id: json['id']?.toString(),
      type: json['type'] ?? 'Feature',
      geometry: json['geometry'] ?? {},
      properties: json['properties'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      if (id != null) 'id': id,
      'geometry': geometry,
      'properties': properties,
    };
  }

  /// 폴리곤 좌표 리스트 추출 (LatLng용) - 단일 폴리곤
  List<List<double>>? getPolygonCoordinates() {
    final type = geometry['type'];
    final coordinates = geometry['coordinates'];

    if (type == 'Polygon' && coordinates != null) {
      final ring = (coordinates as List).first as List;
      final List<List<double>> result = [];
      for (final c in ring) {
        final coord = c as List;
        result.add([coord[1].toDouble(), coord[0].toDouble()]); // [lat, lng]
      }
      return result;
    }

    return null;
  }

  /// 모든 폴리곤 좌표 리스트 추출 (Polygon + MultiPolygon 지원)
  List<List<List<double>>> getAllPolygonCoordinates() {
    final type = geometry['type'];
    final coordinates = geometry['coordinates'];
    final List<List<List<double>>> results = [];

    if (coordinates == null) return results;

    try {
      if (type == 'Polygon') {
        final ring = (coordinates as List).first as List;
        final List<List<double>> polygon = [];
        for (final c in ring) {
          final coord = c as List;
          polygon.add([coord[1].toDouble(), coord[0].toDouble()]); // [lat, lng]
        }
        if (polygon.isNotEmpty) results.add(polygon);
      } else if (type == 'MultiPolygon') {
        for (final poly in coordinates as List) {
          final ring = (poly as List).first as List;
          final List<List<double>> polygon = [];
          for (final c in ring) {
            final coord = c as List;
            polygon.add([coord[1].toDouble(), coord[0].toDouble()]); // [lat, lng]
          }
          if (polygon.isNotEmpty) results.add(polygon);
        }
      }
    } catch (e) {
      // 좌표 파싱 에러 무시
    }

    return results;
  }

  /// 속성 값 가져오기
  String? getString(String key) => properties[key]?.toString();
  double? getDouble(String key) {
    final val = properties[key];
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  /// 공원 이름 (park 레이어)
  String get parkName => getString('park_nm') ?? getString('uid') ?? '공원';

  /// 시군구명
  String get sigunguName => getString('sgg_nm') ?? '';

  /// 면적 (m²)
  double get area => getDouble('biotop_area') ?? getDouble('ar') ?? 0;

  /// 대분류
  String get largeCategory => getString('lclsf_nm') ?? '';

  /// 중분류
  String get mediumCategory => getString('mclsf_nm') ?? '';

  /// 소분류
  String get smallCategory => getString('sclsf_nm') ?? '';
}
