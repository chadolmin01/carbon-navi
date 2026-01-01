import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/emission_factors.dart';

/// 사용자 설정 상태
class UserSettings {
  final String userName;
  final String userEmail;
  final String vehicleModel;
  final FuelType fuelType;
  final VehicleSize vehicleSize;
  final bool pushNotifications;
  final bool ecoDrivingTips;
  final double monthlyCO2Goal;
  final bool hasVehicle; // 차량 등록 여부
  final String? vehiclePlateNumber; // 차량 번호판

  const UserSettings({
    this.userName = '에코 드라이버',
    this.userEmail = 'eco@carbonnavi.com',
    this.vehicleModel = '현대 아반떼 CN7',
    this.fuelType = FuelType.gasoline,
    this.vehicleSize = VehicleSize.medium,
    this.pushNotifications = true,
    this.ecoDrivingTips = true,
    this.monthlyCO2Goal = 20.0,
    this.hasVehicle = true, // 테스트를 위해 기본값 true
    this.vehiclePlateNumber = '12가 3456',
  });

  UserSettings copyWith({
    String? userName,
    String? userEmail,
    String? vehicleModel,
    FuelType? fuelType,
    VehicleSize? vehicleSize,
    bool? pushNotifications,
    bool? ecoDrivingTips,
    double? monthlyCO2Goal,
    bool? hasVehicle,
    String? vehiclePlateNumber,
  }) {
    return UserSettings(
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      fuelType: fuelType ?? this.fuelType,
      vehicleSize: vehicleSize ?? this.vehicleSize,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      ecoDrivingTips: ecoDrivingTips ?? this.ecoDrivingTips,
      monthlyCO2Goal: monthlyCO2Goal ?? this.monthlyCO2Goal,
      hasVehicle: hasVehicle ?? this.hasVehicle,
      vehiclePlateNumber: vehiclePlateNumber ?? this.vehiclePlateNumber,
    );
  }

  /// 연료 타입 표시 이름
  String get fuelTypeName {
    switch (fuelType) {
      case FuelType.gasoline:
        return '가솔린';
      case FuelType.diesel:
        return '디젤';
      case FuelType.hybrid:
        return '하이브리드';
      case FuelType.pluginHybrid:
        return '플러그인 하이브리드';
      case FuelType.electric:
        return '전기차';
      case FuelType.lpg:
        return 'LPG';
    }
  }

  /// 차량 크기 표시 이름
  String get vehicleSizeName {
    switch (vehicleSize) {
      case VehicleSize.small:
        return '소형';
      case VehicleSize.medium:
        return '중형';
      case VehicleSize.large:
        return '대형/SUV';
    }
  }
}

/// 설정 Provider
class SettingsNotifier extends StateNotifier<UserSettings> {
  SettingsNotifier() : super(const UserSettings()) {
    _loadSettings();
  }

  /// SharedPreferences에서 설정 로드
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    state = UserSettings(
      userName: prefs.getString('user_name') ?? '에코 드라이버',
      userEmail: prefs.getString('user_email') ?? 'eco@carbonnavi.com',
      vehicleModel: prefs.getString('vehicle_model') ?? '현대 아반떼 CN7',
      fuelType: FuelType.values[prefs.getInt('fuel_type') ?? 0],
      vehicleSize: VehicleSize.values[prefs.getInt('vehicle_size') ?? 1],
      pushNotifications: prefs.getBool('push_notifications') ?? true,
      ecoDrivingTips: prefs.getBool('eco_driving_tips') ?? true,
      monthlyCO2Goal: prefs.getDouble('monthly_co2_goal') ?? 20.0,
      hasVehicle: true, // 항상 차량 등록 상태
      vehiclePlateNumber: prefs.getString('vehicle_plate_number') ?? '12가 3456',
    );
  }

  /// 설정 저장
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('user_name', state.userName);
    await prefs.setString('user_email', state.userEmail);
    await prefs.setString('vehicle_model', state.vehicleModel);
    await prefs.setInt('fuel_type', state.fuelType.index);
    await prefs.setInt('vehicle_size', state.vehicleSize.index);
    await prefs.setBool('push_notifications', state.pushNotifications);
    await prefs.setBool('eco_driving_tips', state.ecoDrivingTips);
    await prefs.setDouble('monthly_co2_goal', state.monthlyCO2Goal);
    await prefs.setBool('has_vehicle', state.hasVehicle);
    if (state.vehiclePlateNumber != null) {
      await prefs.setString('vehicle_plate_number', state.vehiclePlateNumber!);
    }
  }

  /// 사용자 이름 변경
  Future<void> setUserName(String name) async {
    state = state.copyWith(userName: name);
    await _saveSettings();
  }

  /// 사용자 이메일 변경
  Future<void> setUserEmail(String email) async {
    state = state.copyWith(userEmail: email);
    await _saveSettings();
  }

  /// 차량 모델 변경
  Future<void> setVehicleModel(String model) async {
    state = state.copyWith(vehicleModel: model);
    await _saveSettings();
  }

  /// 연료 타입 변경
  Future<void> setFuelType(FuelType type) async {
    state = state.copyWith(fuelType: type);
    await _saveSettings();
  }

  /// 차량 크기 변경
  Future<void> setVehicleSize(VehicleSize size) async {
    state = state.copyWith(vehicleSize: size);
    await _saveSettings();
  }

  /// 푸시 알림 설정 변경
  Future<void> setPushNotifications(bool enabled) async {
    state = state.copyWith(pushNotifications: enabled);
    await _saveSettings();
  }

  /// 에코 드라이빙 팁 설정 변경
  Future<void> setEcoDrivingTips(bool enabled) async {
    state = state.copyWith(ecoDrivingTips: enabled);
    await _saveSettings();
  }

  /// 월간 CO2 목표 변경
  Future<void> setMonthlyCO2Goal(double goal) async {
    state = state.copyWith(monthlyCO2Goal: goal);
    await _saveSettings();
  }

  /// 차량 등록
  Future<void> registerVehicle({
    required String model,
    required String plateNumber,
    required FuelType fuelType,
    required VehicleSize vehicleSize,
  }) async {
    state = state.copyWith(
      hasVehicle: true,
      vehicleModel: model,
      vehiclePlateNumber: plateNumber,
      fuelType: fuelType,
      vehicleSize: vehicleSize,
    );
    await _saveSettings();
  }

  /// 차량 등록 해제
  Future<void> unregisterVehicle() async {
    state = state.copyWith(
      hasVehicle: false,
      vehicleModel: '',
      vehiclePlateNumber: null,
    );
    await _saveSettings();
  }

  /// 온보딩 완료 초기화 (개발용)
  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', false);
  }
}

/// Settings StateNotifierProvider
final settingsProvider =
    StateNotifierProvider<SettingsNotifier, UserSettings>((ref) {
  return SettingsNotifier();
});
