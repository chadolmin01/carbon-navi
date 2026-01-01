import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/services/gg_climate_api_service.dart';
import '../../core/theme/app_theme.dart';

/// CO2 기후 레이어 타입 (핵심 4개로 단순화)
enum CarbonLayerType {
  transportEmission, // 수송 탄소배출량 (도로)
  carbonAbsorption, // 비오톱 탄소흡수량
  park, // 공원 (녹지)
  forestAbsorption, // 산림 탄소흡수량
}

/// 레이어 타입 확장
extension CarbonLayerTypeExtension on CarbonLayerType {
  String get displayName {
    switch (this) {
      case CarbonLayerType.transportEmission:
        return '수송배출';
      case CarbonLayerType.carbonAbsorption:
        return '탄소흡수';
      case CarbonLayerType.park:
        return '공원';
      case CarbonLayerType.forestAbsorption:
        return '산림흡수';
    }
  }

  String get description {
    switch (this) {
      case CarbonLayerType.transportEmission:
        return '도로별 CO2 배출량';
      case CarbonLayerType.carbonAbsorption:
        return '비오톱 CO2 흡수량';
      case CarbonLayerType.park:
        return '녹지 공원 현황';
      case CarbonLayerType.forestAbsorption:
        return '산림 CO2 흡수량';
    }
  }

  IconData get icon {
    switch (this) {
      case CarbonLayerType.transportEmission:
        return Icons.directions_car;
      case CarbonLayerType.carbonAbsorption:
        return Icons.eco;
      case CarbonLayerType.park:
        return Icons.park;
      case CarbonLayerType.forestAbsorption:
        return Icons.forest;
    }
  }

  Color get color {
    switch (this) {
      case CarbonLayerType.transportEmission:
        return const Color(0xFFE53935); // 빨강 (배출)
      case CarbonLayerType.carbonAbsorption:
        return const Color(0xFF43A047); // 초록 (흡수)
      case CarbonLayerType.park:
        return const Color(0xFF66BB6A); // 연초록
      case CarbonLayerType.forestAbsorption:
        return const Color(0xFF1B5E20); // 진초록
    }
  }

  bool get isEmission => this == CarbonLayerType.transportEmission;
}

/// CO2 기후 데이터 오버레이 위젯
class CarbonDataOverlay extends StatefulWidget {
  final bool isVisible;
  final CarbonLayerType layerType;
  final double opacity;

  const CarbonDataOverlay({
    super.key,
    this.isVisible = true,
    this.layerType = CarbonLayerType.park,
    this.opacity = 0.5,
  });

  @override
  State<CarbonDataOverlay> createState() => _CarbonDataOverlayState();
}

class _CarbonDataOverlayState extends State<CarbonDataOverlay> {
  GeoJsonResult? _data;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.isVisible) {
      _loadData();
    }
  }

  @override
  void didUpdateWidget(CarbonDataOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !oldWidget.isVisible) {
      _loadData();
    }
    if (widget.layerType != oldWidget.layerType) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      GeoJsonResult result;

      print('[CarbonDataOverlay] Loading layer: ${widget.layerType}');

      switch (widget.layerType) {
        case CarbonLayerType.transportEmission:
          result = await GgClimateApiService.getTransportCarbonEmission(
              maxFeatures: 150);
          break;
        case CarbonLayerType.carbonAbsorption:
          result = await GgClimateApiService.getBiotopCarbonAbsorption(
              maxFeatures: 150);
          break;
        case CarbonLayerType.park:
          result = await GgClimateApiService.getParks(maxFeatures: 200);
          break;
        case CarbonLayerType.forestAbsorption:
          result = await GgClimateApiService.getForestCarbonAbsorption(
              maxFeatures: 150);
          break;
      }

      print('[CarbonDataOverlay] Loaded ${result.features.length} features, success: ${result.isSuccess}');

      if (result.features.isNotEmpty) {
        final firstFeature = result.features.first;
        final coords = firstFeature.getAllPolygonCoordinates();
        if (coords.isNotEmpty && coords.first.isNotEmpty) {
          print('[CarbonDataOverlay] First coord: ${coords.first.first}');
        }
      }

      if (mounted) {
        setState(() {
          _data = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('[CarbonDataOverlay] Error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) return const SizedBox.shrink();
    if (_isLoading) return const SizedBox.shrink();
    if (_data == null || _data!.features.isEmpty) return const SizedBox.shrink();

    final polygons = <Polygon>[];

    for (final feature in _data!.features) {
      try {
        final allPolygons = feature.getAllPolygonCoordinates();
        if (allPolygons.isEmpty) continue;

        final color = _getFeatureColor(feature);

        for (final coords in allPolygons) {
          if (coords.isEmpty) continue;

          // NaN/Infinity 좌표 필터링
          final validCoords = coords.where((c) =>
              c.length >= 2 &&
              !c[0].isNaN &&
              !c[1].isNaN &&
              !c[0].isInfinite &&
              !c[1].isInfinite).toList();

          if (validCoords.length < 3) continue;

          final points = validCoords.map((c) => LatLng(c[0], c[1])).toList();

          polygons.add(Polygon(
            points: points,
            color: color.withValues(alpha: widget.opacity),
            borderColor: color.withValues(alpha: widget.opacity + 0.2),
            borderStrokeWidth: 1.5,
            isFilled: true,
          ));
        }
      } catch (e) {
        // 개별 피처 에러 무시하고 계속 진행
        continue;
      }
    }

    return PolygonLayer(polygons: polygons);
  }

  Color _getFeatureColor(GeoFeature feature) {
    switch (widget.layerType) {
      case CarbonLayerType.transportEmission:
        // 배출량 기반 색상 (빨강 그라데이션)
        final emission = feature.getDouble('anl_sum_ehqty') ?? 0;
        if (emission > 50) return const Color(0xFFB71C1C);
        if (emission > 20) return const Color(0xFFE53935);
        if (emission > 5) return const Color(0xFFEF5350);
        return const Color(0xFFE57373);

      case CarbonLayerType.carbonAbsorption:
        // 흡수량 기반 색상 (초록 그라데이션)
        final npp = feature.getDouble('biotop_whol_npp') ?? 0;
        if (npp > 100) return const Color(0xFF1B5E20);
        if (npp > 50) return const Color(0xFF2E7D32);
        if (npp > 10) return const Color(0xFF43A047);
        return const Color(0xFF66BB6A);

      case CarbonLayerType.park:
        // 공원 유형별 색상
        final category = feature.largeCategory;
        if (category.contains('자연')) return const Color(0xFF2E7D32);
        if (category.contains('조성')) return const Color(0xFF4CAF50);
        return const Color(0xFF66BB6A);

      case CarbonLayerType.forestAbsorption:
        // 산림 흡수량 기반
        final absorption = feature.getDouble('cbn_abpvl') ?? 0;
        if (absorption > 0.1) return const Color(0xFF1B5E20);
        if (absorption > 0.05) return const Color(0xFF2E7D32);
        return const Color(0xFF388E3C);
    }
  }
}

/// 통합 CO2 기후 레이어 선택기 위젯
class CarbonLayerSelector extends StatelessWidget {
  final CarbonLayerType selectedType;
  final bool isEnabled;
  final Function(CarbonLayerType) onTypeChanged;
  final VoidCallback onToggle;

  const CarbonLayerSelector({
    super.key,
    required this.selectedType,
    required this.isEnabled,
    required this.onTypeChanged,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더 + 토글
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: isEnabled
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.divider,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.layers,
                  size: 16,
                  color: isEnabled ? AppColors.primary : AppColors.textTertiary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'CO2 레이어',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isEnabled
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isEnabled ? AppColors.primary : AppColors.divider,
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment:
                        isEnabled ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (isEnabled) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // 레이어 타입 선택 (2x2 그리드)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: CarbonLayerType.values.map((type) {
                final isSelected = type == selectedType;
                return GestureDetector(
                  onTap: () => onTypeChanged(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 85,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? type.color.withValues(alpha: 0.15)
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? type.color : AppColors.divider,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          type.icon,
                          size: 18,
                          color: isSelected ? type.color : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          type.displayName,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected ? type.color : AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 10),

            // 범례 설명
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: selectedType.color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    selectedType.isEmission
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                    size: 12,
                    color: selectedType.color,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      selectedType.description,
                      style: TextStyle(
                        fontSize: 10,
                        color: selectedType.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 데이터 출처
            Row(
              children: [
                Icon(Icons.info_outline,
                    size: 10, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Text(
                  '경기기후 플랫폼 실시간 데이터',
                  style:
                      TextStyle(fontSize: 9, color: AppColors.textTertiary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// CO2 범례 (하단 표시용)
class CarbonLegend extends StatelessWidget {
  final CarbonLayerType layerType;

  const CarbonLegend({
    super.key,
    required this.layerType,
  });

  @override
  Widget build(BuildContext context) {
    final isEmission = layerType.isEmission;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isEmission ? '낮음' : '적음',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 8),
          Container(
            width: 80,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: LinearGradient(
                colors: isEmission
                    ? [
                        const Color(0xFFE57373),
                        const Color(0xFFE53935),
                        const Color(0xFFB71C1C),
                      ]
                    : [
                        const Color(0xFF81C784),
                        const Color(0xFF43A047),
                        const Color(0xFF1B5E20),
                      ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            isEmission ? '높음' : '많음',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
