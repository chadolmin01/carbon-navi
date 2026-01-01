import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/location_service.dart';

/// 온보딩 페이지 - 앱 소개 및 차량 정보 설정
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // 물결 애니메이션 컨트롤러
  late AnimationController _waveController;
  late AnimationController _floatController;
  late AnimationController _pageTransitionController;

  // 차량 정보
  String? _selectedCarType;
  String? _selectedFuelType;
  final _carModelController = TextEditingController();
  final _yearController = TextEditingController();

  final List<OnboardingItem> _introItems = [
    OnboardingItem(
      icon: Icons.eco_rounded,
      iconColor: const Color(0xFF10B981),
      title: '친환경 경로 비교',
      description: '자동차와 대중교통의 CO₂ 배출량을\n한눈에 비교해보세요',
      gradient: const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF34D399)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      backgroundColor: const Color(0xFFECFDF5),
    ),
    OnboardingItem(
      icon: Icons.compare_arrows_rounded,
      iconColor: const Color(0xFF6366F1),
      title: '스마트한 선택',
      description: '실시간으로 탄소 배출량을 계산하고\n환경을 위한 최선의 선택을 하세요',
      gradient: const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      backgroundColor: const Color(0xFFEEF2FF),
    ),
    OnboardingItem(
      icon: Icons.stars_rounded,
      iconColor: const Color(0xFFF59E0B),
      title: '포인트 적립',
      description: '대중교통 이용 시 3배 보너스 포인트!\n친환경 활동으로 혜택을 받으세요',
      gradient: const LinearGradient(
        colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      backgroundColor: const Color(0xFFFFFBEB),
    ),
    OnboardingItem(
      icon: Icons.emoji_events_rounded,
      iconColor: const Color(0xFF3B82F6),
      title: '환경 히어로가 되세요',
      description: '매일의 작은 선택이 모여\n지구를 살리는 큰 변화가 됩니다',
      gradient: const LinearGradient(
        colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      backgroundColor: const Color(0xFFEFF6FF),
    ),
  ];

  // 권한 상태
  bool _locationPermissionGranted = false;
  bool _isRequestingPermission = false;

  // 총 페이지 수 (인트로 + 권한 + 차량 정보)
  int get _totalPages => _introItems.length + 2; // +1 권한 페이지, +1 차량 정보 페이지
  bool get _isPermissionPage => _currentPage == _introItems.length;
  bool get _isVehiclePage => _currentPage == _introItems.length + 1;

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _floatController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _pageTransitionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _waveController.dispose();
    _floatController.dispose();
    _pageTransitionController.dispose();
    _carModelController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  void _nextPage() {
    HapticService.light();
    if (_currentPage < _totalPages - 1) {
      _pageTransitionController.forward(from: 0);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skipOnboarding() {
    HapticService.light();
    // 차량 정보 페이지로 이동
    _pageController.animateToPage(
      _introItems.length,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeOnboarding() async {
    HapticService.medium();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);

    // 차량 정보 저장
    if (_selectedCarType != null) {
      await prefs.setString('car_type', _selectedCarType!);
    }
    if (_selectedFuelType != null) {
      await prefs.setString('fuel_type', _selectedFuelType!);
    }
    if (_carModelController.text.isNotEmpty) {
      await prefs.setString('car_model', _carModelController.text);
    }
    if (_yearController.text.isNotEmpty) {
      await prefs.setString('car_year', _yearController.text);
    }

    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 물결 배경 애니메이션
          if (!_isVehiclePage) _buildWaveBackground(),

          SafeArea(
            child: Column(
              children: [
                // 상단 스킵 버튼
                _buildHeader(),

                // 페이지 뷰
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    physics: const BouncingScrollPhysics(),
                    itemCount: _totalPages,
                    itemBuilder: (context, index) {
                      if (index < _introItems.length) {
                        return _buildIntroPage(_introItems[index], index);
                      } else if (index == _introItems.length) {
                        return _buildPermissionPage();
                      } else {
                        return _buildVehicleInfoPage();
                      }
                    },
                  ),
                ),

                // 인디케이터
                _buildIndicator(),

                // 하단 버튼
                _buildBottomButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveBackground() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return CustomPaint(
          painter: WavePainter(
            animation: _waveController.value,
            color: _currentPage < _introItems.length
                ? _introItems[_currentPage].backgroundColor
                : Colors.white,
          ),
          size: Size.infinite,
        );
      },
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 로고/앱 이름
          AnimatedOpacity(
            opacity: _isVehiclePage ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF10B981), Color(0xFF34D399)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'CarbonNavi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          // 스킵 버튼
          AnimatedOpacity(
            opacity: (_isVehiclePage || _isPermissionPage) ? 0 : 1,
            duration: const Duration(milliseconds: 300),
            child: TextButton(
              onPressed: (_isVehiclePage || _isPermissionPage) ? null : _skipOnboarding,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF6B7280),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text(
                '건너뛰기',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 권한 요청 페이지
  Widget _buildPermissionPage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 아이콘
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _locationPermissionGranted
                    ? [const Color(0xFF10B981), const Color(0xFF34D399)]
                    : [const Color(0xFF3B82F6), const Color(0xFF60A5FA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (_locationPermissionGranted
                          ? const Color(0xFF10B981)
                          : const Color(0xFF3B82F6))
                      .withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              _locationPermissionGranted
                  ? Icons.check_rounded
                  : Icons.location_on_rounded,
              size: 60,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 40),

          // 타이틀
          Text(
            _locationPermissionGranted ? '위치 권한 허용됨' : '위치 권한이 필요합니다',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F2937),
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // 설명
          Text(
            _locationPermissionGranted
                ? '정확한 경로 안내와\n실시간 교통 정보를 받을 수 있습니다'
                : '현재 위치 기반 경로 탐색과\nCO₂ 배출량 계산을 위해 필요합니다',
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF6B7280),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),

          // 권한 요청 버튼
          if (!_locationPermissionGranted)
            GestureDetector(
              onTap: _isRequestingPermission ? null : _requestLocationPermission,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isRequestingPermission)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    else
                      const Icon(Icons.location_on, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      _isRequestingPermission ? '권한 요청 중...' : '위치 권한 허용하기',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 권한 항목 리스트
          const SizedBox(height: 32),
          _buildPermissionItem(
            Icons.my_location,
            '현재 위치 확인',
            '출발지 자동 설정',
            _locationPermissionGranted,
          ),
          const SizedBox(height: 12),
          _buildPermissionItem(
            Icons.route,
            '경로 탐색',
            '정확한 거리 및 시간 계산',
            _locationPermissionGranted,
          ),
          const SizedBox(height: 12),
          _buildPermissionItem(
            Icons.eco,
            'CO₂ 배출량 계산',
            '실제 이동 거리 기반 계산',
            _locationPermissionGranted,
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionItem(IconData icon, String title, String subtitle, bool granted) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: granted
            ? const Color(0xFFECFDF5)
            : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: granted
              ? const Color(0xFF10B981).withValues(alpha: 0.3)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: granted
                  ? const Color(0xFF10B981).withValues(alpha: 0.1)
                  : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: granted ? const Color(0xFF10B981) : const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: granted ? const Color(0xFF10B981) : const Color(0xFF1F2937),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            granted ? Icons.check_circle : Icons.circle_outlined,
            color: granted ? const Color(0xFF10B981) : const Color(0xFFD1D5DB),
            size: 24,
          ),
        ],
      ),
    );
  }

  Future<void> _requestLocationPermission() async {
    setState(() {
      _isRequestingPermission = true;
    });

    try {
      final locationService = LocationService();
      final location = await locationService.getCurrentLocation();

      if (mounted) {
        setState(() {
          _locationPermissionGranted = location != null;
          _isRequestingPermission = false;
        });

        if (_locationPermissionGranted) {
          HapticService.success();
          // 자동으로 다음 페이지로 이동
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) {
            _nextPage();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isRequestingPermission = false;
        });
      }
    }
  }

  Widget _buildIntroPage(OnboardingItem item, int index) {
    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, child) {
        final floatOffset = math.sin(_floatController.value * math.pi) * 10;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 아이콘 컨테이너 with 플로팅 애니메이션
              Transform.translate(
                offset: Offset(0, floatOffset),
                child: _buildAnimatedIcon(item, index),
              ),
              const SizedBox(height: 48),

              // 타이틀 with 슬라이드 인 애니메이션
              TweenAnimationBuilder<double>(
                key: ValueKey('title_$index'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 30 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2937),
                          letterSpacing: -0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 설명
              TweenAnimationBuilder<double>(
                key: ValueKey('desc_$index'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: Opacity(
                      opacity: value,
                      child: Text(
                        item.description,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF6B7280),
                          height: 1.6,
                          letterSpacing: -0.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnimatedIcon(OnboardingItem item, int index) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('icon_$index'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              gradient: item.gradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: item.iconColor.withOpacity(0.4),
                  blurRadius: 40,
                  spreadRadius: 5,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // 물결 효과 링
                ...List.generate(3, (i) {
                  return AnimatedBuilder(
                    animation: _waveController,
                    builder: (context, child) {
                      final scale = 1.0 + (_waveController.value + i * 0.3) % 1.0 * 0.4;
                      final opacity = (1.0 - ((_waveController.value + i * 0.3) % 1.0)) * 0.3;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(opacity),
                              width: 2,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }),
                Icon(
                  item.icon,
                  size: 80,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVehicleInfoPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),

          // 헤더
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 30 * (1 - value)),
                child: Opacity(
                  opacity: value,
                  child: child,
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.directions_car_rounded,
                    size: 40,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  '차량 정보 등록',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1F2937),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '정확한 CO₂ 배출량 계산을 위해\n차량 정보를 입력해주세요',
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFF6B7280),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // 차량 유형 선택
          _buildSectionTitle('차량 유형', Icons.category_rounded),
          const SizedBox(height: 12),
          _buildCarTypeSelector(),

          const SizedBox(height: 24),

          // 연료 유형 선택
          _buildSectionTitle('연료 유형', Icons.local_gas_station_rounded),
          const SizedBox(height: 12),
          _buildFuelTypeSelector(),

          const SizedBox(height: 24),

          // 차량 모델
          _buildSectionTitle('차량 모델 (선택)', Icons.edit_rounded),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _carModelController,
            hint: '예: 소나타, K5, 아반떼',
            icon: Icons.directions_car_outlined,
          ),

          const SizedBox(height: 24),

          // 연식
          _buildSectionTitle('연식 (선택)', Icons.calendar_today_rounded),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _yearController,
            hint: '예: 2023',
            icon: Icons.date_range_outlined,
            keyboardType: TextInputType.number,
            maxLength: 4,
          ),

          const SizedBox(height: 16),

          // 안내 메시지
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF10B981),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '차량 정보는 나중에 설정에서 수정할 수 있어요',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF059669),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF6366F1)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
      ],
    );
  }

  Widget _buildCarTypeSelector() {
    final types = [
      ('sedan', '승용차', Icons.directions_car_rounded),
      ('suv', 'SUV', Icons.airport_shuttle_rounded),
      ('truck', '화물차', Icons.local_shipping_rounded),
      ('none', '차량 없음', Icons.block_rounded),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: types.map((type) {
        final isSelected = _selectedCarType == type.$1;
        return GestureDetector(
          onTap: () {
            HapticService.selection();
            setState(() => _selectedCarType = type.$1);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFE5E7EB),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  type.$3,
                  size: 20,
                  color: isSelected ? Colors.white : const Color(0xFF6B7280),
                ),
                const SizedBox(width: 8),
                Text(
                  type.$2,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFuelTypeSelector() {
    final types = [
      ('gasoline', '휘발유', const Color(0xFFEF4444)),
      ('diesel', '경유', const Color(0xFF6B7280)),
      ('lpg', 'LPG', const Color(0xFF3B82F6)),
      ('hybrid', '하이브리드', const Color(0xFF10B981)),
      ('electric', '전기', const Color(0xFF8B5CF6)),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: types.map((type) {
        final isSelected = _selectedFuelType == type.$1;
        return GestureDetector(
          onTap: () {
            HapticService.selection();
            setState(() => _selectedFuelType = type.$1);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? type.$3 : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? type.$3 : const Color(0xFFE5E7EB),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: type.$3.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : type.$3,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  type.$2,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : const Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1F2937),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: Color(0xFF9CA3AF),
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(icon, color: const Color(0xFF9CA3AF), size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          counterText: '',
        ),
      ),
    );
  }

  Widget _buildIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _totalPages,
          (index) => GestureDetector(
            onTap: () {
              _pageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _currentPage == index ? 28 : 10,
              height: 10,
              decoration: BoxDecoration(
                gradient: _currentPage == index
                    ? const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      )
                    : null,
                color: _currentPage == index ? null : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(5),
                boxShadow: _currentPage == index
                    ? [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    final isLastPage = _currentPage == _totalPages - 1;
    final buttonText = isLastPage ? '시작하기' : '다음';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: GestureDetector(
        onTap: _nextPage,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                buttonText,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedRotation(
                turns: isLastPage ? 0.25 : 0,
                duration: const Duration(milliseconds: 300),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 온보딩 아이템 데이터
class OnboardingItem {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final Gradient gradient;
  final Color backgroundColor;

  const OnboardingItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.gradient,
    required this.backgroundColor,
  });
}

/// 물결 애니메이션 페인터
class WavePainter extends CustomPainter {
  final double animation;
  final Color color;

  WavePainter({required this.animation, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final path = Path();

    // 첫 번째 물결
    path.moveTo(0, size.height * 0.7);
    for (double i = 0; i <= size.width; i++) {
      path.lineTo(
        i,
        size.height * 0.7 +
            math.sin((i / size.width * 4 * math.pi) + (animation * 2 * math.pi)) * 30 +
            math.sin((i / size.width * 2 * math.pi) + (animation * math.pi)) * 20,
      );
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    // 두 번째 물결 (더 연한)
    final paint2 = Paint()
      ..color = color.withOpacity(0.3)
      ..style = PaintingStyle.fill;

    final path2 = Path();
    path2.moveTo(0, size.height * 0.75);
    for (double i = 0; i <= size.width; i++) {
      path2.lineTo(
        i,
        size.height * 0.75 +
            math.sin((i / size.width * 3 * math.pi) + (animation * 2 * math.pi) + 1) * 25 +
            math.cos((i / size.width * 2 * math.pi) + (animation * math.pi)) * 15,
      );
    }
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();

    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) {
    return oldDelegate.animation != animation || oldDelegate.color != color;
  }
}
