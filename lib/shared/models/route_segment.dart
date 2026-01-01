import 'package:flutter/material.dart';

/// 경로 구간 데이터 모델
/// VSP 기반 CO₂ 배출량 분석을 위한 구간별 정보
class RouteSegment {
  /// 구간 시작 지점 (km)
  final double startKm;

  /// 구간 끝 지점 (km)
  final double endKm;

  /// 구간 CO₂ 배출량 (g)
  final double co2Grams;

  /// g/km 단위 배출량
  final double co2PerKm;

  /// 배출 원인 (정체, 경사, 가속 등)
  final String cause;

  /// VSP bin (1-14)
  final int vspBin;

  /// 배출 수준 (low, medium, high)
  final EmissionLevel level;

  const RouteSegment({
    required this.startKm,
    required this.endKm,
    required this.co2Grams,
    required this.co2PerKm,
    required this.cause,
    required this.vspBin,
    required this.level,
  });

  /// 구간 거리 (km)
  double get distanceKm => endKm - startKm;

  /// 시각화 색상
  Color get color {
    switch (level) {
      case EmissionLevel.low:
        return const Color(0xFF4CAF50); // 초록
      case EmissionLevel.medium:
        return const Color(0xFFFF9800); // 주황
      case EmissionLevel.high:
        return const Color(0xFFF44336); // 빨강
    }
  }

  /// 레벨 아이콘
  String get levelEmoji {
    switch (level) {
      case EmissionLevel.low:
        return '🟢';
      case EmissionLevel.medium:
        return '🟡';
      case EmissionLevel.high:
        return '🔴';
    }
  }

  /// 레벨 한글 텍스트
  String get levelText {
    switch (level) {
      case EmissionLevel.low:
        return '저배출';
      case EmissionLevel.medium:
        return '보통';
      case EmissionLevel.high:
        return '고배출';
    }
  }
}

/// 배출 수준 열거형
enum EmissionLevel {
  low,    // 저배출 (< 100 g/km)
  medium, // 중간 (100-150 g/km)
  high,   // 고배출 (> 150 g/km)
}

/// CO₂ 배출 원인
class EmissionCause {
  static const String normal = '정상 주행';
  static const String congestion = '정체 구간';
  static const String uphill = '오르막 경사';
  static const String acceleration = '급가속';
  static const String idling = '공회전';
  static const String downhill = '내리막 (회생)';
  static const String ecodriving = '친환경 주행';

  /// 원인에 따른 색상
  static Color getColor(String cause) {
    switch (cause) {
      case congestion:
      case acceleration:
        return const Color(0xFFF44336);
      case uphill:
      case idling:
        return const Color(0xFFFF9800);
      case downhill:
      case ecodriving:
        return const Color(0xFF4CAF50);
      default:
        return const Color(0xFF2196F3);
    }
  }
}

/// 자동차 경로의 구간별 분석 결과
class CarRouteAnalysis {
  final List<RouteSegment> segments;
  final double totalCo2Grams;
  final double avgCo2PerKm;
  final double totalDistanceKm;
  final int highEmissionSegments;
  final int lowEmissionSegments;

  const CarRouteAnalysis({
    required this.segments,
    required this.totalCo2Grams,
    required this.avgCo2PerKm,
    required this.totalDistanceKm,
    required this.highEmissionSegments,
    required this.lowEmissionSegments,
  });

  /// 고배출 구간 비율 (%)
  double get highEmissionRatio =>
      segments.isEmpty ? 0 : (highEmissionSegments / segments.length) * 100;

  /// 저배출 구간 비율 (%)
  double get lowEmissionRatio =>
      segments.isEmpty ? 0 : (lowEmissionSegments / segments.length) * 100;
}
