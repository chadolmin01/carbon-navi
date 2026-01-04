import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/emission_factors.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/floating_overlay_service.dart';
import '../../../../features/overlay/presentation/widgets/floating_overlay_widget.dart';
import '../../../../shared/widgets/tutorial_overlay.dart';
import '../providers/settings_provider.dart';

/// 설정 페이지
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 헤더
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  '설정',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 프로필 섹션
              _buildProfileSection(context, ref, settings),

              const SizedBox(height: 16),

              // 차량 정보 섹션
              _buildSectionCard(
                context,
                title: '차량 정보',
                children: [
                  _buildSettingTile(
                    context,
                    icon: Icons.directions_car,
                    iconColor: AppColors.carColor,
                    title: '내 차량',
                    subtitle: settings.vehicleModel,
                    onTap: () => _showVehicleModelDialog(context, ref, settings),
                  ),
                  _buildSettingTile(
                    context,
                    icon: Icons.local_gas_station,
                    iconColor: AppColors.warning,
                    title: '연료 타입',
                    subtitle: settings.fuelTypeName,
                    onTap: () => _showFuelTypeDialog(context, ref, settings),
                  ),
                  _buildSettingTile(
                    context,
                    icon: Icons.straighten,
                    iconColor: AppColors.primary,
                    title: '차량 크기',
                    subtitle: settings.vehicleSizeName,
                    onTap: () => _showVehicleSizeDialog(context, ref, settings),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 알림 설정
              _buildSectionCard(
                context,
                title: '알림',
                children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.notifications,
                    iconColor: AppColors.secondary,
                    title: '푸시 알림',
                    subtitle: '포인트 적립 및 이벤트 알림',
                    value: settings.pushNotifications,
                    onChanged: (value) {
                      ref.read(settingsProvider.notifier).setPushNotifications(value);
                    },
                  ),
                  _buildSwitchTile(
                    context,
                    icon: Icons.eco,
                    iconColor: AppColors.success,
                    title: '에코 드라이빙 팁',
                    subtitle: '저탄소 주행 팁 알림',
                    value: settings.ecoDrivingTips,
                    onChanged: (value) {
                      ref.read(settingsProvider.notifier).setEcoDrivingTips(value);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 목표 설정
              _buildSectionCard(
                context,
                title: '목표',
                children: [
                  _buildSettingTile(
                    context,
                    icon: Icons.flag,
                    iconColor: AppColors.accent,
                    title: '월간 CO₂ 절감 목표',
                    subtitle: '${settings.monthlyCO2Goal.toStringAsFixed(0)}kg',
                    onTap: () => _showCO2GoalDialog(context, ref, settings),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 앱 정보
              _buildSectionCard(
                context,
                title: '앱 정보',
                children: [
                  _buildSettingTile(
                    context,
                    icon: Icons.info_outline,
                    iconColor: AppColors.textSecondary,
                    title: '앱 버전',
                    subtitle: 'v1.0.0 (해커톤 MVP)',
                    showArrow: false,
                  ),
                  _buildSettingTile(
                    context,
                    icon: Icons.description_outlined,
                    iconColor: AppColors.textSecondary,
                    title: '이용약관',
                    onTap: () => _showInfoDialog(context, '이용약관', '서비스 이용약관 내용이 여기에 표시됩니다.'),
                  ),
                  _buildSettingTile(
                    context,
                    icon: Icons.privacy_tip_outlined,
                    iconColor: AppColors.textSecondary,
                    title: '개인정보처리방침',
                    onTap: () => _showInfoDialog(context, '개인정보처리방침', '개인정보처리방침 내용이 여기에 표시됩니다.'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 플로팅 오버레이
              _buildOverlaySection(context, ref),

              const SizedBox(height: 16),

              // 개발 옵션
              _buildSectionCard(
                context,
                title: '개발 옵션',
                children: [
                  _buildSettingTile(
                    context,
                    icon: Icons.refresh,
                    iconColor: AppColors.error,
                    title: '온보딩 다시 보기',
                    subtitle: '앱 재시작 시 온보딩 표시',
                    onTap: () async {
                      await ref.read(settingsProvider.notifier).resetOnboarding();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('앱을 다시 시작하면 온보딩이 표시됩니다'),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            margin: const EdgeInsets.all(16),
                          ),
                        );
                      }
                    },
                  ),
                  _buildSettingTile(
                    context,
                    icon: Icons.help_outline,
                    iconColor: AppColors.primary,
                    title: '튜토리얼 다시 보기',
                    subtitle: '홈 화면 가이드 다시 보기',
                    onTap: () async {
                      final controller = TutorialController();
                      await controller.resetTutorial();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('홈으로 이동하면 튜토리얼이 시작됩니다'),
                            backgroundColor: AppColors.primary,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            margin: const EdgeInsets.all(16),
                          ),
                        );
                        // 홈으로 이동
                        context.go(AppRoutes.home);
                      }
                    },
                  ),
                ],
              ),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlaySection(BuildContext context, WidgetRef ref) {
    // 웹/데스크톱에서는 미리보기 모드
    if (kIsWeb) {
      return _buildSectionCard(
        context,
        title: '플로팅 오버레이 (미리보기)',
        children: [
          _buildSettingTile(
            context,
            icon: Icons.visibility,
            iconColor: AppColors.primary,
            title: '오버레이 UI 미리보기',
            subtitle: '웹에서 오버레이 디자인 확인',
            onTap: () => _showOverlayPreviewDialog(context),
          ),
          _buildSettingTile(
            context,
            icon: Icons.help_outline,
            iconColor: AppColors.textSecondary,
            title: '안내',
            subtitle: '실제 플로팅은 Android에서만 지원됩니다',
            showArrow: false,
          ),
        ],
      );
    }

    // Android에서는 실제 오버레이 기능
    final overlayService = FloatingOverlayService();

    return FutureBuilder<bool>(
      future: overlayService.getOverlayEnabled(),
      builder: (context, snapshot) {
        final isEnabled = snapshot.data ?? false;

        return _buildSectionCard(
          context,
          title: '플로팅 오버레이',
          children: [
            _buildSwitchTile(
              context,
              icon: Icons.picture_in_picture_alt,
              iconColor: AppColors.primary,
              title: '플로팅 버튼 표시',
              subtitle: '다른 앱 위에 나무 상태 표시',
              value: isEnabled,
              onChanged: (value) async {
                if (value) {
                  // 오버레이 활성화
                  final success = await overlayService.showOverlay();
                  if (success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('플로팅 오버레이가 활성화되었습니다'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  } else if (!success && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('오버레이 권한을 허용해주세요'),
                        backgroundColor: AppColors.warning,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  }
                } else {
                  // 오버레이 비활성화
                  await overlayService.hideOverlay();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('플로팅 오버레이가 비활성화되었습니다'),
                        backgroundColor: AppColors.textSecondary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  }
                }
                // UI 갱신
                ref.invalidate(settingsProvider);
              },
            ),
            _buildSettingTile(
              context,
              icon: Icons.help_outline,
              iconColor: AppColors.textSecondary,
              title: '사용 방법',
              subtitle: '탭: 확장/축소, 더블탭: 앱 열기',
              showArrow: false,
            ),
          ],
        );
      },
    );
  }

  void _showOverlayPreviewDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => const _DraggableOverlayPreviewDialog(),
    );
  }

  Widget _buildProfileSection(BuildContext context, WidgetRef ref, UserSettings settings) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: AppDecorations.softCard,
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 36,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.userName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  settings.userEmail,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20),
              color: AppColors.primary,
              onPressed: () => _showProfileEditDialog(context, ref, settings),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: AppDecorations.softCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    bool showArrow = true,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            )
          : null,
      trailing: showArrow
          ? Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: AppColors.textTertiary,
            )
          : null,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            )
          : null,
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.primary,
    );
  }

  void _showProfileEditDialog(BuildContext context, WidgetRef ref, UserSettings settings) {
    final nameController = TextEditingController(text: settings.userName);
    final emailController = TextEditingController(text: settings.userEmail);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('프로필 편집'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: '이름',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: '이메일',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).setUserName(nameController.text);
              ref.read(settingsProvider.notifier).setUserEmail(emailController.text);
              Navigator.pop(context);
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );
  }

  void _showVehicleModelDialog(BuildContext context, WidgetRef ref, UserSettings settings) {
    final controller = TextEditingController(text: settings.vehicleModel);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('차량 모델'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '차량 모델명',
            hintText: '예: 현대 아반떼 CN7',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).setVehicleModel(controller.text);
              Navigator.pop(context);
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );
  }

  void _showFuelTypeDialog(BuildContext context, WidgetRef ref, UserSettings settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('연료 타입'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: FuelType.values.map((type) {
            final name = _getFuelTypeName(type);
            return RadioListTile<FuelType>(
              title: Text(name),
              value: type,
              groupValue: settings.fuelType,
              onChanged: (value) {
                if (value != null) {
                  ref.read(settingsProvider.notifier).setFuelType(value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showVehicleSizeDialog(BuildContext context, WidgetRef ref, UserSettings settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('차량 크기'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: VehicleSize.values.map((size) {
            final name = _getVehicleSizeName(size);
            return RadioListTile<VehicleSize>(
              title: Text(name),
              value: size,
              groupValue: settings.vehicleSize,
              onChanged: (value) {
                if (value != null) {
                  ref.read(settingsProvider.notifier).setVehicleSize(value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showCO2GoalDialog(BuildContext context, WidgetRef ref, UserSettings settings) {
    double goal = settings.monthlyCO2Goal;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('월간 CO₂ 절감 목표'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${goal.toStringAsFixed(0)}kg',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 16),
              Slider(
                value: goal,
                min: 5,
                max: 50,
                divisions: 9,
                activeColor: AppColors.accent,
                onChanged: (value) {
                  setState(() {
                    goal = value;
                  });
                },
              ),
              Text(
                '매월 ${goal.toStringAsFixed(0)}kg의 CO₂를 절감하는 것이 목표입니다',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('취소'),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(settingsProvider.notifier).setMonthlyCO2Goal(goal);
                Navigator.pop(context);
              },
              child: const Text('저장'),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  String _getFuelTypeName(FuelType type) {
    switch (type) {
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

  String _getVehicleSizeName(VehicleSize size) {
    switch (size) {
      case VehicleSize.small:
        return '소형';
      case VehicleSize.medium:
        return '중형';
      case VehicleSize.large:
        return '대형/SUV';
    }
  }
}

/// 가상 지도 배경 위젯 (네비게이션 앱 시뮬레이션)
class _FakeMapBackground extends StatelessWidget {
  const _FakeMapBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        // 지도 스타일 배경색
        color: Color(0xFFF5F5DC), // 베이지색 (지도 기본)
      ),
      child: CustomPaint(
        painter: _FakeMapPainter(),
        size: Size.infinite,
      ),
    );
  }
}

/// 가상 지도 그리기
class _FakeMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 도로 색상
    final roadPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    // 주요 도로 (더 굵게)
    final mainRoadPaint = Paint()
      ..color = const Color(0xFFFFE082) // 노란색 주요 도로
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    // 경로 라인 (파란색)
    final routePaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    // 건물 색상
    final buildingPaint = Paint()
      ..color = const Color(0xFFE0E0E0)
      ..style = PaintingStyle.fill;

    // 공원/녹지
    final parkPaint = Paint()
      ..color = const Color(0xFFC8E6C9)
      ..style = PaintingStyle.fill;

    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // 녹지 영역 그리기
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(20, centerY - 100, 80, 120),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 100, centerY + 50, 90, 80),
        const Radius.circular(8),
      ),
      parkPaint,
    );

    // 건물들 그리기
    final buildings = [
      Rect.fromLTWH(120, 80, 60, 50),
      Rect.fromLTWH(200, 90, 80, 40),
      Rect.fromLTWH(50, centerY + 60, 50, 70),
      Rect.fromLTWH(size.width - 180, 100, 70, 55),
      Rect.fromLTWH(size.width - 90, centerY - 50, 60, 45),
      Rect.fromLTWH(centerX - 40, centerY + 100, 90, 60),
      Rect.fromLTWH(centerX + 80, centerY - 80, 55, 50),
    ];

    for (final building in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(building, const Radius.circular(4)),
        buildingPaint,
      );
    }

    // 주요 도로 (가로)
    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      mainRoadPaint,
    );

    // 주요 도로 (세로)
    canvas.drawLine(
      Offset(centerX, 0),
      Offset(centerX, size.height),
      mainRoadPaint,
    );

    // 보조 도로들
    canvas.drawLine(
      Offset(0, centerY - 150),
      Offset(size.width, centerY - 150),
      roadPaint,
    );
    canvas.drawLine(
      Offset(0, centerY + 180),
      Offset(size.width, centerY + 180),
      roadPaint,
    );
    canvas.drawLine(
      Offset(centerX - 120, 0),
      Offset(centerX - 120, size.height),
      roadPaint,
    );
    canvas.drawLine(
      Offset(centerX + 130, 0),
      Offset(centerX + 130, size.height),
      roadPaint,
    );

    // 경로 라인 (출발지 -> 도착지)
    final routePath = Path()
      ..moveTo(centerX - 120, size.height - 100)
      ..lineTo(centerX - 120, centerY)
      ..lineTo(centerX, centerY)
      ..lineTo(centerX, centerY - 150)
      ..lineTo(centerX + 130, centerY - 150);

    canvas.drawPath(routePath, routePaint);

    // 현재 위치 마커
    final currentPosPaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..style = PaintingStyle.fill;
    final currentPosOutline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(
      Offset(centerX - 120, centerY + 100),
      12,
      currentPosPaint,
    );
    canvas.drawCircle(
      Offset(centerX - 120, centerY + 100),
      12,
      currentPosOutline,
    );

    // 도착지 마커
    final destPaint = Paint()
      ..color = const Color(0xFFEF4444)
      ..style = PaintingStyle.fill;

    // 도착지 핀
    final pinPath = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(centerX + 130, centerY - 165),
        radius: 10,
      ));
    canvas.drawPath(pinPath, destPaint);
    canvas.drawPath(pinPath, currentPosOutline);

    // 핀 삼각형
    final trianglePath = Path()
      ..moveTo(centerX + 130 - 6, centerY - 158)
      ..lineTo(centerX + 130, centerY - 145)
      ..lineTo(centerX + 130 + 6, centerY - 158)
      ..close();
    canvas.drawPath(trianglePath, destPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 드래그 가능한 플로팅 오버레이 미리보기 다이얼로그
class _DraggableOverlayPreviewDialog extends StatefulWidget {
  const _DraggableOverlayPreviewDialog();

  @override
  State<_DraggableOverlayPreviewDialog> createState() =>
      _DraggableOverlayPreviewDialogState();
}

class _DraggableOverlayPreviewDialogState
    extends State<_DraggableOverlayPreviewDialog> {
  // 플로팅 버튼 위치
  double _posX = 0;
  double _posY = 0;
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;

    // 초기 위치 설정 (우측 하단)
    if (!_initialized) {
      _posX = size.width - 230;
      _posY = size.height - 400;
      _initialized = true;
    }

    return Stack(
      children: [
        // 가상 지도 배경
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const _FakeMapBackground(),
          ),
        ),
        // 상단 네비게이션 바 (가상)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildFakeNavBar(context, padding),
        ),
        // 하단 경로 정보 (가상)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildFakeRouteInfo(),
        ),
        // 드래그 가능한 플로팅 오버레이
        Positioned(
          left: _posX,
          top: _posY,
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _posX += details.delta.dx;
                _posY += details.delta.dy;
                // 화면 경계 제한
                _posX = _posX.clamp(0, size.width - 220);
                _posY = _posY.clamp(padding.top + 80, size.height - 350);
              });
            },
            child: FloatingOverlayPreview(
              position: Offset(_posX, _posY),
              screenSize: size,
              enableDemoMode: true,  // 데모 모드: 더블탭으로 분위기 상태 테스트
            ),
          ),
        ),
        // 안내 텍스트
        Positioned(
          top: padding.top + 70,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.touch_app, color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text(
                    '버튼을 드래그해서 이동 | 배경 탭하면 닫힘',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFakeNavBar(BuildContext context, EdgeInsets padding) {
    return Container(
      padding: EdgeInsets.only(
        top: padding.top + 8,
        left: 16,
        right: 16,
        bottom: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.arrow_back, size: 20, color: Color(0xFF64748B)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '강남역',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  '서울특별시 강남구 강남대로 396',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                const Icon(Icons.more_vert, size: 20, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  Widget _buildFakeRouteInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '추천',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '25분',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      '12.3km · 도착 오후 3:45',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF3B82F6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.navigation, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  '안내 시작',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
