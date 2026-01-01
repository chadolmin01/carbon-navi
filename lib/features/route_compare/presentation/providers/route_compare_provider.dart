import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/emission_factors.dart';
import '../../../../shared/services/mock_route_service.dart';

/// 경로 비교 상태
class RouteCompareState {
  final String origin;
  final String destination;
  final bool isLoading;
  final MockRouteComparison? comparison;
  final String? errorMessage;

  const RouteCompareState({
    this.origin = '',
    this.destination = '',
    this.isLoading = false,
    this.comparison,
    this.errorMessage,
  });

  RouteCompareState copyWith({
    String? origin,
    String? destination,
    bool? isLoading,
    MockRouteComparison? comparison,
    String? errorMessage,
  }) {
    return RouteCompareState(
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      isLoading: isLoading ?? this.isLoading,
      comparison: comparison ?? this.comparison,
      errorMessage: errorMessage,
    );
  }

  /// 검색 준비 완료 여부
  bool get canSearch => origin.isNotEmpty && destination.isNotEmpty && !isLoading;

  /// 결과 존재 여부
  bool get hasResult => comparison != null;
}

/// 경로 비교 Provider
class RouteCompareNotifier extends StateNotifier<RouteCompareState> {
  RouteCompareNotifier() : super(const RouteCompareState());

  /// 출발지 설정
  void setOrigin(String origin) {
    state = state.copyWith(origin: origin, errorMessage: null);
  }

  /// 도착지 설정
  void setDestination(String destination) {
    state = state.copyWith(destination: destination, errorMessage: null);
  }

  /// 출발지/도착지 교환
  void swapLocations() {
    state = state.copyWith(
      origin: state.destination,
      destination: state.origin,
    );
  }

  /// 경로 검색 (Mock)
  Future<void> searchRoute({
    FuelType fuelType = FuelType.gasoline,
    VehicleSize vehicleSize = VehicleSize.medium,
  }) async {
    if (!state.canSearch) return;

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // 실제 API 대신 약간의 딜레이 후 Mock 데이터 생성
      await Future.delayed(const Duration(milliseconds: 800));

      final comparison = MockRouteService.generateRouteComparison(
        origin: state.origin,
        destination: state.destination,
        fuelType: fuelType,
        vehicleSize: vehicleSize,
      );

      state = state.copyWith(
        isLoading: false,
        comparison: comparison,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '경로 검색 중 오류가 발생했습니다.',
      );
    }
  }

  /// 상태 초기화
  void reset() {
    state = const RouteCompareState();
  }

  /// 결과만 초기화
  void clearResult() {
    state = state.copyWith(comparison: null, errorMessage: null);
  }
}

/// RouteCompare StateNotifierProvider
final routeCompareProvider =
    StateNotifierProvider<RouteCompareNotifier, RouteCompareState>((ref) {
  return RouteCompareNotifier();
});

/// 최근 검색 기록 Provider
final recentSearchesProvider = Provider<List<Map<String, String>>>((ref) {
  // Mock 최근 검색 기록
  return [
    {'origin': '서울역', 'destination': '강남역'},
    {'origin': '홍대입구', 'destination': '여의도'},
    {'origin': '잠실역', 'destination': '판교역'},
  ];
});

/// 즐겨찾기 장소 Provider
final favoriteLocationsProvider = Provider<List<Map<String, dynamic>>>((ref) {
  return [
    {'name': '집', 'address': '서울시 강남구 역삼동', 'icon': 'home'},
    {'name': '회사', 'address': '서울시 종로구 종로3가', 'icon': 'business'},
    {'name': '학교', 'address': '서울시 관악구 신림동', 'icon': 'school'},
  ];
});
