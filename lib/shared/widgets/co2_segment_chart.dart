import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../models/route_segment.dart';
import '../../core/theme/app_theme.dart';

/// 구간별 CO₂ 배출 차트 위젯
/// 마우스 호버/터치 시 구간 상세 툴팁 표시
class Co2SegmentChart extends StatefulWidget {
  final List<RouteSegment> segments;
  final double totalDistanceKm;
  final double height;

  const Co2SegmentChart({
    super.key,
    required this.segments,
    required this.totalDistanceKm,
    this.height = 200,
  });

  @override
  State<Co2SegmentChart> createState() => _Co2SegmentChartState();
}

class _Co2SegmentChartState extends State<Co2SegmentChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.segments.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Text('구간 데이터가 없습니다'),
        ),
      );
    }

    final maxCo2 = widget.segments
        .map((s) => s.co2PerKm)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 차트 헤더
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              const Icon(Icons.analytics_outlined, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Text(
                'CO₂ 배출량 (g/km)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              _buildLegend(),
            ],
          ),
        ),

        // 바 차트
        SizedBox(
          height: widget.height,
          child: BarChart(
            BarChartData(
              maxY: (maxCo2 * 1.2).ceilToDouble(),
              minY: 0,
              barTouchData: _buildTouchData(),
              titlesData: _buildTitlesData(),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: 50,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Colors.grey.withValues(alpha: 0.2),
                  strokeWidth: 1,
                ),
              ),
              barGroups: _buildBarGroups(),
            ),
          ),
        ),

        // 통계 요약
        const SizedBox(height: 16),
        _buildStatsSummary(),
      ],
    );
  }

  /// 범례 위젯
  Widget _buildLegend() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLegendItem(const Color(0xFF4CAF50), '저'),
        const SizedBox(width: 8),
        _buildLegendItem(const Color(0xFFFF9800), '중'),
        const SizedBox(width: 8),
        _buildLegendItem(const Color(0xFFF44336), '고'),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  /// 터치/호버 데이터 설정
  BarTouchData _buildTouchData() {
    return BarTouchData(
      enabled: true,
      handleBuiltInTouches: true,
      touchTooltipData: BarTouchTooltipData(
        getTooltipColor: (group) => Colors.black.withValues(alpha: 0.85),
        tooltipRoundedRadius: 8,
        tooltipPadding: const EdgeInsets.all(12),
        getTooltipItem: (group, groupIndex, rod, rodIndex) {
          if (groupIndex >= widget.segments.length) return null;

          final segment = widget.segments[groupIndex];
          return BarTooltipItem(
            '${segment.startKm.toStringAsFixed(1)} ~ ${segment.endKm.toStringAsFixed(1)} km\n',
            const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
            children: [
              TextSpan(
                text: 'CO₂: ${segment.co2Grams.toStringAsFixed(0)}g ',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.normal,
                  fontSize: 12,
                ),
              ),
              TextSpan(
                text: '(${segment.co2PerKm.toStringAsFixed(0)} g/km)\n',
                style: TextStyle(
                  color: segment.color,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              TextSpan(
                text: '원인: ${segment.cause}\n',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
              TextSpan(
                text: 'VSP Bin: ${segment.vspBin} (${segment.levelText})',
                style: TextStyle(
                  color: segment.color,
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
              ),
            ],
          );
        },
      ),
      touchCallback: (event, response) {
        setState(() {
          if (response?.spot != null) {
            _touchedIndex = response!.spot!.touchedBarGroupIndex;
          } else {
            _touchedIndex = null;
          }
        });
      },
      mouseCursorResolver: (event, response) {
        return response?.spot != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic;
      },
    );
  }

  /// 축 제목 설정
  FlTitlesData _buildTitlesData() {
    return FlTitlesData(
      show: true,
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 40,
          interval: 50,
          getTitlesWidget: (value, meta) {
            return Text(
              value.toInt().toString(),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 30,
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (index >= widget.segments.length) return const SizedBox.shrink();

            // 구간이 많을 경우 일부만 표시
            final showEvery = widget.segments.length > 10 ? 2 : 1;
            if (index % showEvery != 0) return const SizedBox.shrink();

            final segment = widget.segments[index];
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${segment.startKm.toStringAsFixed(0)}km',
                style: const TextStyle(
                  fontSize: 9,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 바 그룹 생성
  List<BarChartGroupData> _buildBarGroups() {
    return List.generate(widget.segments.length, (index) {
      final segment = widget.segments[index];
      final isTouched = _touchedIndex == index;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: segment.co2PerKm,
            color: isTouched ? segment.color : segment.color.withValues(alpha: 0.7),
            width: _calculateBarWidth(),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 0,
              color: Colors.grey.withValues(alpha: 0.1),
            ),
          ),
        ],
      );
    });
  }

  double _calculateBarWidth() {
    final count = widget.segments.length;
    if (count <= 5) return 24;
    if (count <= 10) return 16;
    if (count <= 20) return 10;
    return 6;
  }

  /// 통계 요약
  Widget _buildStatsSummary() {
    final highCount = widget.segments.where((s) => s.level == EmissionLevel.high).length;
    final lowCount = widget.segments.where((s) => s.level == EmissionLevel.low).length;
    final avgCo2 = widget.segments.map((s) => s.co2PerKm).reduce((a, b) => a + b) / widget.segments.length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.speed,
            label: '평균 배출',
            value: '${avgCo2.toStringAsFixed(0)} g/km',
            color: AppColors.textPrimary,
          ),
          _buildStatItem(
            icon: Icons.warning_amber,
            label: '고배출 구간',
            value: '$highCount개',
            color: const Color(0xFFF44336),
          ),
          _buildStatItem(
            icon: Icons.eco,
            label: '저배출 구간',
            value: '$lowCount개',
            color: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// 구간별 CO₂ 분석 섹션 (ExpansionTile 포함)
class Co2AnalysisSection extends StatelessWidget {
  final List<RouteSegment> segments;
  final double totalDistanceKm;
  final bool initiallyExpanded;

  const Co2AnalysisSection({
    super.key,
    required this.segments,
    required this.totalDistanceKm,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.insert_chart_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          title: const Text(
            '구간별 CO₂ 배출 분석',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '${segments.length}개 구간 분석 결과',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          children: [
            Co2SegmentChart(
              segments: segments,
              totalDistanceKm: totalDistanceKm,
              height: 180,
            ),
          ],
        ),
      ),
    );
  }
}
