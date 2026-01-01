import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// 실시간 GPS 위치 서비스
class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionSubscription;
  final _locationController = StreamController<LatLng>.broadcast();

  /// 현재 위치 스트림
  Stream<LatLng> get locationStream => _locationController.stream;

  /// 마지막 알려진 위치
  LatLng? _lastKnownLocation;
  LatLng? get lastKnownLocation => _lastKnownLocation;

  /// 위치 권한 및 서비스 상태
  bool _isServiceEnabled = false;
  LocationPermission _permission = LocationPermission.denied;

  /// 위치 서비스 초기화
  Future<bool> initialize() async {
    try {
      // 위치 서비스 활성화 확인
      _isServiceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!_isServiceEnabled) {
        print('[LocationService] 위치 서비스가 비활성화됨');
        return false;
      }

      // 권한 확인
      _permission = await Geolocator.checkPermission();
      if (_permission == LocationPermission.denied) {
        _permission = await Geolocator.requestPermission();
        if (_permission == LocationPermission.denied) {
          print('[LocationService] 위치 권한이 거부됨');
          return false;
        }
      }

      if (_permission == LocationPermission.deniedForever) {
        print('[LocationService] 위치 권한이 영구적으로 거부됨');
        return false;
      }

      print('[LocationService] 위치 서비스 초기화 완료');
      return true;
    } catch (e) {
      print('[LocationService] 초기화 오류: $e');
      return false;
    }
  }

  /// 현재 위치 한 번 가져오기
  Future<LatLng?> getCurrentLocation() async {
    try {
      final initialized = await initialize();
      if (!initialized) return _getDefaultLocation();

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      _lastKnownLocation = LatLng(position.latitude, position.longitude);
      print('[LocationService] 현재 위치: $_lastKnownLocation');
      return _lastKnownLocation;
    } catch (e) {
      print('[LocationService] 현재 위치 가져오기 오류: $e');
      return _getDefaultLocation();
    }
  }

  /// 실시간 위치 추적 시작
  Future<void> startTracking({
    int distanceFilter = 10, // 10m마다 업데이트
  }) async {
    final initialized = await initialize();
    if (!initialized) return;

    // 기존 구독 취소
    await stopTracking();

    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilter,
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _lastKnownLocation = LatLng(position.latitude, position.longitude);
        _locationController.add(_lastKnownLocation!);
        print('[LocationService] 위치 업데이트: $_lastKnownLocation');
      },
      onError: (error) {
        print('[LocationService] 위치 스트림 오류: $error');
      },
    );

    print('[LocationService] 실시간 추적 시작');
  }

  /// 실시간 위치 추적 중지
  Future<void> stopTracking() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    print('[LocationService] 실시간 추적 중지');
  }

  /// 두 위치 간 거리 계산 (미터)
  double calculateDistance(LatLng from, LatLng to) {
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
  }

  /// 기본 위치 (서울 시청)
  LatLng _getDefaultLocation() {
    _lastKnownLocation = const LatLng(37.5665, 126.9780);
    return _lastKnownLocation!;
  }

  /// 리소스 정리
  void dispose() {
    stopTracking();
    _locationController.close();
  }
}
