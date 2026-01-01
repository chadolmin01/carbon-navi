import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/overlay/presentation/widgets/floating_overlay_widget.dart';

/// 온보딩 완료 여부 Provider
final onboardingCompletedProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('onboarding_completed') ?? false;
});

/// 플로팅 오버레이 엔트리포인트 (Android 전용)
/// 다른 앱 위에 표시되는 오버레이 UI
/// 웹에서는 사용되지 않음
@pragma('vm:entry-point')
void overlayMain() {
  if (kIsWeb) return; // 웹에서는 실행 안함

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

  // 상태바 스타일 설정
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // 화면 방향 고정 (세로)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    // Riverpod ProviderScope로 앱 감싸기
    const ProviderScope(
      child: CarbonNaviApp(),
    ),
  );
}

/// CarbonNavi 메인 앱
class CarbonNaviApp extends ConsumerWidget {
  const CarbonNaviApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 온보딩 완료 여부 확인
    final onboardingAsync = ref.watch(onboardingCompletedProvider);

    return onboardingAsync.when(
      data: (completed) {
        // GoRouter 인스턴스 가져오기
        final router = ref.watch(routerProviderFamily(completed));

        return MaterialApp.router(
          title: 'CarbonNavi',
          debugShowCheckedModeBanner: false,

          // 테마 설정
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,

          // go_router 설정
          routerConfig: router,

          // 로케일 설정 (한국어)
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
      },
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text(
                  'CarbonNavi',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      error: (error, stack) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: Text('오류가 발생했습니다: $error'),
          ),
        ),
      ),
    );
  }
}
