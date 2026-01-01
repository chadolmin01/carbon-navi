import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/insurance_calculator_service.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../reward/presentation/providers/ubi_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../driving/presentation/providers/driver_grade_provider.dart';
import '../widgets/driving_history_card.dart';

/// UBI 메인 페이지 - 차량 보험 앱 스타일
class UBIPage extends ConsumerStatefulWidget {
  const UBIPage({super.key});

  @override
  ConsumerState<UBIPage> createState() => _UBIPageState();
}

class _UBIPageState extends ConsumerState<UBIPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ubiState = ref.watch(ubiProvider);
    final settings = ref.watch(settingsProvider);
    final driverState = ref.watch(driverGradeProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // 헤더
          SliverToBoxAdapter(
            child: _buildHeader(context, ubiState, settings, driverState),
          ),
        ],
        body: Column(
          children: [
            // 탭 바
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: const Color(0xFF94A3B8),
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                tabs: const [
                  Tab(text: '점수 상세'),
                  Tab(text: '할인 내역'),
                  Tab(text: '주행 기록'),
                ],
              ),
            ),
            // 탭 내용
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildScoreDetailTab(ubiState),
                  _buildDiscountTab(ubiState),
                  _buildDrivingHistoryTab(ubiState),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, UBIState ubiState, UserSettings settings, DriverState driverState) {
    final gradeInfo = driverState.gradeInfo;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1E40AF),
            const Color(0xFF3B82F6),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // 상단 바
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                    onPressed: () => context.pop(),
                  ),
                  const Expanded(
                    child: Text(
                      '내 UBI 보험',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.info_outline, color: Colors.white, size: 22),
                    onPressed: () => _showUBIInfo(context),
                  ),
                ],
              ),
            ),

            // 차량 정보 카드
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildVehicleCard(settings),
            ),

            const SizedBox(height: 16),

            // 운전자 등급 카드 (새로운 에코 등급 시스템)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildDriverGradeCard(driverState, gradeInfo),
            ),

            const SizedBox(height: 16),

            // 점수 및 할인 요약
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildScoreSummary(ubiState, driverState),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  /// 운전자 등급 카드 (에코 등급 시스템)
  Widget _buildDriverGradeCard(DriverState driverState, DriverGradeInfo gradeInfo) {
    final nextGrade = driverState.nextGradeInfo;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // 등급 아이콘
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: gradeInfo.color.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text(
                    gradeInfo.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // 등급 정보
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          gradeInfo.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '☀️ +${gradeInfo.sunlightBonus.toInt()}%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      gradeInfo.description,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),

              // 보험료 할인
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      '${gradeInfo.insuranceDiscount.toInt()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      '할인',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // 다음 등급 진행률
          if (nextGrade != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Text(nextGrade.emoji, style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${nextGrade.name}까지',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // 진행률 바
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (driverState.averageEcoScore - gradeInfo.minEcoScore) /
                                        (nextGrade.minEcoScore - gradeInfo.minEcoScore),
                            child: Container(
                              decoration: BoxDecoration(
                                color: nextGrade.color,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${driverState.scoreToNextGrade}점 남음',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVehicleCard(UserSettings settings) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.directions_car, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.vehicleModel.isNotEmpty ? settings.vehicleModel : '미등록 차량',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (settings.vehiclePlateNumber != null) ...[
                      Text(
                        settings.vehiclePlateNumber!,
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 3,
                        height: 3,
                        decoration: const BoxDecoration(
                          color: Colors.white54,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    Text(
                      settings.fuelTypeName,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showVehicleEditDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '수정',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSummary(UBIState ubiState, DriverState driverState) {
    final gradeInfo = driverState.gradeInfo;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단: 점수 및 세부 정보
          Row(
            children: [
              // 원형 점수 표시
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: ubiState.overallScore / 100,
                        strokeWidth: 7,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(gradeInfo.color),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${ubiState.overallScore}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: gradeInfo.color,
                            ),
                          ),
                          const Text(
                            '점',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // 세부 점수
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '운전 습관 분석',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildMiniStat('안전', ubiState.safetyScore, const Color(0xFFEF4444)),
                        const SizedBox(width: 12),
                        _buildMiniStat('친환경', ubiState.ecoScore, const Color(0xFF10B981)),
                        const SizedBox(width: 12),
                        _buildMiniStat('일관성', ubiState.consistencyScore, const Color(0xFF6366F1)),
                      ],
                    ),
                  ],
                ),
              ),
              // 할인율
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: gradeInfo.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      '-${gradeInfo.insuranceDiscount.toInt()}%',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: gradeInfo.color,
                      ),
                    ),
                    const Text(
                      '할인',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, int score, Color color) {
    return Column(
      children: [
        Text(
          '$score',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 80) return const Color(0xFF3B82F6);
    if (score >= 70) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  Widget _buildScoreDetailTab(UBIState ubiState) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 점수 그래프 카드
          _buildScoreGraphCard(ubiState),
          const SizedBox(height: 16),

          // 세부 점수 카드
          _buildDetailedScoresCard(ubiState),
          const SizedBox(height: 16),

          // 주간 트렌드
          _buildWeeklyTrendCard(ubiState),
          const SizedBox(height: 16),

          // 점수 개선 팁
          _buildImprovementTips(ubiState),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildScoreGraphCard(UBIState ubiState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.pie_chart, color: Color(0xFF6366F1), size: 20),
              SizedBox(width: 8),
              Text(
                '점수 구성',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // 레이더 차트 영역
              SizedBox(
                width: 140,
                height: 140,
                child: RadarChart(
                  RadarChartData(
                    radarShape: RadarShape.polygon,
                    tickCount: 4,
                    ticksTextStyle: const TextStyle(color: Colors.transparent),
                    radarBorderData: const BorderSide(color: Color(0xFFE2E8F0)),
                    gridBorderData: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
                    tickBorderData: const BorderSide(color: Colors.transparent),
                    getTitle: (index, angle) {
                      switch (index) {
                        case 0:
                          return const RadarChartTitle(text: '안전', angle: 0);
                        case 1:
                          return const RadarChartTitle(text: '친환경', angle: 0);
                        case 2:
                          return const RadarChartTitle(text: '일관성', angle: 0);
                        default:
                          return const RadarChartTitle(text: '');
                      }
                    },
                    dataSets: [
                      RadarDataSet(
                        dataEntries: [
                          RadarEntry(value: ubiState.safetyScore.toDouble()),
                          RadarEntry(value: ubiState.ecoScore.toDouble()),
                          RadarEntry(value: ubiState.consistencyScore.toDouble()),
                        ],
                        fillColor: AppColors.primary.withValues(alpha: 0.2),
                        borderColor: AppColors.primary,
                        borderWidth: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              // 점수 상세
              Expanded(
                child: Column(
                  children: [
                    _buildScoreRow('안전 운전', ubiState.safetyScore, const Color(0xFFEF4444)),
                    const SizedBox(height: 12),
                    _buildScoreRow('친환경 운전', ubiState.ecoScore, const Color(0xFF10B981)),
                    const SizedBox(height: 12),
                    _buildScoreRow('운전 일관성', ubiState.consistencyScore, const Color(0xFF6366F1)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoreRow(String label, int score, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Text(
          '$score점',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailedScoresCard(UBIState ubiState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics, color: Color(0xFF3B82F6), size: 20),
              SizedBox(width: 8),
              Text(
                '세부 점수',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildScoreBar('급가속', 85, const Color(0xFFF97316)),
          const SizedBox(height: 10),
          _buildScoreBar('급제동', 78, const Color(0xFFEF4444)),
          const SizedBox(height: 10),
          _buildScoreBar('과속', 92, const Color(0xFFDC2626)),
          const SizedBox(height: 10),
          _buildScoreBar('안전거리', 88, const Color(0xFF10B981)),
          const SizedBox(height: 10),
          _buildScoreBar('야간운전', 95, const Color(0xFF6366F1)),
        ],
      ),
    );
  }

  Widget _buildScoreBar(String label, int score, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: score / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 35,
          child: Text(
            '$score',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyTrendCard(UBIState ubiState) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: Color(0xFF10B981), size: 20),
              SizedBox(width: 8),
              Text(
                '주간 점수 추이',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 20,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: const Color(0xFFE2E8F0),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const days = ['월', '화', '수', '목', '금', '토', '일'];
                        if (value.toInt() >= 0 && value.toInt() < days.length) {
                          return Text(
                            days[value.toInt()],
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 60,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: const [
                      FlSpot(0, 78),
                      FlSpot(1, 82),
                      FlSpot(2, 79),
                      FlSpot(3, 85),
                      FlSpot(4, 88),
                      FlSpot(5, 84),
                      FlSpot(6, 87),
                    ],
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                        radius: 4,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: AppColors.primary,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.primary.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImprovementTips(UBIState ubiState) {
    final tips = <Map<String, dynamic>>[];

    if (ubiState.safetyScore < 80) {
      tips.add({
        'icon': Icons.shield_outlined,
        'title': '안전 점수 개선',
        'description': '급가속/급제동을 줄이면 점수가 올라갑니다',
        'color': const Color(0xFFEF4444),
      });
    }
    if (ubiState.ecoScore < 80) {
      tips.add({
        'icon': Icons.eco_outlined,
        'title': '친환경 점수 개선',
        'description': '대중교통을 더 많이 이용해보세요',
        'color': const Color(0xFF10B981),
      });
    }

    if (tips.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle, color: Color(0xFF10B981), size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '훌륭한 운전 습관입니다!',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF065F46),
                    ),
                  ),
                  Text(
                    '모든 영역에서 좋은 점수를 유지하고 있습니다',
                    style: TextStyle(fontSize: 12, color: Color(0xFF047857)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline, color: Color(0xFFF59E0B), size: 20),
              SizedBox(width: 8),
              Text(
                '점수 개선 팁',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...tips.map((tip) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (tip['color'] as Color).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(tip['icon'] as IconData, color: tip['color'] as Color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      Text(tip['description'] as String, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildDiscountTab(UBIState ubiState) {
    if (ubiState.insuranceCalc == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final calc = ubiState.insuranceCalc!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // 할인 요약 카드
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFF10B981), const Color(0xFF059669)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildDiscountStat('할인율', '${calc.totalDiscountRate.toStringAsFixed(1)}%'),
                    Container(width: 1, height: 40, color: Colors.white24),
                    _buildDiscountStat('월 절감', '${(calc.savingsAmount / 10000).toStringAsFixed(1)}만원'),
                    Container(width: 1, height: 40, color: Colors.white24),
                    _buildDiscountStat('연 절감', '${(calc.annualSavings / 10000).toStringAsFixed(1)}만원'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 할인 항목
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 15,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '할인 항목',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...calc.discountItems.map((item) => _buildDiscountItem(item)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 보험사 파트너
          _buildInsurancePartnerCard(),
        ],
      ),
    );
  }

  Widget _buildDiscountStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildDiscountItem(DiscountItem item) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.check, color: Color(0xFF10B981), size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
            ),
          ),
          Text(
            '-${item.rate.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF10B981),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsurancePartnerCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('제휴 보험사', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['삼성화재', '현대해상', 'KB손보', 'DB손보']
                .map((name) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
            ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDrivingHistoryTab(UBIState ubiState) {
    if (ubiState.recentTrips.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('주행 기록이 없습니다', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ubiState.recentTrips.length,
      itemBuilder: (context, index) => DrivingHistoryCard(trip: ubiState.recentTrips[index]),
    );
  }

  void _showUBIInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text('UBI 보험이란?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            const Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('UBI(Usage-Based Insurance)는 실제 운전 습관을 분석하여 보험료를 산정하는 방식입니다.\n\n안전하게 운전할수록 더 많은 할인을 받을 수 있습니다.', style: TextStyle(color: Color(0xFF6B7280), height: 1.6)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showVehicleEditDialog(BuildContext context) {
    HapticService.selection();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('차량 정보 수정 기능 준비 중')),
    );
  }
}
