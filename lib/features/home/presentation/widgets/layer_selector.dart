import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';

/// 레이어 타입 정의
enum MapLayerType {
  parks,           // 공원
  culturalAssets,  // 문화재
  floodMap,        // 침수지도
  biotope,         // 비오톱
  airQuality,      // 대기질
  temperature,     // 기온
  precipitation,   // 강수량
  traffic,         // 교통정보
}

/// 레이어 정보
class LayerInfo {
  final MapLayerType type;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final bool isAvailable;

  const LayerInfo({
    required this.type,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.isAvailable = true,
  });
}

/// 레이어 데이터
const List<LayerInfo> availableLayers = [
  LayerInfo(
    type: MapLayerType.parks,
    name: '공원',
    description: '경기도 내 공원 위치',
    icon: Icons.park_outlined,
    color: Color(0xFF4CAF50),
  ),
  LayerInfo(
    type: MapLayerType.culturalAssets,
    name: '문화재',
    description: '지정 문화재 위치',
    icon: Icons.account_balance_outlined,
    color: Color(0xFFFF9800),
  ),
  LayerInfo(
    type: MapLayerType.floodMap,
    name: '침수지도',
    description: '침수 위험 지역',
    icon: Icons.water_outlined,
    color: Color(0xFF2196F3),
  ),
  LayerInfo(
    type: MapLayerType.biotope,
    name: '비오톱',
    description: '생태계 보전 지역',
    icon: Icons.eco_outlined,
    color: Color(0xFF8BC34A),
  ),
  LayerInfo(
    type: MapLayerType.airQuality,
    name: '대기질',
    description: '실시간 대기질 지수',
    icon: Icons.air_outlined,
    color: Color(0xFF9C27B0),
  ),
  LayerInfo(
    type: MapLayerType.temperature,
    name: '기온',
    description: '현재 기온 분포',
    icon: Icons.thermostat_outlined,
    color: Color(0xFFE91E63),
  ),
  LayerInfo(
    type: MapLayerType.precipitation,
    name: '강수량',
    description: '강수량 정보',
    icon: Icons.water_drop_outlined,
    color: Color(0xFF00BCD4),
  ),
  LayerInfo(
    type: MapLayerType.traffic,
    name: '교통정보',
    description: '실시간 교통 상황',
    icon: Icons.traffic_outlined,
    color: Color(0xFFF44336),
  ),
];

/// 활성화된 레이어 상태 관리
class ActiveLayersNotifier extends StateNotifier<Set<MapLayerType>> {
  ActiveLayersNotifier() : super({});

  void toggleLayer(MapLayerType type) {
    if (state.contains(type)) {
      state = Set.from(state)..remove(type);
    } else {
      state = Set.from(state)..add(type);
    }
  }

  void clearAll() {
    state = {};
  }

  bool isActive(MapLayerType type) => state.contains(type);
}

final activeLayersProvider =
    StateNotifierProvider<ActiveLayersNotifier, Set<MapLayerType>>((ref) {
  return ActiveLayersNotifier();
});

/// 레이어 선택 패널
class LayerSelectorPanel extends ConsumerStatefulWidget {
  final VoidCallback onClose;

  const LayerSelectorPanel({
    super.key,
    required this.onClose,
  });

  @override
  ConsumerState<LayerSelectorPanel> createState() => _LayerSelectorPanelState();
}

class _LayerSelectorPanelState extends ConsumerState<LayerSelectorPanel> {
  bool _isClimateExpanded = true;
  bool _isEnvironmentExpanded = true;
  bool _isTrafficExpanded = false;

  @override
  Widget build(BuildContext context) {
    final activeLayers = ref.watch(activeLayersProvider);
    final layersNotifier = ref.read(activeLayersProvider.notifier);

    return Container(
      width: 280,
      constraints: const BoxConstraints(maxHeight: 420),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 헤더
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(Icons.layers, color: AppColors.primary, size: 22),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    '지도 레이어',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (activeLayers.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      HapticService.light();
                      layersNotifier.clearAll();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '초기화',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // 레이어 목록
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // 기후 정보 섹션
                  _buildExpandableSection(
                    title: '기후 정보',
                    icon: Icons.wb_sunny_outlined,
                    isExpanded: _isClimateExpanded,
                    onToggle: () => setState(() => _isClimateExpanded = !_isClimateExpanded),
                    children: [
                      _buildLayerTile(
                        availableLayers[4], // 대기질
                        activeLayers.contains(MapLayerType.airQuality),
                        () => layersNotifier.toggleLayer(MapLayerType.airQuality),
                      ),
                      _buildLayerTile(
                        availableLayers[5], // 기온
                        activeLayers.contains(MapLayerType.temperature),
                        () => layersNotifier.toggleLayer(MapLayerType.temperature),
                      ),
                      _buildLayerTile(
                        availableLayers[6], // 강수량
                        activeLayers.contains(MapLayerType.precipitation),
                        () => layersNotifier.toggleLayer(MapLayerType.precipitation),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // 환경 정보 섹션
                  _buildExpandableSection(
                    title: '환경 정보',
                    icon: Icons.eco_outlined,
                    isExpanded: _isEnvironmentExpanded,
                    onToggle: () => setState(() => _isEnvironmentExpanded = !_isEnvironmentExpanded),
                    children: [
                      _buildLayerTile(
                        availableLayers[0], // 공원
                        activeLayers.contains(MapLayerType.parks),
                        () => layersNotifier.toggleLayer(MapLayerType.parks),
                      ),
                      _buildLayerTile(
                        availableLayers[1], // 문화재
                        activeLayers.contains(MapLayerType.culturalAssets),
                        () => layersNotifier.toggleLayer(MapLayerType.culturalAssets),
                      ),
                      _buildLayerTile(
                        availableLayers[2], // 침수지도
                        activeLayers.contains(MapLayerType.floodMap),
                        () => layersNotifier.toggleLayer(MapLayerType.floodMap),
                      ),
                      _buildLayerTile(
                        availableLayers[3], // 비오톱
                        activeLayers.contains(MapLayerType.biotope),
                        () => layersNotifier.toggleLayer(MapLayerType.biotope),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // 교통 정보 섹션
                  _buildExpandableSection(
                    title: '교통 정보',
                    icon: Icons.directions_car_outlined,
                    isExpanded: _isTrafficExpanded,
                    onToggle: () => setState(() => _isTrafficExpanded = !_isTrafficExpanded),
                    children: [
                      _buildLayerTile(
                        availableLayers[7], // 교통정보
                        activeLayers.contains(MapLayerType.traffic),
                        () => layersNotifier.toggleLayer(MapLayerType.traffic),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 하단 정보
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '경기 기후플랫폼 API 데이터',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '실시간',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableSection({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required VoidCallback onToggle,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.surfaceVariant),
      ),
      child: Column(
        children: [
          // 섹션 헤더
          GestureDetector(
            onTap: () {
              HapticService.selection();
              onToggle();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isExpanded ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(11),
                  bottom: isExpanded ? Radius.zero : const Radius.circular(11),
                ),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 섹션 내용
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(children: children),
            ),
            crossFadeState: isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  Widget _buildLayerTile(LayerInfo layer, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticService.light();
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? layer.color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isActive ? layer.color : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                layer.icon,
                size: 16,
                color: isActive ? Colors.white : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    layer.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      color: isActive ? layer.color : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    layer.description,
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: isActive ? layer.color : Colors.transparent,
                border: Border.all(
                  color: isActive ? layer.color : AppColors.textSecondary.withValues(alpha: 0.3),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: isActive
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
