import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/overlay/presentation/widgets/floating_overlay_widget.dart';

/// 플로팅 오버레이 엔트리포인트 (Android 전용)
@pragma('vm:entry-point')
void overlayMain() {
  if (kIsWeb) return;

  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: FloatingOverlayWidget(),
    ),
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    const ProviderScope(
      child: CarbonNaviApp(),
    ),
  );
}

/// CarbonNavi 메인 앱
class CarbonNaviApp extends StatefulWidget {
  const CarbonNaviApp({super.key});

  @override
  State<CarbonNaviApp> createState() => _CarbonNaviAppState();
}

class _CarbonNaviAppState extends State<CarbonNaviApp> {
  bool _showSplash = true;
  bool? _onboardingCompleted;
  bool _fontsLoaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // 온보딩 완료 여부 확인
    final prefs = await SharedPreferences.getInstance();
    final completed = prefs.getBool('onboarding_completed') ?? false;

    setState(() {
      _onboardingCompleted = completed;
    });
  }

  /// 스플래시 화면에서 폰트 로딩 완료 콜백
  void _onFontsLoaded() {
    if (mounted && !_fontsLoaded) {
      setState(() {
        _fontsLoaded = true;
        _showSplash = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 스플래시 표시 중 (폰트 로딩 또는 온보딩 상태 확인 중)
    if (_showSplash || _onboardingCompleted == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: _SplashScreen(onFontsLoaded: _onFontsLoaded),
      );
    }

    // 메인 앱
    final router = GoRouter(
      initialLocation: _onboardingCompleted! ? AppRoutes.home : AppRoutes.onboarding,
      debugLogDiagnostics: true,
      routes: appRoutes,
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('페이지를 찾을 수 없습니다', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('홈으로 돌아가기'),
              ),
            ],
          ),
        ),
      ),
    );

    return MaterialApp.router(
      title: 'CarbonNavi',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

/// 스플래시 화면
class _SplashScreen extends StatefulWidget {
  final VoidCallback onFontsLoaded;

  const _SplashScreen({required this.onFontsLoaded});

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // 폰트 로딩 완료 대기 후 콜백 호출
    _waitForFontsAndNotify();
  }

  Future<void> _waitForFontsAndNotify() async {
    // 최소 스플래시 시간 + 폰트 로딩 대기
    await Future.delayed(const Duration(milliseconds: 500));

    // 첫 프레임 렌더링 완료 대기 (아이콘들이 렌더링되어 폰트 로딩 트리거)
    await Future.delayed(const Duration(milliseconds: 1500));

    // 콜백 호출
    if (mounted) {
      widget.onFontsLoaded();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 기존 스플래시 UI
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF10B981).withValues(
                                alpha: 0.3 + (_pulseAnimation.value - 0.9) * 1.5,
                              ),
                              blurRadius: 30 + (_pulseAnimation.value - 0.9) * 50,
                              spreadRadius: 5 + (_pulseAnimation.value - 0.9) * 20,
                            ),
                          ],
                        ),
                        child: CustomPaint(
                          painter: _LeafPainter(glowIntensity: _pulseAnimation.value),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'CarbonNavi',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF10B981),
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Eco Drive & Grow',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF10B981).withValues(alpha: 0.7),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Material Icons + Pretendard 폰트 프리로더 (화면에 보이지 않음)
          const Offstage(
            offstage: true,
            child: Column(
              children: [
                // 한글 폰트 프리로드 (Pretendard) - 온보딩에서 사용되는 텍스트
                Text('위치 권한이 필요합니다', style: TextStyle(fontWeight: FontWeight.w400)),
                Text('정확한 경로 안내', style: TextStyle(fontWeight: FontWeight.w500)),
                Text('친환경 경로 비교', style: TextStyle(fontWeight: FontWeight.w600)),
                Text('포인트 적립', style: TextStyle(fontWeight: FontWeight.w700)),
                Text('시작하기', style: TextStyle(fontWeight: FontWeight.w800)),
                Text('차량 정보 등록'),
                Text('현재 위치 확인'),
                Text('CO₂ 배출량 계산'),
                // 홈/네비게이션 아이콘
                Icon(Icons.home_rounded),
                Icon(Icons.home_outlined),
                Icon(Icons.people_rounded),
                Icon(Icons.people_outline),
                Icon(Icons.park_rounded),
                Icon(Icons.park_outlined),
                Icon(Icons.card_giftcard_rounded),
                Icon(Icons.card_giftcard_outlined),
                Icon(Icons.settings_rounded),
                Icon(Icons.settings_outlined),
                Icon(Icons.eco),
                Icon(Icons.eco_rounded),
                Icon(Icons.search),
                Icon(Icons.route),
                Icon(Icons.chevron_right),
                Icon(Icons.arrow_back),
                Icon(Icons.location_on),
                Icon(Icons.location_on_rounded),
                Icon(Icons.trip_origin),
                Icon(Icons.shield),
                Icon(Icons.star_rounded),
                Icon(Icons.history_rounded),
                Icon(Icons.work_rounded),
                Icon(Icons.flash_on),
                Icon(Icons.error_outline),
                // 온보딩 아이콘
                Icon(Icons.compare_arrows_rounded),
                Icon(Icons.stars_rounded),
                Icon(Icons.emoji_events_rounded),
                Icon(Icons.check_rounded),
                Icon(Icons.my_location),
                Icon(Icons.check_circle),
                Icon(Icons.circle_outlined),
                Icon(Icons.directions_car_rounded),
                Icon(Icons.category_rounded),
                Icon(Icons.local_gas_station_rounded),
                Icon(Icons.edit_rounded),
                Icon(Icons.calendar_today_rounded),
                Icon(Icons.airport_shuttle_rounded),
                Icon(Icons.local_shipping_rounded),
                Icon(Icons.block_rounded),
                Icon(Icons.info_outline_rounded),
                Icon(Icons.arrow_forward_rounded),
                Icon(Icons.directions_car_outlined),
                Icon(Icons.date_range_outlined),
                // 전체 메뉴 아이콘
                Icon(Icons.grid_view_rounded),
                Icon(Icons.grid_view_outlined),
                Icon(Icons.person_rounded),
                Icon(Icons.person_outline),
                Icon(Icons.map_rounded),
                Icon(Icons.store_rounded),
                Icon(Icons.fitness_center_rounded),
                Icon(Icons.bar_chart_rounded),
                Icon(Icons.notifications_rounded),
                Icon(Icons.help_outline_rounded),
                Icon(Icons.clear_rounded),
                Icon(Icons.search_rounded),
                // 검색 페이지 아이콘
                Icon(Icons.subway_rounded),
                Icon(Icons.train_rounded),
                Icon(Icons.flight_rounded),
                Icon(Icons.close),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 잎사귀 페인터
class _LeafPainter extends CustomPainter {
  final double glowIntensity;

  _LeafPainter({required this.glowIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final leafColor = Color.lerp(
      const Color(0xFF10B981),
      const Color(0xFF34D399),
      (glowIntensity - 0.9) * 5,
    )!;

    final leafPaint = Paint()
      ..color = leafColor
      ..style = PaintingStyle.fill;

    final leafPath = Path();
    final leafWidth = size.width * 0.5;
    final leafHeight = size.height * 0.6;

    leafPath.moveTo(center.dx, center.dy - leafHeight / 2);
    leafPath.cubicTo(
      center.dx + leafWidth * 0.8, center.dy - leafHeight * 0.3,
      center.dx + leafWidth * 0.6, center.dy + leafHeight * 0.3,
      center.dx, center.dy + leafHeight / 2,
    );
    leafPath.cubicTo(
      center.dx - leafWidth * 0.6, center.dy + leafHeight * 0.3,
      center.dx - leafWidth * 0.8, center.dy - leafHeight * 0.3,
      center.dx, center.dy - leafHeight / 2,
    );
    canvas.drawPath(leafPath, leafPaint);

    // 잎맥
    final veinPaint = Paint()
      ..color = const Color(0xFF059669)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(center.dx, center.dy - leafHeight * 0.35),
      Offset(center.dx, center.dy + leafHeight * 0.35),
      veinPaint,
    );

    for (int i = 0; i < 3; i++) {
      final yOffset = -leafHeight * 0.15 + i * leafHeight * 0.2;
      final xExtend = leafWidth * (0.25 - i * 0.05);
      veinPaint.strokeWidth = 1.5 - i * 0.3;

      canvas.drawLine(
        Offset(center.dx, center.dy + yOffset),
        Offset(center.dx + xExtend, center.dy + yOffset + leafHeight * 0.1),
        veinPaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy + yOffset),
        Offset(center.dx - xExtend, center.dy + yOffset + leafHeight * 0.1),
        veinPaint,
      );
    }

    // 반짝임
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4 + (glowIntensity - 0.9) * 2)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(center.dx + leafWidth * 0.15, center.dy - leafHeight * 0.15),
      4 + (glowIntensity - 0.9) * 10,
      highlightPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LeafPainter oldDelegate) {
    return oldDelegate.glowIntensity != glowIntensity;
  }
}
