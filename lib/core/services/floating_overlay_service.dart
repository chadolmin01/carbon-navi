import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import 'driving_ambience_service.dart';

/// 플로팅 오버레이 서비스
/// 다른 앱 위에 작은 원형 버튼을 표시하는 기능 관리
/// 웹에서는 미리보기 모드만 지원
class FloatingOverlayService {
  static const String _overlayEnabledKey = 'floating_overlay_enabled';

  /// 싱글톤 인스턴스
  static final FloatingOverlayService _instance = FloatingOverlayService._internal();
  factory FloatingOverlayService() => _instance;
  FloatingOverlayService._internal();

  /// 분위기 상태 스트림 (UI에서 구독)
  final _ambienceController = StreamController<AmbienceState>.broadcast();
  Stream<AmbienceState> get ambienceStream => _ambienceController.stream;

  /// 현재 분위기 상태
  AmbienceState _currentAmbience = AmbienceState.normal;
  AmbienceState get currentAmbience => _currentAmbience;

  /// 주행 중 여부
  bool _isDriving = false;
  bool get isDriving => _isDriving;

  /// 오버레이 활성화 여부
  bool _isOverlayActive = false;
  bool get isOverlayActive => _isOverlayActive;

  /// Android 플랫폼 확인 (웹에서는 false)
  bool get isAndroid => !kIsWeb && _checkAndroid();

  bool _checkAndroid() {
    // 웹이 아닌 경우에만 dart:io 사용
    try {
      return false; // 웹 빌드에서는 항상 false
    } catch (e) {
      return false;
    }
  }

  /// 오버레이 권한 확인
  Future<bool> checkPermission() async {
    if (kIsWeb) return false;
    // Android에서만 실제 권한 확인
    return false;
  }

  /// 오버레이 권한 요청
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    return false;
  }

  /// 저장된 오버레이 설정 불러오기
  Future<bool> getOverlayEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_overlayEnabledKey) ?? false;
  }

  /// 오버레이 설정 저장
  Future<void> setOverlayEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_overlayEnabledKey, enabled);
  }

  /// 오버레이 시작
  Future<bool> showOverlay() async {
    if (kIsWeb) return false;
    // Android에서만 실제 오버레이 표시
    _isOverlayActive = true;
    await setOverlayEnabled(true);
    return true;
  }

  /// 오버레이 숨기기
  Future<void> hideOverlay() async {
    _isOverlayActive = false;
    await setOverlayEnabled(false);
  }

  /// 오버레이 토글
  Future<bool> toggleOverlay() async {
    if (_isOverlayActive) {
      await hideOverlay();
      return false;
    } else {
      return await showOverlay();
    }
  }

  /// 앱 시작 시 오버레이 상태 복원
  Future<void> restoreOverlayState() async {
    if (kIsWeb) return;

    final wasEnabled = await getOverlayEnabled();
    if (wasEnabled) {
      await showOverlay();
    }
  }

  /// 오버레이에 데이터 전송
  Future<void> sendDataToOverlay(Map<String, dynamic> data) async {
    if (kIsWeb || !_isOverlayActive) return;
    // Android에서만 데이터 전송
  }

  /// 나무 상태 업데이트
  Future<void> updateTreeStatus({
    required int treeLevel,
    required String driverGrade,
    required int points,
  }) async {
    await sendDataToOverlay({
      'treeLevel': treeLevel,
      'driverGrade': driverGrade,
      'points': points,
    });
  }

  /// 주행 분위기 상태 업데이트
  void updateAmbienceState(AmbienceState state, {bool isDriving = true}) {
    _currentAmbience = state;
    _isDriving = isDriving;
    _ambienceController.add(state);

    // Android 오버레이에도 데이터 전송
    sendDataToOverlay({
      'mood': state.mood.name,
      'isDriving': isDriving,
    });
  }

  /// 주행 시작
  void startDriving() {
    _isDriving = true;
    updateAmbienceState(AmbienceState.normal, isDriving: true);
  }

  /// 주행 종료
  void stopDriving() {
    _isDriving = false;
    updateAmbienceState(AmbienceState.normal, isDriving: false);
  }

  /// 리소스 정리
  void dispose() {
    _ambienceController.close();
  }
}
