import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';

/// 경로 비교 시트 - 지도 없이 경로 정보를 명확하게 표시
class RouteComparisonSheet extends ConsumerStatefulWidget {
  final String origin;
  final String destination;
  final VoidCallback onClose;
  final Function(String routeType, Map<String, dynamic> routeData) onStartNavigation;

  const RouteComparisonSheet({
    super.key,
    required this.origin,
    required this.destination,
    required this.onClose,
    required this.onStartNavigation,
  });

  @override
  ConsumerState<RouteComparisonSheet> createState() => _RouteComparisonSheetState();
}

class _RouteComparisonSheetState extends ConsumerState<RouteComparisonSheet> {
  int _selectedRouteIndex = 0;
  int _expandedRouteIndex = -1; // 확장된 경로 인덱스 (-1이면 모두 접힘)
  bool _isLoading = true;

  // 더미 경로 데이터
  late List<RouteOption> _routes;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    // 시뮬레이션: API 로딩
    await Future.delayed(const Duration(milliseconds: 800));

    setState(() {
      _routes = [
        RouteOption(
          type: 'eco',
          name: '친환경 추천',
          description: '대중교통 + 도보',
          duration: 42,
          distance: 12.3,
          co2Emission: 0.8,
          co2Saved: 2.4,
          cost: 1450,
          steps: [
            RouteStep(
              type: 'walk',
              description: '도보 5분',
              detail: '출발지 → 강남역 2번 출구',
              subSteps: [],
            ),
            RouteStep(
              type: 'subway',
              description: '지하철 2호선',
              detail: '강남역 → 을지로입구역 (25분)',
              lineColor: const Color(0xFF00A84D), // 2호선 초록
              subSteps: [
                SubStep(action: '승차', location: '강남역', platform: '2호선 을지로입구 방면'),
                SubStep(action: '이동', location: '7개역 이동', duration: '25분'),
                SubStep(action: '하차', location: '을지로입구역', platform: '3번 출구 방면'),
              ],
            ),
            RouteStep(
              type: 'walk',
              description: '도보 8분',
              detail: '을지로입구역 3번 출구 → 도착지',
              subSteps: [],
            ),
          ],
          tags: ['CO2 최소', '비용 저렴', '운동 효과'],
        ),
        RouteOption(
          type: 'fast',
          name: '빠른 경로',
          description: '자가용',
          duration: 28,
          distance: 14.5,
          co2Emission: 3.2,
          co2Saved: 0,
          cost: 4200,
          steps: [
            RouteStep(
              type: 'car',
              description: '자가용 이동',
              detail: '강남대로 → 테헤란로 → 을지로',
              subSteps: [
                SubStep(action: '출발', location: '강남대로 진입'),
                SubStep(action: '직진', location: '테헤란로 경유', duration: '15분'),
                SubStep(action: '우회전', location: '을지로 진입'),
                SubStep(action: '도착', location: '목적지 도착'),
              ],
            ),
          ],
          tags: ['최단 시간', '편리함'],
        ),
        RouteOption(
          type: 'balanced',
          name: '균형 경로',
          description: '버스 + 도보',
          duration: 35,
          distance: 13.1,
          co2Emission: 1.2,
          co2Saved: 2.0,
          cost: 1450,
          steps: [
            RouteStep(
              type: 'walk',
              description: '도보 3분',
              detail: '출발지 → 강남역 버스정류장',
              subSteps: [],
            ),
            RouteStep(
              type: 'bus',
              description: '버스 472번',
              detail: '강남역 → 명동입구 (20분)',
              lineColor: const Color(0xFF3B82F6), // 파랑 (간선)
              subSteps: [
                SubStep(action: '승차', location: '강남역 정류장', platform: '472번 명동 방면'),
                SubStep(action: '이동', location: '12개 정류장 이동', duration: '20분'),
                SubStep(action: '하차', location: '명동입구 정류장'),
              ],
            ),
            RouteStep(
              type: 'walk',
              description: '도보 5분',
              detail: '명동입구 → 도착지',
              subSteps: [],
            ),
          ],
          tags: ['시간 절약', '적당한 CO2'],
        ),
      ];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // 헤더
          _buildHeader(),

          // 출발지/도착지 요약
          _buildLocationSummary(),

          // 본문
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 경로 비교 카드들
                        Row(
                          children: [
                            const Text(
                              '경로 비교',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const Spacer(),
                            const Text(
                              '카드를 탭하면 상세 경로 표시',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 경로 옵션 카드들 (클릭 시 확장)
                        ...List.generate(_routes.length, (index) {
                          return _buildExpandableRouteCard(_routes[index], index);
                        }),

                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
          ),

          // 하단 버튼
          if (!_isLoading) _buildBottomButtons(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onClose,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back, size: 22),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Text(
              '경로 비교',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.eco, size: 14, color: Color(0xFF10B981)),
                const SizedBox(width: 4),
                Text(
                  'CO2 비교',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSummary() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          // 출발지
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '출발',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.origin,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // 화살표
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Icon(
              Icons.arrow_forward,
              color: Colors.grey[400],
              size: 20,
            ),
          ),

          // 도착지
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      '도착',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.destination,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableRouteCard(RouteOption route, int index) {
    final isSelected = _selectedRouteIndex == index;
    final isExpanded = _expandedRouteIndex == index;
    final isEco = route.type == 'eco';

    return GestureDetector(
      onTap: () {
        HapticService.selection();
        setState(() {
          _selectedRouteIndex = index;
          // 이미 확장된 카드를 다시 탭하면 접기, 아니면 확장
          _expandedRouteIndex = isExpanded ? -1 : index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? (isEco ? const Color(0xFF10B981) : AppColors.primary)
                : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.08 : 0.04),
              blurRadius: isSelected ? 15 : 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더 라인
            Row(
              children: [
                // 추천 배지 (에코 경로만)
                if (isEco)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.accent],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.eco, size: 12, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          '추천',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                // 경로 이름
                Text(
                  route.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  route.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF64748B),
                  ),
                ),

                const Spacer(),

                // 확장/축소 아이콘
                AnimatedRotation(
                  turns: isExpanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    color: isSelected
                        ? (isEco ? const Color(0xFF10B981) : AppColors.primary)
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // 주요 지표 (가로 배열)
            Row(
              children: [
                _buildRouteMetric(
                  icon: Icons.timer,
                  value: '${route.duration}',
                  unit: '분',
                  label: '소요시간',
                  color: const Color(0xFF3B82F6),
                ),
                _buildRouteMetric(
                  icon: Icons.straighten,
                  value: route.distance.toStringAsFixed(1),
                  unit: 'km',
                  label: '거리',
                  color: const Color(0xFF8B5CF6),
                ),
                _buildRouteMetric(
                  icon: Icons.cloud,
                  value: route.co2Emission.toStringAsFixed(1),
                  unit: 'kg',
                  label: 'CO2 배출',
                  color: route.co2Emission > 2 ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                ),
                _buildRouteMetric(
                  icon: Icons.savings,
                  value: (route.cost / 1000).toStringAsFixed(1),
                  unit: '천원',
                  label: '예상비용',
                  color: const Color(0xFFF59E0B),
                ),
              ],
            ),

            // CO2 절감량 표시 (에코 경로)
            if (route.co2Saved > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.eco, size: 16, color: Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    Text(
                      '자가용 대비 ${route.co2Saved.toStringAsFixed(1)}kg CO2 절감',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 태그들
            if (!isExpanded) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: route.tags.map((tag) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                )).toList(),
              ),
            ],

            // 확장된 상세 경로 정보 (바 형식)
            if (isExpanded) ...[
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 16),
              _buildExpandedRouteDetail(route),
            ],
          ],
        ),
      ),
    );
  }

  /// 확장된 경로 상세 (바 형식)
  Widget _buildExpandedRouteDetail(RouteOption route) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.route, size: 16, color: Color(0xFF6366F1)),
            const SizedBox(width: 6),
            const Text(
              '상세 경로',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '총 ${route.duration}분',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF3B82F6),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 경로 바 시각화
        _buildRouteBar(route),
        const SizedBox(height: 16),

        // 상세 스텝
        ...route.steps.asMap().entries.map((entry) {
          final index = entry.key;
          final step = entry.value;
          final isLast = index == route.steps.length - 1;

          return _buildExpandedRouteStep(step, isLast);
        }),
      ],
    );
  }

  /// 경로 바 시각화
  Widget _buildRouteBar(RouteOption route) {
    return Container(
      height: 24,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFFF1F5F9),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: route.steps.map((step) {
            // 스텝 비중 계산 (예시로 균등 분배, 실제로는 duration 기반)
            final weight = 1.0 / route.steps.length;

            return Expanded(
              flex: (weight * 100).toInt(),
              child: Container(
                color: step.lineColor ?? _getStepColor(step.type),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _getStepIcon(step.type),
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          _getStepShortName(step.type),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _getStepShortName(String type) {
    switch (type) {
      case 'walk':
        return '도보';
      case 'subway':
        return '지하철';
      case 'bus':
        return '버스';
      case 'car':
        return '자동차';
      default:
        return '';
    }
  }

  /// 확장된 경로 스텝 (상세 정보 포함)
  Widget _buildExpandedRouteStep(RouteStep step, bool isLast) {
    final hasSubSteps = step.subSteps.isNotEmpty;
    final stepColor = step.lineColor ?? _getStepColor(step.type);

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 아이콘 + 연결선
            Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: stepColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: stepColor, width: 2),
                  ),
                  child: Icon(
                    _getStepIcon(step.type),
                    size: 18,
                    color: stepColor,
                  ),
                ),
                if (!isLast || hasSubSteps)
                  Container(
                    width: 2,
                    height: hasSubSteps ? 8 : 20,
                    color: stepColor.withValues(alpha: 0.3),
                  ),
              ],
            ),

            const SizedBox(width: 12),

            // 텍스트
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        step.description,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      if (step.lineColor != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: step.lineColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step.detail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // 서브 스텝 (승차, 이동, 하차 등)
        if (hasSubSteps) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 17),
            child: Column(
              children: step.subSteps.asMap().entries.map((entry) {
                final subIndex = entry.key;
                final subStep = entry.value;
                final isSubLast = subIndex == step.subSteps.length - 1;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 세로선 + 점
                    Column(
                      children: [
                        Container(
                          width: 2,
                          height: 10,
                          color: stepColor.withValues(alpha: 0.3),
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: stepColor, width: 2),
                          ),
                        ),
                        if (!isSubLast || !isLast)
                          Container(
                            width: 2,
                            height: 10,
                            color: stepColor.withValues(alpha: 0.3),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    // 서브 스텝 내용
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: isSubLast ? 8 : 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: stepColor.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: stepColor.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: stepColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  subStep.action,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: stepColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  subStep.location,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              if (subStep.platform != null)
                                Text(
                                  subStep.platform!,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              if (subStep.duration != null)
                                Text(
                                  subStep.duration!,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: stepColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],

        if (!hasSubSteps && !isLast) const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildRouteMetric({
    required IconData icon,
    required String value,
    required String unit,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 10,
                  color: color.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getStepIcon(String type) {
    switch (type) {
      case 'walk':
        return Icons.directions_walk;
      case 'subway':
        return Icons.subway;
      case 'bus':
        return Icons.directions_bus;
      case 'car':
        return Icons.directions_car;
      default:
        return Icons.place;
    }
  }

  Color _getStepColor(String type) {
    switch (type) {
      case 'walk':
        return const Color(0xFF10B981);
      case 'subway':
        return const Color(0xFF3B82F6);
      case 'bus':
        return const Color(0xFF8B5CF6);
      case 'car':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF64748B);
    }
  }

  Widget _buildBottomButtons() {
    final route = _routes[_selectedRouteIndex];

    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 16,
        top: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 외부 네비 앱으로 열기
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticService.selection();
                // 외부 앱 연동 (카카오맵, T맵 등)
                _showExternalAppOptions();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.open_in_new, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      '네비 앱으로 열기',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 안내 시작
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticService.selection();
                widget.onStartNavigation(route.type, {
                  'origin': widget.origin,
                  'destination': widget.destination,
                  'routeType': route.type,
                  'duration': route.duration,
                  'distance': route.distance,
                  'co2Emission': route.co2Emission,
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.navigation, size: 18, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      '운행 기록 시작',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExternalAppOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '네비게이션 앱 선택',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            _buildAppOption('카카오맵', '🗺️', () => Navigator.pop(context)),
            _buildAppOption('T맵', '🚗', () => Navigator.pop(context)),
            _buildAppOption('네이버지도', '🧭', () => Navigator.pop(context)),
            _buildAppOption('구글맵', '📍', () => Navigator.pop(context)),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildAppOption(String name, String emoji, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Text(
              name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 경로 옵션 모델
class RouteOption {
  final String type;
  final String name;
  final String description;
  final int duration;
  final double distance;
  final double co2Emission;
  final double co2Saved;
  final int cost;
  final List<RouteStep> steps;
  final List<String> tags;

  RouteOption({
    required this.type,
    required this.name,
    required this.description,
    required this.duration,
    required this.distance,
    required this.co2Emission,
    required this.co2Saved,
    required this.cost,
    required this.steps,
    required this.tags,
  });
}

/// 경로 단계 모델
class RouteStep {
  final String type;
  final String description;
  final String detail;
  final Color? lineColor;  // 노선 색상 (지하철/버스)
  final List<SubStep> subSteps;  // 세부 단계 (승차, 이동, 하차)

  RouteStep({
    required this.type,
    required this.description,
    required this.detail,
    this.lineColor,
    this.subSteps = const [],
  });
}

/// 세부 단계 모델 (승차, 이동, 하차 등)
class SubStep {
  final String action;    // 승차, 이동, 하차, 출발, 도착 등
  final String location;  // 위치/역명/정류장
  final String? platform; // 플랫폼/방면 정보
  final String? duration; // 소요 시간

  SubStep({
    required this.action,
    required this.location,
    this.platform,
    this.duration,
  });
}
