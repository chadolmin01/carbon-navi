import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 꾸미기 아이템 타입
enum DecorationType { pot, background, effect }

/// 화분 정의
enum PotType {
  classic('클래식 화분', Color(0xFFA16207), 0),
  modern('모던 화분', Color(0xFF6366F1), 500),
  gold('골드 화분', Color(0xFFF59E0B), 800);

  final String name;
  final Color color;
  final int price;
  const PotType(this.name, this.color, this.price);
}

/// 배경 정의
enum BackgroundType {
  defaultBg('기본', [Color(0xFFF0FDF4), Color(0xFFDCFCE7)], 0),
  forest('숲', [Color(0xFF064E3B), Color(0xFF065F46)], 400),
  sunset('석양', [Color(0xFFFED7AA), Color(0xFFFDBA74)], 400),
  night('별빛', [Color(0xFF1E1B4B), Color(0xFF312E81)], 450);

  final String name;
  final List<Color> colors;
  final int price;
  const BackgroundType(this.name, this.colors, this.price);
}

/// 효과 정의
enum EffectType {
  none('없음', 0),
  sparkle('반짝이', 600),
  rainbow('무지개', 800),
  firefly('반딧불', 700);

  final String name;
  final int price;
  const EffectType(this.name, this.price);
}

/// 꾸미기 상태
class DecorationState {
  final List<PotType> ownedPots;
  final List<BackgroundType> ownedBackgrounds;
  final List<EffectType> ownedEffects;
  final PotType equippedPot;
  final BackgroundType equippedBackground;
  final EffectType equippedEffect;

  const DecorationState({
    this.ownedPots = const [PotType.classic],
    this.ownedBackgrounds = const [BackgroundType.defaultBg],
    this.ownedEffects = const [EffectType.none],
    this.equippedPot = PotType.classic,
    this.equippedBackground = BackgroundType.defaultBg,
    this.equippedEffect = EffectType.none,
  });

  DecorationState copyWith({
    List<PotType>? ownedPots,
    List<BackgroundType>? ownedBackgrounds,
    List<EffectType>? ownedEffects,
    PotType? equippedPot,
    BackgroundType? equippedBackground,
    EffectType? equippedEffect,
  }) {
    return DecorationState(
      ownedPots: ownedPots ?? this.ownedPots,
      ownedBackgrounds: ownedBackgrounds ?? this.ownedBackgrounds,
      ownedEffects: ownedEffects ?? this.ownedEffects,
      equippedPot: equippedPot ?? this.equippedPot,
      equippedBackground: equippedBackground ?? this.equippedBackground,
      equippedEffect: equippedEffect ?? this.equippedEffect,
    );
  }

  bool ownsPot(PotType pot) => ownedPots.contains(pot);
  bool ownsBackground(BackgroundType bg) => ownedBackgrounds.contains(bg);
  bool ownsEffect(EffectType effect) => ownedEffects.contains(effect);
}

/// 꾸미기 Provider
class DecorationNotifier extends StateNotifier<DecorationState> {
  DecorationNotifier() : super(const DecorationState());

  /// 화분 구매
  void buyPot(PotType pot) {
    if (!state.ownsPot(pot)) {
      state = state.copyWith(
        ownedPots: [...state.ownedPots, pot],
      );
    }
  }

  /// 배경 구매
  void buyBackground(BackgroundType bg) {
    if (!state.ownsBackground(bg)) {
      state = state.copyWith(
        ownedBackgrounds: [...state.ownedBackgrounds, bg],
      );
    }
  }

  /// 효과 구매
  void buyEffect(EffectType effect) {
    if (!state.ownsEffect(effect)) {
      state = state.copyWith(
        ownedEffects: [...state.ownedEffects, effect],
      );
    }
  }

  /// 화분 장착
  void equipPot(PotType pot) {
    if (state.ownsPot(pot)) {
      state = state.copyWith(equippedPot: pot);
    }
  }

  /// 배경 장착
  void equipBackground(BackgroundType bg) {
    if (state.ownsBackground(bg)) {
      state = state.copyWith(equippedBackground: bg);
    }
  }

  /// 효과 장착
  void equipEffect(EffectType effect) {
    if (state.ownsEffect(effect)) {
      state = state.copyWith(equippedEffect: effect);
    }
  }
}

final decorationProvider =
    StateNotifierProvider<DecorationNotifier, DecorationState>((ref) {
  return DecorationNotifier();
});
