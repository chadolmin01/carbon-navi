import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// 빈 상태 위젯 - 데이터가 없을 때 표시
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final Color? iconColor;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: (iconColor ?? AppColors.textTertiary).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: iconColor ?? AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }

  /// 경로 없음
  factory EmptyState.noRoutes({VoidCallback? onSearch}) {
    return EmptyState(
      icon: Icons.route_outlined,
      title: '아직 이용한 경로가 없어요',
      subtitle: '경로를 검색하고 저탄소 여행을 시작해보세요!',
      iconColor: AppColors.primary,
      action: onSearch != null
          ? ElevatedButton.icon(
              onPressed: onSearch,
              icon: const Icon(Icons.search),
              label: const Text('경로 검색하기'),
            )
          : null,
    );
  }

  /// 포인트 내역 없음
  factory EmptyState.noPoints() {
    return const EmptyState(
      icon: Icons.stars_outlined,
      title: '포인트 내역이 없어요',
      subtitle: '경로를 이용하면 포인트가 적립됩니다',
      iconColor: AppColors.accent,
    );
  }

  /// 배지 없음
  factory EmptyState.noBadges() {
    return const EmptyState(
      icon: Icons.emoji_events_outlined,
      title: '아직 획득한 배지가 없어요',
      subtitle: '활동을 시작해서 배지를 모아보세요!',
      iconColor: AppColors.warning,
    );
  }

  /// 검색 결과 없음
  factory EmptyState.noSearchResults({String? query}) {
    return EmptyState(
      icon: Icons.search_off,
      title: '검색 결과가 없어요',
      subtitle: query != null ? '"$query"에 대한 결과를 찾을 수 없습니다' : null,
      iconColor: AppColors.textTertiary,
    );
  }

  /// 알림 없음
  factory EmptyState.noNotifications() {
    return const EmptyState(
      icon: Icons.notifications_off_outlined,
      title: '알림이 없어요',
      subtitle: '새로운 소식이 있으면 알려드릴게요',
      iconColor: AppColors.secondary,
    );
  }
}

/// 오류 상태 위젯
class ErrorState extends StatelessWidget {
  final String? title;
  final String? message;
  final VoidCallback? onRetry;
  final IconData icon;

  const ErrorState({
    super.key,
    this.title,
    this.message,
    this.onRetry,
    this.icon = Icons.error_outline,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title ?? '문제가 발생했어요',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('다시 시도'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 네트워크 오류
  factory ErrorState.network({VoidCallback? onRetry}) {
    return ErrorState(
      icon: Icons.wifi_off,
      title: '네트워크 연결 오류',
      message: '인터넷 연결을 확인하고 다시 시도해주세요',
      onRetry: onRetry,
    );
  }

  /// 서버 오류
  factory ErrorState.server({VoidCallback? onRetry}) {
    return ErrorState(
      icon: Icons.cloud_off,
      title: '서버 연결 실패',
      message: '잠시 후 다시 시도해주세요',
      onRetry: onRetry,
    );
  }

  /// 데이터 로드 오류
  factory ErrorState.loadFailed({VoidCallback? onRetry}) {
    return ErrorState(
      icon: Icons.sync_problem,
      title: '데이터를 불러올 수 없어요',
      message: '다시 시도해주세요',
      onRetry: onRetry,
    );
  }

  /// 위치 권한 오류
  factory ErrorState.locationPermission({VoidCallback? onSettings}) {
    return ErrorState(
      icon: Icons.location_off,
      title: '위치 권한이 필요해요',
      message: '경로 안내를 위해 위치 접근을 허용해주세요',
      onRetry: onSettings,
    );
  }
}

/// 로딩 상태 위젯
class LoadingState extends StatelessWidget {
  final String? message;

  const LoadingState({
    super.key,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
            if (message != null) ...[
              const SizedBox(height: 20),
              Text(
                message!,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// CO2 계산 중
  factory LoadingState.calculating() {
    return const LoadingState(message: 'CO₂ 배출량 계산 중...');
  }

  /// 경로 검색 중
  factory LoadingState.searching() {
    return const LoadingState(message: '최적 경로 검색 중...');
  }

  /// 데이터 로딩 중
  factory LoadingState.loading() {
    return const LoadingState(message: '로딩 중...');
  }
}

/// 성공 상태 위젯 (완료 메시지 표시)
class SuccessState extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const SuccessState({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                size: 48,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }

  /// 포인트 적립 완료
  factory SuccessState.pointsEarned({required int points, VoidCallback? onDone}) {
    return SuccessState(
      title: '+$points P 적립 완료!',
      subtitle: '포인트가 정상적으로 적립되었습니다',
      action: onDone != null
          ? ElevatedButton(
              onPressed: onDone,
              child: const Text('확인'),
            )
          : null,
    );
  }

  /// 경로 안내 완료
  factory SuccessState.navigationComplete({
    required double co2Saved,
    required int points,
    VoidCallback? onDone,
  }) {
    return SuccessState(
      title: '목적지에 도착했습니다!',
      subtitle: 'CO₂ ${co2Saved.toStringAsFixed(1)}kg 절감, +$points P 적립',
      action: onDone != null
          ? ElevatedButton(
              onPressed: onDone,
              child: const Text('홈으로'),
            )
          : null,
    );
  }
}

/// 결과 상태에 따른 위젯 빌더
class AsyncStateBuilder<T> extends StatelessWidget {
  final bool isLoading;
  final Object? error;
  final T? data;
  final Widget Function(T data) builder;
  final Widget Function()? loadingBuilder;
  final Widget Function(Object error)? errorBuilder;
  final Widget Function()? emptyBuilder;
  final VoidCallback? onRetry;

  const AsyncStateBuilder({
    super.key,
    required this.isLoading,
    this.error,
    this.data,
    required this.builder,
    this.loadingBuilder,
    this.errorBuilder,
    this.emptyBuilder,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return loadingBuilder?.call() ?? const LoadingState();
    }

    if (error != null) {
      return errorBuilder?.call(error!) ??
          ErrorState.loadFailed(onRetry: onRetry);
    }

    if (data == null) {
      return emptyBuilder?.call() ?? const EmptyState(
        icon: Icons.inbox_outlined,
        title: '데이터가 없습니다',
      );
    }

    return builder(data as T);
  }
}
