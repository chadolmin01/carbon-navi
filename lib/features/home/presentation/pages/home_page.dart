import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../shared/widgets/app_shell.dart';
import '../../../../shared/widgets/tutorial_overlay.dart';
import '../../../driving/presentation/providers/driver_grade_provider.dart';
import '../../../reward/presentation/providers/reward_provider.dart';
import '../../../reward/presentation/providers/ubi_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../tree/presentation/providers/tree_provider.dart';
import '../../../reward/presentation/pages/reward_page.dart';
import '../../../tree/presentation/pages/tree_page.dart';
import '../../../community/presentation/pages/community_page.dart';
import '../../../more/presentation/pages/more_page.dart';
import '../../../search/presentation/pages/search_page.dart';
import '../widgets/route_comparison_sheet.dart';

/// 홈 페이지 - 하단 네비게이션 중심의 통합 레이아웃
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage>
    with TickerProviderStateMixin {
  int _currentTabIndex = 0;

  // 검색 관련 상태
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  bool _showSearchPage = false;
  bool _showRouteComparison = false;

  // 검색 카드 플로팅 애니메이션
  bool _isSearchCardExpanding = false;
  late AnimationController _searchCardAnimController;
  late Animation<double> _searchCardScaleAnim;
  late Animation<double> _searchCardOpacityAnim;

  // 물결 애니메이션 컨트롤러들
  late AnimationController _ripple1Controller;
  late AnimationController _ripple2Controller;
  late AnimationController _ripple3Controller;

  // 튜토리얼 관련
  final TutorialController _tutorialController = TutorialController();
  final GlobalKey _treeWidgetKey = GlobalKey();
  final GlobalKey _searchCardKey = GlobalKey();
  final GlobalKey _quickActionsKey = GlobalKey();
  final GlobalKey _ecoDriverKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _originController.text = '현재 위치';

    // 검색 카드 플로팅 애니메이션 설정
    _searchCardAnimController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _searchCardScaleAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _searchCardAnimController, curve: Curves.easeOutCubic),
    );
    _searchCardOpacityAnim = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _searchCardAnimController, curve: const Interval(0.5, 1.0)),
    );

    // 물결 애니메이션 설정 (3개의 물결이 시간차로 퍼져나감)
    _ripple1Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _ripple2Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _ripple3Controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // 시간차로 물결 시작
    Future.delayed(const Duration(milliseconds: 666), () {
      if (mounted) _ripple2Controller.repeat();
    });
    Future.delayed(const Duration(milliseconds: 1333), () {
      if (mounted) _ripple3Controller.repeat();
    });

    // 튜토리얼 초기화 (최초 실행 시에만)
    _initTutorial();
  }

  Future<void> _initTutorial() async {
    // 위젯 빌드 완료 후 튜토리얼 시작
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final shouldShow = await _tutorialController.shouldShowTutorial();
    if (shouldShow) {
      _startTutorial();
    }
  }

  void _startTutorial() {
    final steps = [
      TutorialStep(
        targetKey: _treeWidgetKey,
        title: '나무 키우기',
        description: '친환경 주행으로 나무를 키워보세요! 에코 포인트가 쌓이면 나무가 성장합니다.',
        icon: Icons.park,
      ),
      TutorialStep(
        targetKey: _searchCardKey,
        title: '경로 검색',
        description: '출발지와 도착지를 입력하면 CO2 배출량이 적은 친환경 경로를 추천해드려요.',
        icon: Icons.search,
      ),
      TutorialStep(
        targetKey: _quickActionsKey,
        title: '빠른 이동',
        description: '자주 가는 장소를 저장해두면 터치 한 번으로 경로를 검색할 수 있어요.',
        icon: Icons.flash_on,
      ),
      TutorialStep(
        targetKey: _ecoDriverKey,
        title: '환경 드라이버 등급',
        description: '안전하고 친환경적인 주행 습관으로 등급을 올리면 보험료 할인 혜택을 받을 수 있어요!',
        icon: Icons.shield,
      ),
    ];

    _tutorialController.start(steps);
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _searchCardAnimController.dispose();
    _ripple1Controller.dispose();
    _ripple2Controller.dispose();
    _ripple3Controller.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    HapticService.selection();
    setState(() {
      _currentTabIndex = index;
      _showRouteComparison = false;
    });
  }

  void _onSearchRoute() {
    if (_destinationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('도착지를 입력해주세요')),
      );
      return;
    }

    _expandSearchCardAndNavigate();
  }

  /// 검색 카드 터치 시 검색 페이지로 이동
  void _onSearchCardTap() {
    HapticService.medium();
    setState(() {
      _showSearchPage = true;
    });
  }

  /// 검색 페이지에서 검색 실행 시
  void _onSearchFromSearchPage(String origin, String destination) {
    setState(() {
      _originController.text = origin;
      _destinationController.text = destination;
      _showSearchPage = false;
      _showRouteComparison = true;
    });
  }

  /// 검색 페이지 닫기
  void _closeSearchPage() {
    setState(() {
      _showSearchPage = false;
    });
  }

  /// 검색 카드 확대 애니메이션 후 경로 비교 화면으로 전환
  Future<void> _expandSearchCardAndNavigate() async {
    if (_isSearchCardExpanding) return;

    HapticService.medium();
    setState(() {
      _isSearchCardExpanding = true;
    });

    // 플로팅 애니메이션 실행
    await _searchCardAnimController.forward();

    // 경로 비교 화면으로 전환
    if (mounted) {
      setState(() {
        _showRouteComparison = true;
        _isSearchCardExpanding = false;
      });
      _searchCardAnimController.reset();
    }
  }

  void _closeRouteComparison() {
    setState(() {
      _showRouteComparison = false;
    });
  }

  void _onStartNavigation(String routeType, Map<String, dynamic> routeData) {
    _closeRouteComparison();
    context.push(AppRoutes.navigation, extra: routeData);
  }

  @override
  Widget build(BuildContext context) {
    // 검색 페이지 표시
    if (_showSearchPage) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _closeSearchPage();
          }
        },
        child: SearchPage(
          initialOrigin: _originController.text.isEmpty ? '현재 위치' : _originController.text,
          onSearch: _onSearchFromSearchPage,
          onClose: _closeSearchPage,
        ),
      );
    }

    // 경로 비교 화면일 때는 쉘 없이 표시
    if (_showRouteComparison) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _closeRouteComparison();
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: RouteComparisonSheet(
              origin: _originController.text,
              destination: _destinationController.text,
              onClose: _closeRouteComparison,
              onStartNavigation: _onStartNavigation,
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: _currentTabIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentTabIndex != 0) {
          // 다른 탭에서 뒤로가기 누르면 홈 탭으로 이동
          setState(() => _currentTabIndex = 0);
        }
      },
      child: TutorialOverlay(
        controller: _tutorialController,
        child: AppShell(
          currentIndex: _currentTabIndex,
          onTabChanged: _onTabChanged,
          child: _buildCurrentPage(),
        ),
      ),
    );
  }

  Widget _buildCurrentPage() {
    switch (_currentTabIndex) {
      case 0:
        return _buildHomePage();
      case 1:
        return const CommunityPage(); // 커뮤니티
      case 2:
        return const TreePage(); // 나무 키우기
      case 3:
        return const RewardPage();
      case 4:
        return const MorePage(); // 전체 메뉴
      default:
        return _buildHomePage();
    }
  }

  Widget _buildHomePage() {
    final rewardState = ref.watch(rewardProvider);
    final ubiState = ref.watch(ubiProvider);
    final settings = ref.watch(settingsProvider);
    final treeState = ref.watch(treeProvider);
    final driverState = ref.watch(driverGradeProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 헤더
          _buildHeader(),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 나무 키우기 위젯 (메인)
                Container(
                  key: _treeWidgetKey,
                  child: _buildTreeWidget(treeState),
                ),
                const SizedBox(height: 16),

                // 검색 카드 (플로팅 애니메이션)
                AnimatedBuilder(
                  animation: _searchCardAnimController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _searchCardScaleAnim.value,
                      child: Opacity(
                        opacity: _searchCardOpacityAnim.value,
                        child: Container(
                          key: _searchCardKey,
                          decoration: _isSearchCardExpanding
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.3 * _searchCardScaleAnim.value),
                                      blurRadius: 30 * _searchCardScaleAnim.value,
                                      offset: Offset(0, 10 * _searchCardScaleAnim.value),
                                    ),
                                  ],
                                )
                              : null,
                          child: _buildSearchCard(),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // 빠른 액션
                Container(
                  key: _quickActionsKey,
                  child: _buildQuickActions(),
                ),
                const SizedBox(height: 20),

                // 환경 드라이버 등급 카드 (차량 보유 시) - UBI 통합
                if (settings.hasVehicle) ...[
                  Container(
                    key: _ecoDriverKey,
                    child: _buildEcoDriverCard(driverState, ubiState),
                  ),
                  const SizedBox(height: 16),
                ],

                // 환경 기여 요약
                _buildEcoSummaryCard(rewardState),
                const SizedBox(height: 16),

                // 최근 경로
                _buildRecentRoutesCard(),
                const SizedBox(height: 16),

                // 오늘의 팁
                _buildTipCard(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 홈 화면의 나무 키우기 위젯
  Widget _buildTreeWidget(TreeState treeState) {
    return _PressableCard(
      onTap: () {
        HapticService.selection();
        setState(() => _currentTabIndex = 2); // 나무 키우기 탭으로 이동
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFD1FAE5),
              const Color(0xFFA7F3D0),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF10B981).withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // 나무 원형 게이지 + 물결 애니메이션
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 물결 1
                  _buildTreeRipple(_ripple1Controller),
                  // 물결 2
                  _buildTreeRipple(_ripple2Controller),
                  // 물결 3
                  _buildTreeRipple(_ripple3Controller),
                  // 게이지 링
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: CustomPaint(
                      painter: _TreeProgressPainter(
                        progress: treeState.progressPercent / 100,
                      ),
                    ),
                  ),
                  // 나무 이모지
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        treeState.stageEmoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          treeState.shortStageName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        treeState.stageName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF065F46),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // 진행률 바
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: treeState.progressPercent / 100,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [const Color(0xFF10B981), const Color(0xFF059669)],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${treeState.progressPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF059669),
                        ),
                      ),
                      Row(
                        children: [
                          const Text('💧', style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 2),
                          Text(
                            '${treeState.waterDrops}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF3B82F6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            // 화살표 (컨테이너 없이)
            const Icon(
              Icons.chevron_right,
              color: Color(0xFF059669),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.eco, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CarbonNavi',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  '친환경 경로 추천 서비스',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _currentTabIndex = 4),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Icon(Icons.settings_outlined, size: 22, color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard() {
    return GestureDetector(
      onTap: _onSearchCardTap,
      child: CommonCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.search, color: AppColors.primary, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '경로 검색',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                // 터치 힌트 아이콘
                Icon(Icons.touch_app_rounded, size: 18, color: Colors.grey[400]),
              ],
            ),
          const SizedBox(height: 16),

          // 출발지
          _buildLocationInput(
            controller: _originController,
            icon: Icons.trip_origin,
            iconColor: AppColors.primary,
            hint: '출발지',
          ),

          // 연결선
          Padding(
            padding: const EdgeInsets.only(left: 15),
            child: Column(
              children: List.generate(3, (index) => Container(
                width: 2,
                height: 5,
                margin: const EdgeInsets.symmetric(vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(1),
                ),
              )),
            ),
          ),

          // 도착지
          _buildLocationInput(
            controller: _destinationController,
            icon: Icons.location_on,
            iconColor: const Color(0xFFEF4444),
            hint: '도착지를 입력하세요',
          ),

          const SizedBox(height: 16),

          // 검색 버튼
          GestureDetector(
            onTap: _onSearchRoute,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.route, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    '경로 비교하기',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInput({
    required TextEditingController controller,
    required IconData icon,
    required Color iconColor,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _buildQuickActionButton(Icons.home_rounded, '집', () {
          _destinationController.text = '서울시 강남구 역삼동';
          _onSearchRoute();
        }),
        const SizedBox(width: 10),
        _buildQuickActionButton(Icons.work_rounded, '회사', () {
          _destinationController.text = '서울시 중구 명동';
          _onSearchRoute();
        }),
        const SizedBox(width: 10),
        _buildQuickActionButton(Icons.star_rounded, '즐겨찾기', () {}),
        const SizedBox(width: 10),
        _buildQuickActionButton(Icons.history_rounded, '최근', () {}),
      ],
    );
  }

  Widget _buildQuickActionButton(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: _PressableCard(
        onTap: () {
          HapticService.light();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 환경 드라이버 통합 카드 (UBI 기능 포함)
  Widget _buildEcoDriverCard(DriverState driverState, UBIState ubiState) {
    final gradeInfo = driverState.gradeInfo;
    final nextGrade = driverState.nextGradeInfo;

    return _PressableCard(
      onTap: () => context.push(AppRoutes.ubi),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              gradeInfo.color,
              gradeInfo.color.withValues(alpha: 0.7),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradeInfo.color.withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            // 상단: 등급 정보
            Row(
              children: [
                // 등급 아이콘
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      gradeInfo.emoji,
                      style: const TextStyle(fontSize: 30),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // 등급 이름 & 설명
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            gradeInfo.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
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
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // 화살표 (컨테이너 없이)
                const Icon(Icons.chevron_right, color: Colors.white70, size: 22),
              ],
            ),

            const SizedBox(height: 16),

            // 중간: 통계 정보
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  // 에코 점수
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.eco, size: 16, color: gradeInfo.color),
                            const SizedBox(width: 4),
                            Text(
                              '${driverState.averageEcoScore}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: gradeInfo.color,
                              ),
                            ),
                            const Text(
                              '점',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '에코 점수',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: const Color(0xFFE2E8F0)),
                  // 보험료 할인
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shield, size: 16, color: Color(0xFF10B981)),
                            const SizedBox(width: 4),
                            Text(
                              '${gradeInfo.insuranceDiscount.toInt()}%',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '보험료 할인',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: const Color(0xFFE2E8F0)),
                  // 예상 절감액
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${(driverState.estimatedMonthlyDiscount / 1000).toStringAsFixed(1)}천원',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '월 절감',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 다음 등급 진행률 (최고 등급이 아닐 때)
            if (nextGrade != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Text(nextGrade.emoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${nextGrade.name}까지 ${driverState.scoreToNextGrade}점',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // 진행률 바
                          Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: _calculateProgress(driverState, gradeInfo, nextGrade),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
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
                      '→ ${nextGrade.insuranceDiscount.toInt()}% 할인',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  double _calculateProgress(DriverState driverState, DriverGradeInfo current, DriverGradeInfo next) {
    final range = next.minEcoScore - current.minEcoScore;
    if (range <= 0) return 1.0;
    final progress = (driverState.averageEcoScore - current.minEcoScore) / range;
    return progress.clamp(0.0, 1.0);
  }

  Widget _buildEcoSummaryCard(RewardState rewardState) {
    return _PressableCard(
      onTap: () => setState(() => _currentTabIndex = 2),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.eco, color: Color(0xFF10B981), size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  '이번 달 환경 기여',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 22),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatItem(
                    value: rewardState.totalCO2SavedKg.toStringAsFixed(1),
                    unit: 'kg',
                    label: 'CO2 절감',
                    color: const Color(0xFF10B981),
                  ),
                ),
                Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: StatItem(
                    value: '${rewardState.totalPoints}',
                    unit: 'P',
                    label: '포인트',
                    color: const Color(0xFF6366F1),
                  ),
                ),
                Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                Expanded(
                  child: StatItem(
                    value: '${(rewardState.totalCO2SavedKg / 20).floor()}',
                    unit: '그루',
                    label: '나무 환산',
                    color: const Color(0xFF059669),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentRoutesCard() {
    final recentRoutes = [
      {'from': '현재 위치', 'to': '강남역', 'saved': '2.3kg'},
      {'from': '집', 'to': '회사', 'saved': '1.8kg'},
      {'from': '서울역', 'to': '인천공항', 'saved': '5.2kg'},
    ];

    return CommonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_rounded, color: Color(0xFF6366F1), size: 20),
              SizedBox(width: 8),
              Text(
                '최근 경로',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...recentRoutes.map((route) => _buildRecentRouteItem(
            from: route['from']!,
            to: route['to']!,
            saved: route['saved']!,
          )),
        ],
      ),
    );
  }

  Widget _buildRecentRouteItem({
    required String from,
    required String to,
    required String saved,
  }) {
    return GestureDetector(
      onTap: () {
        _originController.text = from;
        _destinationController.text = to;
        _onSearchRoute();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
        ),
        child: Row(
          children: [
            const Icon(Icons.arrow_forward, size: 14, color: Color(0xFF94A3B8)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$from → $to',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '-$saved',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF10B981),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFEF3C7),
            const Color(0xFFFDE68A).withValues(alpha: 0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Text('💡', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '오늘의 팁',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
                Text(
                  '대중교통 이용 시 CO2 배출량을 70% 줄일 수 있어요!',
                  style: TextStyle(fontSize: 11, color: Colors.brown[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 나무 물결 효과 위젯
  Widget _buildTreeRipple(AnimationController controller) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final scale = 1.0 + controller.value * 0.3; // 1.0 -> 1.3
        final opacity = (1.0 - controller.value) * 0.5; // 0.5 -> 0

        return Transform.scale(
          scale: scale,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF10B981).withValues(alpha: opacity),
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 나무 진행률 페인터
class _TreeProgressPainter extends CustomPainter {
  final double progress;

  _TreeProgressPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const strokeWidth = 6.0;

    // 배경 원
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // 진행률 원
    final progressPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF059669)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// 누르면 살짝 커지는 효과가 있는 카드 위젯
class _PressableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const _PressableCard({
    required this.child,
    this.onTap,
  });

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
    widget.onTap?.call();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              decoration: BoxDecoration(
                boxShadow: _isPressed
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}
