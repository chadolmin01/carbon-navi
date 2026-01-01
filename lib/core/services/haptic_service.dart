import 'package:flutter/services.dart';

/// 홉틱 피드백 서비스 - 터치 시 진동 피드백
class HapticService {
  /// 가벼운 터치 (버튼 탭, 선택)
  static void light() => HapticFeedback.lightImpact();

  /// 중간 강도 (성공, 완료)
  static void medium() => HapticFeedback.mediumImpact();

  /// 강한 진동 (에러, 경고)
  static void heavy() => HapticFeedback.heavyImpact();

  /// 선택 클릭 (탭, 스위치)
  static void selection() => HapticFeedback.selectionClick();

  /// 성공 피드백
  static void success() => HapticFeedback.mediumImpact();

  /// 에러 피드백
  static void error() => HapticFeedback.heavyImpact();

  /// 포인트 획득
  static void reward() {
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 100), () {
      HapticFeedback.lightImpact();
    });
  }
}
