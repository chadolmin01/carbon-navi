import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/route_compare/presentation/pages/route_result_page.dart';
import '../../features/navigation/presentation/pages/navigation_page.dart';
import '../../features/navigation/presentation/pages/live_driving_page.dart';
import '../../features/navigation/presentation/pages/trip_complete_page.dart';
import '../../features/reward/presentation/pages/reward_page.dart';
import '../../features/reward/presentation/pages/reward_shop_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/ubi/presentation/pages/ubi_page.dart';
import '../../shared/models/driving_feedback.dart';
import '../../shared/models/route_segment.dart';

/// 라우트 이름 상수
class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String home = '/';
  static const String routeResult = '/route-result';
  static const String navigation = '/navigation';
  static const String liveDriving = '/live-driving';
  static const String reward = '/reward';
  static const String rewardShop = '/reward-shop';
  static const String settings = '/settings';
  static const String tripComplete = '/trip-complete';
  static const String dashboard = '/dashboard';
  static const String ubi = '/ubi';
}

/// GoRouter Provider (온보딩 완료 여부에 따라 초기 경로 결정)
final routerProviderFamily = Provider.family<GoRouter, bool>((ref, onboardingCompleted) {
  return GoRouter(
    initialLocation: onboardingCompleted ? AppRoutes.home : AppRoutes.onboarding,
    debugLogDiagnostics: true,
    routes: [
      // Onboarding
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const OnboardingPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            );
          },
        ),
      ),

      // Home (지도 메인 화면)
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const HomePage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1.0).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
                child: child,
              ),
            );
          },
        ),
      ),

      // Route Result (경로 비교 결과)
      GoRoute(
        path: AppRoutes.routeResult,
        name: 'routeResult',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: RouteResultPage(
              origin: extra?['origin'] ?? '',
              destination: extra?['destination'] ?? '',
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },
          );
        },
      ),

      // Navigation (내비게이션)
      GoRoute(
        path: AppRoutes.navigation,
        name: 'navigation',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: NavigationPage(
              routeType: extra?['routeType'] ?? 'car',
              origin: extra?['origin'] ?? '',
              destination: extra?['destination'] ?? '',
              distanceKm: (extra?['distanceKm'] ?? 15.0).toDouble(),
              durationMinutes: (extra?['durationMinutes'] ?? 30).toInt(),
              co2Kg: (extra?['co2Kg'] ?? 2.5).toDouble(),
              points: (extra?['points'] ?? 50).toInt(),
              segments: extra?['segments'] != null
                  ? List<Map<String, dynamic>>.from(extra!['segments'])
                  : null,
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              );
            },
          );
        },
      ),

      // Live Driving (실시간 주행 - 센서 기반)
      GoRoute(
        path: AppRoutes.liveDriving,
        name: 'liveDriving',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: LiveDrivingPage(
              origin: extra?['origin'] ?? '',
              destination: extra?['destination'] ?? '',
              distanceKm: (extra?['distanceKm'] ?? 15.0).toDouble(),
              durationMinutes: (extra?['durationMinutes'] ?? 30).toInt(),
              expectedCo2Kg: (extra?['expectedCo2Kg'] ?? 2.0).toDouble(),
              basePoints: (extra?['basePoints'] ?? 50).toInt(),
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              );
            },
          );
        },
      ),

      // Trip Complete (주행 완료)
      GoRoute(
        path: AppRoutes.tripComplete,
        name: 'tripComplete',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;

          final tripAnalysis = extra?['tripAnalysis'] as TripAnalysis? ??
            MockTripAnalysisGenerator.generate(
              distanceKm: (extra?['distanceKm'] ?? 15.0).toDouble(),
              durationMinutes: (extra?['durationMinutes'] ?? 30).toInt(),
              expectedCo2Kg: (extra?['expectedCo2Kg'] ?? 2.0).toDouble(),
            );

          List<RouteSegment>? segments;
          if (extra?['segments'] != null) {
            segments = extra!['segments'] as List<RouteSegment>;
          }

          return CustomTransitionPage(
            key: state.pageKey,
            child: TripCompletePage(
              tripAnalysis: tripAnalysis,
              segments: segments,
              origin: extra?['origin'] ?? '',
              destination: extra?['destination'] ?? '',
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.0).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
                ),
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },
          );
        },
      ),

      // Reward (리워드 전체 페이지)
      GoRoute(
        path: AppRoutes.reward,
        name: 'reward',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const RewardPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),

      // Reward Shop
      GoRoute(
        path: AppRoutes.rewardShop,
        name: 'rewardShop',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const RewardShopPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),

      // Settings (설정)
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const SettingsPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(-1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),

      // Dashboard (대시보드)
      GoRoute(
        path: AppRoutes.dashboard,
        name: 'dashboard',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const DashboardPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
                child: child,
              ),
            );
          },
        ),
      ),

      // UBI (UBI 보험 페이지)
      GoRoute(
        path: AppRoutes.ubi,
        name: 'ubi',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const UBIPage(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.15),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              '페이지를 찾을 수 없습니다',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              state.uri.toString(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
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
});
