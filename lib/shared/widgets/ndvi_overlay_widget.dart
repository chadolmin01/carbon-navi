import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';
import '../data/ndvi_mock_data.dart';

/// NDVI 히트맵 오버레이 위젯
class NdviOverlayWidget extends StatelessWidget {
  final bool isVisible;
  final double opacity;

  const NdviOverlayWidget({
    super.key,
    this.isVisible = true,
    this.opacity = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    return PolygonLayer(
      polygons: NdviMockData.zones.map((zone) {
        final points = zone.polygon.map((coord) {
          return LatLng(coord[1], coord[0]); // [lng, lat] -> LatLng(lat, lng)
        }).toList();

        return Polygon(
          points: points,
          color: Color(zone.colorValue).withValues(alpha: opacity),
          borderColor: Color(zone.colorValue).withValues(alpha: opacity + 0.2),
          borderStrokeWidth: 2,
          isFilled: true,
        );
      }).toList(),
    );
  }
}

/// NDVI 레이어 토글 스위치 위젯
class NdviLayerToggle extends StatelessWidget {
  final bool isEnabled;
  final VoidCallback onToggle;
  final VoidCallback onLegendTap;

  const NdviLayerToggle({
    super.key,
    required this.isEnabled,
    required this.onToggle,
    required this.onLegendTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 위성 아이콘
          Icon(
            Icons.satellite_alt,
            size: 18,
            color: isEnabled ? AppColors.success : AppColors.textTertiary,
          ),
          const SizedBox(width: 8),

          // 라벨
          Text(
            '기후위성',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isEnabled ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),

          // 토글 스위치
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isEnabled ? AppColors.success : AppColors.divider,
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: isEnabled ? Alignment.centerRight : Alignment.centerLeft,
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
          const SizedBox(width: 8),

          // 범례 아이콘
          GestureDetector(
            onTap: onLegendTap,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.info_outline,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// NDVI 범례 팝업
class NdviLegendPopup extends StatelessWidget {
  final VoidCallback onClose;

  const NdviLegendPopup({
    super.key,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.satellite_alt, size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Text(
                    '기후위성 NDVI 범례',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onClose,
                child: Icon(Icons.close, size: 18, color: AppColors.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 설명
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'NDVI(정규식생지수)는 위성 영상으로 측정한 녹지 밀도입니다. 녹지가 많을수록 열섬 효과가 줄어 CO₂ 배출에 간접 영향을 줍니다.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 범례 항목들
          _buildLegendItem(0xFF4CAF50, '높음 (NDVI ≥ 0.5)', '녹지 풍부 → CO₂ 감소 기대'),
          const SizedBox(height: 8),
          _buildLegendItem(0xFF8BC34A, '양호 (0.3~0.5)', '적당한 녹지 → 보통 환경'),
          const SizedBox(height: 8),
          _buildLegendItem(0xFFFFEB3B, '보통 (0.15~0.3)', '녹지 부족 → 열섬 주의'),
          const SizedBox(height: 8),
          _buildLegendItem(0xFFFF9800, '낮음 (0.05~0.15)', '열섬 영향 → CO₂ +10~15%'),
          const SizedBox(height: 8),
          _buildLegendItem(0xFFF44336, '매우 낮음 (<0.05)', '심한 열섬 → CO₂ +15~25%'),

          const SizedBox(height: 12),

          // 출처
          Row(
            children: [
              Icon(Icons.info, size: 12, color: AppColors.textTertiary),
              const SizedBox(width: 4),
              Text(
                '데이터: 경기기후위성 플랫폼 (Mock)',
                style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(int colorValue, String label, String description) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: Color(colorValue),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Color(colorValue).withValues(alpha: 0.3)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// NDVI 존 정보 카드 (지도에서 존 탭했을 때)
class NdviZoneInfoCard extends StatelessWidget {
  final NdviZone zone;
  final VoidCallback onClose;

  const NdviZoneInfoCard({
    super.key,
    required this.zone,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = zone.co2ImpactPercent < 0;

    return Container(
      width: 260,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Color(zone.colorValue),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  zone.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onClose,
                child: Icon(Icons.close, size: 16, color: AppColors.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // NDVI 값
          Row(
            children: [
              _buildInfoChip('NDVI', zone.ndviValue.toStringAsFixed(2), AppColors.primary),
              const SizedBox(width: 8),
              _buildInfoChip('등급', zone.grade, Color(zone.colorValue)),
            ],
          ),
          const SizedBox(height: 10),

          // 설명
          Text(
            zone.description,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),

          // CO2 영향
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isPositive ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  isPositive ? Icons.trending_down : Icons.trending_up,
                  size: 18,
                  color: isPositive ? AppColors.success : AppColors.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isPositive
                        ? 'CO₂ ${zone.co2ImpactPercent.abs().toStringAsFixed(0)}% 감소 예상'
                        : 'CO₂ +${zone.co2ImpactPercent.toStringAsFixed(0)}% 추가 예상',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isPositive ? AppColors.success : AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 기후위성 영향 ExpansionTile 위젯 (Result Panel용)
class ClimateImpactTile extends StatelessWidget {
  final List<NdviZone> affectedZones;
  final bool initiallyExpanded;

  const ClimateImpactTile({
    super.key,
    required this.affectedZones,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final impact = NdviMockData.calculateRouteImpact(affectedZones);
    final avgNdvi = impact['avgNdvi'] as double;
    final totalCo2Impact = impact['totalCo2Impact'] as double;
    final isPositive = totalCo2Impact < 0;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.satellite_alt,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          title: const Text(
            '기후위성 영향 분석',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            affectedZones.isEmpty
                ? '분석 데이터 없음'
                : '${affectedZones.length}개 구간 분석 완료',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          children: [
            // 요약 카드
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryItem(
                          '평균 NDVI',
                          avgNdvi.toStringAsFixed(2),
                          _getNdviColor(avgNdvi),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: AppColors.divider,
                      ),
                      Expanded(
                        child: _buildSummaryItem(
                          'CO₂ 보정',
                          '${isPositive ? '' : '+'}${totalCo2Impact.toStringAsFixed(0)}%',
                          isPositive ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 분석 결과
            if (affectedZones.isNotEmpty) ...[
              Text(
                impact['summary'] as String,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                impact['recommendation'] as String,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),

              // 구간별 상세
              ...affectedZones.take(3).map((zone) => _buildZoneItem(zone)),

              if (affectedZones.length > 3)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '외 ${affectedZones.length - 3}개 구간',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
            ] else ...[
              Text(
                '이 경로는 NDVI 분석 데이터가 없는 구간입니다.\n일반적인 CO₂ 배출량이 적용됩니다.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],

            const SizedBox(height: 12),

            // 데이터 출처
            Row(
              children: [
                Icon(Icons.info_outline, size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Text(
                  '데이터: 경기기후위성 플랫폼 NDVI (간접 영향 추정)',
                  style: TextStyle(fontSize: 10, color: AppColors.textTertiary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildZoneItem(NdviZone zone) {
    final isPositive = zone.co2ImpactPercent < 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: Color(zone.colorValue),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              zone.name,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          Text(
            'NDVI ${zone.ndviValue.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: (isPositive ? AppColors.success : AppColors.error).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${isPositive ? '' : '+'}${zone.co2ImpactPercent.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isPositive ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getNdviColor(double ndvi) {
    if (ndvi >= 0.5) return const Color(0xFF4CAF50);
    if (ndvi >= 0.3) return const Color(0xFF8BC34A);
    if (ndvi >= 0.15) return const Color(0xFFFFEB3B);
    if (ndvi >= 0.05) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }
}
