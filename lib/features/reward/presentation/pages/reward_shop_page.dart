import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../tree/presentation/providers/tree_provider.dart';
import '../../../tree/presentation/providers/decoration_provider.dart';
import '../providers/reward_provider.dart';

/// 깔끔한 선반 스타일 상점 페이지 + PASS 시스템
class RewardShopPage extends ConsumerStatefulWidget {
  const RewardShopPage({super.key});

  @override
  ConsumerState<RewardShopPage> createState() => _RewardShopPageState();
}

class _RewardShopPageState extends ConsumerState<RewardShopPage>
    with TickerProviderStateMixin {
  late TabController _tabController;

  // 타임세일 타이머
  Timer? _saleTimer;
  int _saleTimeLeft = 3600;
  int _currentSaleIndex = 0;

  // PASS 시스템 진행도 (데모용)
  final int _passLevel = 3;
  final int _passExp = 650;
  final int _passMaxExp = 1000;

  final List<TimeSaleItem> _timeSaleItems = [
    TimeSaleItem(
      name: '메가 번들',
      description: '물방울 20개 + 비료 5개 + 햇볕 만땅',
      originalPrice: 650,
      salePrice: 399,
      icon: '🎁',
      color: const Color(0xFFEC4899),
      discountPercent: 39,
    ),
    TimeSaleItem(
      name: '프리미엄 비료 5개',
      description: '2배 효과 비료 대량 팩!',
      originalPrice: 1250,
      salePrice: 749,
      icon: '✨',
      color: const Color(0xFF10B981),
      discountPercent: 40,
    ),
    TimeSaleItem(
      name: '물방울 50개',
      description: '물방울 초대형 팩!',
      originalPrice: 800,
      salePrice: 499,
      icon: '💧',
      color: const Color(0xFF3B82F6),
      discountPercent: 38,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _startSaleTimer();
  }

  void _startSaleTimer() {
    _saleTimeLeft = 1800 + math.Random().nextInt(5400);
    _saleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_saleTimeLeft > 0) {
          _saleTimeLeft--;
        } else {
          _currentSaleIndex = (_currentSaleIndex + 1) % _timeSaleItems.length;
          _saleTimeLeft = 1800 + math.Random().nextInt(5400);
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _saleTimer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final rewardState = ref.watch(rewardProvider);
    final treeState = ref.watch(treeProvider);
    final userPoints = rewardState.totalPoints;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 깔끔한 헤더
            _buildHeader(context, userPoints, treeState),

            // 탭바
            _buildTabBar(),

            // 탭 내용
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildGrowthItemsTab(userPoints),
                  _buildDecorationTab(userPoints),
                  _buildPassTab(),
                  _buildDonationTab(userPoints),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int userPoints, TreeState treeState) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단 네비게이션 + 재화
          Row(
            children: [
              // 뒤로가기
              GestureDetector(
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Color(0xFF64748B)),
                ),
              ),
              const SizedBox(width: 12),

              // 상점 제목
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.storefront, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '에코 상점',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    '친환경 아이템을 구매하세요',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // 재화 표시
              _buildCurrencyChip('💧', '${treeState.waterDrops}', const Color(0xFF3B82F6)),
              const SizedBox(width: 6),
              _buildPointsChipWithAdd(userPoints),
            ],
          ),

          const SizedBox(height: 14),

          // 타임세일 배너 (오버플로우 없이)
          _buildTimeSaleBanner(),
        ],
      ),
    );
  }

  Widget _buildCurrencyChip(String icon, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsChipWithAdd(int points) {
    return GestureDetector(
      onTap: () => _showPointsPurchaseDialog(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFF59E0B).withValues(alpha: 0.15),
              const Color(0xFFF59E0B).withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⭐', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text(
              '$points',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(
                Icons.add,
                size: 10,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSaleBanner() {
    final saleItem = _timeSaleItems[_currentSaleIndex];

    return GestureDetector(
      onTap: () => _showTimeSalePurchaseDialog(saleItem),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              saleItem.color.withValues(alpha: 0.15),
              saleItem.color.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: saleItem.color.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // 타임세일 뱃지
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  const Text(
                    '⚡ SALE',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatTime(_saleTimeLeft),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // 아이템 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(saleItem.icon, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          saleItem.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    saleItem.description,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // 가격
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '-${saleItem.discountPercent}%',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${saleItem.originalPrice}P',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                Row(
                  children: [
                    const Text('⭐', style: TextStyle(fontSize: 12)),
                    const SizedBox(width: 2),
                    Text(
                      '${saleItem.salePrice}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: saleItem.color,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: const Color(0xFF64748B),
        indicator: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.accent],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🌱', style: TextStyle(fontSize: 12)),
                SizedBox(width: 3),
                Text('성장'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🎨', style: TextStyle(fontSize: 12)),
                SizedBox(width: 3),
                Text('꾸미기'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🎫', style: TextStyle(fontSize: 12)),
                SizedBox(width: 3),
                Text('PASS'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('🌍', style: TextStyle(fontSize: 12)),
                SizedBox(width: 3),
                Text('기부'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthItemsTab(int userPoints) {
    final items = [
      ShopItem(
        id: 'water_3',
        name: '물방울 3개',
        description: '나무에게 물을 줄 수 있어요',
        price: 50,
        icon: '💧',
        color: const Color(0xFF3B82F6),
        category: '물방울',
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(3),
      ),
      ShopItem(
        id: 'water_10',
        name: '물방울 10개',
        description: '더 많은 물방울을 한번에!',
        price: 150,
        icon: '💧',
        color: const Color(0xFF3B82F6),
        category: '물방울',
        badge: 'HOT',
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(10),
      ),
      ShopItem(
        id: 'water_30',
        name: '물방울 30개',
        description: '물방울 대량 팩!',
        price: 400,
        icon: '💧',
        color: const Color(0xFF3B82F6),
        category: '물방울',
        badge: 'BEST',
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(30),
      ),
      ShopItem(
        id: 'fertilizer_1',
        name: '비료 1개',
        description: '나무 성장을 촉진해요',
        price: 100,
        icon: '🌿',
        color: const Color(0xFF10B981),
        category: '비료',
        onPurchase: () => ref.read(treeProvider.notifier).addFertilizer(1),
      ),
      ShopItem(
        id: 'fertilizer_5',
        name: '비료 5개',
        description: '비료를 모아서 구매하세요',
        price: 450,
        icon: '🌿',
        color: const Color(0xFF10B981),
        category: '비료',
        badge: 'SALE',
        onPurchase: () => ref.read(treeProvider.notifier).addFertilizer(5),
      ),
      ShopItem(
        id: 'premium_fertilizer',
        name: '프리미엄 비료',
        description: '2배 효과의 특별한 비료!',
        price: 250,
        icon: '✨',
        color: const Color(0xFFF59E0B),
        category: '비료',
        badge: 'PRO',
        onPurchase: () {
          ref.read(treeProvider.notifier).addFertilizer(1);
        },
      ),
      ShopItem(
        id: 'sunshine_boost',
        name: '햇볕 부스터',
        description: '햇볕 게이지 +30% 충전',
        price: 80,
        icon: '☀️',
        color: const Color(0xFFF59E0B),
        category: '햇볕',
        onPurchase: () => ref.read(treeProvider.notifier).addSunlight(30),
      ),
      ShopItem(
        id: 'sunshine_full',
        name: '햇볕 만땅',
        description: '햇볕 게이지 100% 충전!',
        price: 200,
        icon: '🌞',
        color: const Color(0xFFF59E0B),
        category: '햇볕',
        badge: 'HOT',
        onPurchase: () => ref.read(treeProvider.notifier).addSunlight(100),
      ),
      ShopItem(
        id: 'growth_bundle',
        name: '성장 번들',
        description: '물방울 5개 + 비료 2개 세트',
        price: 280,
        icon: '🎁',
        color: const Color(0xFFEC4899),
        category: '번들',
        badge: 'SET',
        onPurchase: () {
          ref.read(treeProvider.notifier).addWaterDrops(5);
          ref.read(treeProvider.notifier).addFertilizer(2);
        },
      ),
    ];

    return _buildShelfGrid(items, userPoints);
  }

  Widget _buildDecorationTab(int userPoints) {
    final decorState = ref.watch(decorationProvider);

    final items = [
      // 화분
      ShopItem(
        id: 'pot_classic',
        name: '클래식 화분',
        description: '기본 테라코타 화분',
        price: 0,
        icon: '🪴',
        color: const Color(0xFFA16207),
        category: '화분',
        isOwned: decorState.ownsPot(PotType.classic),
        isEquipped: decorState.equippedPot == PotType.classic,
        onPurchase: () => _equipDecoration('pot', PotType.classic),
      ),
      ShopItem(
        id: 'pot_modern',
        name: '모던 화분',
        description: '세련된 흰색 화분',
        price: 500,
        icon: '🏺',
        color: const Color(0xFF6366F1),
        category: '화분',
        isOwned: decorState.ownsPot(PotType.modern),
        isEquipped: decorState.equippedPot == PotType.modern,
        onPurchase: () => _buyAndEquipDecoration('pot', PotType.modern, 500, userPoints),
      ),
      ShopItem(
        id: 'pot_gold',
        name: '골드 화분',
        description: '황금빛 럭셔리 화분',
        price: 800,
        icon: '🏆',
        color: const Color(0xFFF59E0B),
        category: '화분',
        badge: 'LTD',
        isOwned: decorState.ownsPot(PotType.gold),
        isEquipped: decorState.equippedPot == PotType.gold,
        onPurchase: () => _buyAndEquipDecoration('pot', PotType.gold, 800, userPoints),
      ),
      // 배경
      ShopItem(
        id: 'bg_default',
        name: '기본 배경',
        description: '깨끗한 녹색 테마',
        price: 0,
        icon: '🌿',
        color: const Color(0xFF10B981),
        category: '배경',
        isOwned: decorState.ownsBackground(BackgroundType.defaultBg),
        isEquipped: decorState.equippedBackground == BackgroundType.defaultBg,
        onPurchase: () => _equipDecoration('bg', BackgroundType.defaultBg),
      ),
      ShopItem(
        id: 'bg_forest',
        name: '숲 배경',
        description: '푸른 숲 테마 배경',
        price: 400,
        icon: '🌲',
        color: const Color(0xFF059669),
        category: '배경',
        isOwned: decorState.ownsBackground(BackgroundType.forest),
        isEquipped: decorState.equippedBackground == BackgroundType.forest,
        onPurchase: () => _buyAndEquipDecoration('bg', BackgroundType.forest, 400, userPoints),
      ),
      ShopItem(
        id: 'bg_sunset',
        name: '석양 배경',
        description: '따뜻한 노을 배경',
        price: 400,
        icon: '🌅',
        color: const Color(0xFFEA580C),
        category: '배경',
        isOwned: decorState.ownsBackground(BackgroundType.sunset),
        isEquipped: decorState.equippedBackground == BackgroundType.sunset,
        onPurchase: () => _buyAndEquipDecoration('bg', BackgroundType.sunset, 400, userPoints),
      ),
      ShopItem(
        id: 'bg_night',
        name: '별빛 배경',
        description: '밤하늘 별빛 테마',
        price: 450,
        icon: '🌙',
        color: const Color(0xFF6366F1),
        category: '배경',
        badge: 'NEW',
        isOwned: decorState.ownsBackground(BackgroundType.night),
        isEquipped: decorState.equippedBackground == BackgroundType.night,
        onPurchase: () => _buyAndEquipDecoration('bg', BackgroundType.night, 450, userPoints),
      ),
      // 효과
      ShopItem(
        id: 'effect_none',
        name: '효과 없음',
        description: '기본 상태',
        price: 0,
        icon: '⭕',
        color: const Color(0xFF94A3B8),
        category: '효과',
        isOwned: true,
        isEquipped: decorState.equippedEffect == EffectType.none,
        onPurchase: () => _equipDecoration('effect', EffectType.none),
      ),
      ShopItem(
        id: 'effect_sparkle',
        name: '반짝이 효과',
        description: '나무 주변 반짝임 효과',
        price: 600,
        icon: '✨',
        color: const Color(0xFFEAB308),
        category: '효과',
        badge: 'HOT',
        isOwned: decorState.ownsEffect(EffectType.sparkle),
        isEquipped: decorState.equippedEffect == EffectType.sparkle,
        onPurchase: () => _buyAndEquipDecoration('effect', EffectType.sparkle, 600, userPoints),
      ),
      ShopItem(
        id: 'effect_rainbow',
        name: '무지개 효과',
        description: '무지개빛 오로라 효과',
        price: 800,
        icon: '🌈',
        color: const Color(0xFFEC4899),
        category: '효과',
        badge: 'LTD',
        isOwned: decorState.ownsEffect(EffectType.rainbow),
        isEquipped: decorState.equippedEffect == EffectType.rainbow,
        onPurchase: () => _buyAndEquipDecoration('effect', EffectType.rainbow, 800, userPoints),
      ),
      ShopItem(
        id: 'effect_firefly',
        name: '반딧불 효과',
        description: '반딧불이 반짝 효과',
        price: 700,
        icon: '🪲',
        color: const Color(0xFF84CC16),
        category: '효과',
        badge: 'NEW',
        isOwned: decorState.ownsEffect(EffectType.firefly),
        isEquipped: decorState.equippedEffect == EffectType.firefly,
        onPurchase: () => _buyAndEquipDecoration('effect', EffectType.firefly, 700, userPoints),
      ),
    ];

    return _buildDecorationGrid(items, userPoints);
  }

  void _equipDecoration(String type, dynamic item) {
    HapticService.selection();
    final notifier = ref.read(decorationProvider.notifier);

    if (type == 'pot') {
      notifier.equipPot(item as PotType);
    } else if (type == 'bg') {
      notifier.equipBackground(item as BackgroundType);
    } else if (type == 'effect') {
      notifier.equipEffect(item as EffectType);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('장착 완료!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _buyAndEquipDecoration(String type, dynamic item, int price, int userPoints) {
    final decorState = ref.read(decorationProvider);
    final notifier = ref.read(decorationProvider.notifier);

    // 이미 보유중이면 장착만
    bool alreadyOwned = false;
    if (type == 'pot') {
      alreadyOwned = decorState.ownsPot(item as PotType);
    } else if (type == 'bg') {
      alreadyOwned = decorState.ownsBackground(item as BackgroundType);
    } else if (type == 'effect') {
      alreadyOwned = decorState.ownsEffect(item as EffectType);
    }

    if (alreadyOwned) {
      _equipDecoration(type, item);
      return;
    }

    // 포인트 부족
    if (userPoints < price) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('포인트가 부족합니다'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    // 구매 + 장착
    HapticService.success();
    if (type == 'pot') {
      notifier.buyPot(item as PotType);
      notifier.equipPot(item);
    } else if (type == 'bg') {
      notifier.buyBackground(item as BackgroundType);
      notifier.equipBackground(item);
    } else if (type == 'effect') {
      notifier.buyEffect(item as EffectType);
      notifier.equipEffect(item);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('구매 및 장착 완료!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildDecorationGrid(List<ShopItem> items, int userPoints) {
    // 카테고리별로 그룹화
    final categories = <String, List<ShopItem>>{};
    for (final item in items) {
      categories.putIfAbsent(item.category, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: categories.entries.map((entry) {
        return _buildDecorationSection(entry.key, entry.value, userPoints);
      }).toList(),
    );
  }

  Widget _buildDecorationSection(String category, List<ShopItem> items, int userPoints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 섹션 헤더
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),

        // 아이템 그리드
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) => _buildDecorationItem(item, userPoints)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDecorationItem(ShopItem item, int userPoints) {
    final canBuy = userPoints >= item.price || item.isOwned;
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 32 - 32) / 4;

    return GestureDetector(
      onTap: canBuy ? () => item.onPurchase?.call() : null,
      child: SizedBox(
        width: itemWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 아이템 박스
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: item.isEquipped
                        ? item.color.withValues(alpha: 0.2)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: item.isEquipped
                          ? item.color
                          : canBuy
                              ? item.color.withValues(alpha: 0.5)
                              : const Color(0xFFE2E8F0),
                      width: item.isEquipped ? 3 : canBuy ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(item.icon, style: const TextStyle(fontSize: 28)),
                  ),
                ),
                // 장착 표시
                if (item.isEquipped)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, size: 10, color: Colors.white),
                    ),
                  ),
                // 배지
                if (item.badge != null && !item.isEquipped)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _getBadgeColors(item.badge!),
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.badge!,
                        style: const TextStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),

            // 이름
            Text(
              item.name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: item.isOwned
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF94A3B8),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // 가격/상태
            if (item.isEquipped)
              const Text(
                '장착중',
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w600,
                ),
              )
            else if (item.isOwned)
              const Text(
                '보유중',
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              )
            else if (item.price == 0)
              const Text(
                '무료',
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('P', style: TextStyle(fontSize: 8)),
                  Text(
                    '${item.price}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: canBuy ? item.color : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationTab(int userPoints) {
    final items = [
      ShopItem(
        id: 'donate_tree',
        name: '나무 심기',
        description: '실제 나무 1그루를 심어요',
        price: 200,
        icon: '🌳',
        color: const Color(0xFF10B981),
        category: '환경',
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_ocean',
        name: '해양 정화',
        description: '바다를 깨끗하게 해요',
        price: 300,
        icon: '🌊',
        color: const Color(0xFF0EA5E9),
        category: '환경',
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_animal',
        name: '동물 보호',
        description: '멸종위기 동물을 지켜요',
        price: 250,
        icon: '🐼',
        color: const Color(0xFF22C55E),
        category: '환경',
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_air',
        name: '대기질 개선',
        description: '깨끗한 공기를 위해',
        price: 350,
        icon: '🌬️',
        color: const Color(0xFF8B5CF6),
        category: '환경',
        isDonation: true,
        badge: 'REC',
      ),
      ShopItem(
        id: 'donate_forest',
        name: '숲 복원',
        description: '산불 피해 숲 복원',
        price: 400,
        icon: '🏔️',
        color: const Color(0xFF059669),
        category: '환경',
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_coral',
        name: '산호초 살리기',
        description: '바다 생태계 보호',
        price: 350,
        icon: '🐠',
        color: const Color(0xFF06B6D4),
        category: '환경',
        isDonation: true,
        badge: 'NEW',
      ),
    ];

    return _buildShelfGrid(items, userPoints);
  }

  /// PASS 시스템 탭 - 세로 사다리/줄기 스타일
  Widget _buildPassTab() {
    final passRewards = [
      PassReward(level: 1, icon: '💧', name: '물방울 3개', isClaimed: true),
      PassReward(level: 2, icon: '🌿', name: '비료 1개', isClaimed: true),
      PassReward(level: 3, icon: '☀️', name: '햇볕 부스터', isClaimed: true, isPremium: true),
      PassReward(level: 4, icon: '💧', name: '물방울 5개', isClaimed: false),
      PassReward(level: 5, icon: '✨', name: '반짝이 효과', isClaimed: false, isPremium: true),
      PassReward(level: 6, icon: '🌿', name: '비료 3개', isClaimed: false),
      PassReward(level: 7, icon: '🎁', name: '성장 번들', isClaimed: false),
      PassReward(level: 8, icon: '🪴', name: '모던 화분', isClaimed: false, isPremium: true),
      PassReward(level: 9, icon: '💧', name: '물방울 10개', isClaimed: false),
      PassReward(level: 10, icon: '🌳', name: '특별 나무 스킨', isClaimed: false, isPremium: true),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // PASS 헤더 카드
          _buildPassHeaderCard(),
          const SizedBox(height: 20),

          // PASS 보상 트랙 - 세로 사다리 스타일
          _buildPassLadderTrack(passRewards),
        ],
      ),
    );
  }

  /// 세로 사다리/줄기 스타일의 PASS 트랙
  Widget _buildPassLadderTrack(List<PassReward> rewards) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단 타이틀
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.trending_up, color: Color(0xFF10B981), size: 20),
              ),
              const SizedBox(width: 10),
              const Text(
                '시즌 보상 트랙',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_passLevel / 10',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 세로 사다리
          ...rewards.asMap().entries.map((entry) {
            final index = entry.key;
            final reward = entry.value;
            final isLast = index == rewards.length - 1;
            return _buildLadderNode(reward, isLast);
          }),
        ],
      ),
    );
  }

  /// 사다리 노드 (줄기 + 보상)
  Widget _buildLadderNode(PassReward reward, bool isLast) {
    final isUnlocked = reward.level <= _passLevel;
    final isCurrent = reward.level == _passLevel + 1;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 왼쪽: 줄기 (세로선 + 노드)
        SizedBox(
          width: 50,
          child: Column(
            children: [
              // 노드 (원형)
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isUnlocked
                      ? const Color(0xFF10B981)
                      : isCurrent
                          ? const Color(0xFF10B981).withValues(alpha: 0.3)
                          : const Color(0xFFE2E8F0),
                  border: isCurrent
                      ? Border.all(color: const Color(0xFF10B981), width: 3)
                      : null,
                  boxShadow: isUnlocked
                      ? [
                          BoxShadow(
                            color: const Color(0xFF10B981).withValues(alpha: 0.4),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: isUnlocked
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : Text(
                          '${reward.level}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                          ),
                        ),
                ),
              ),
              // 세로선 (마지막 아이템 제외)
              if (!isLast)
                Container(
                  width: 4,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isUnlocked
                          ? [const Color(0xFF10B981), const Color(0xFF10B981).withValues(alpha: 0.5)]
                          : [const Color(0xFFE2E8F0), const Color(0xFFE2E8F0)],
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),

        // 오른쪽: 보상 카드
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : 18),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: reward.isPremium
                  ? const Color(0xFFFEF3C7).withValues(alpha: 0.5)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: reward.isPremium
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                    : isUnlocked
                        ? const Color(0xFF10B981).withValues(alpha: 0.3)
                        : const Color(0xFFE2E8F0),
                width: reward.isPremium || isUnlocked ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                // 아이콘
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: reward.isPremium
                        ? const Color(0xFFFEF3C7)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: reward.isPremium
                        ? Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3))
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      reward.icon,
                      style: TextStyle(
                        fontSize: 20,
                        color: isUnlocked ? null : Colors.grey.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // 이름
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            reward.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isUnlocked
                                  ? const Color(0xFF1E293B)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                          if (reward.isPremium) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFF59E0B), Color(0xFFEAB308)],
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                '✨',
                                style: TextStyle(fontSize: 8),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        reward.isPremium ? '프리미엄 전용' : '기본 보상',
                        style: TextStyle(
                          fontSize: 10,
                          color: reward.isPremium
                              ? const Color(0xFFD97706)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),

                // 상태 버튼
                _buildRewardButton(reward, isUnlocked),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRewardButton(PassReward reward, bool isUnlocked) {
    if (reward.isClaimed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.check, size: 16, color: Color(0xFF10B981)),
      );
    } else if (isUnlocked) {
      return GestureDetector(
        onTap: () {
          HapticService.success();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Text(reward.icon, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Text('${reward.name}을(를) 받았습니다!'),
                ],
              ),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.accent],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            '수령',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.lock, size: 14, color: Color(0xFF94A3B8)),
      );
    }
  }

  Widget _buildPassHeaderCard() {
    final progress = _passExp / _passMaxExp;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF10B981),
            const Color(0xFF059669),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text('🎫', style: TextStyle(fontSize: 28)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text(
                          'ECO PASS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Season 1',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '친환경 주행으로 보상을 받으세요!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Lv.$_passLevel',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 진행률 바
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Lv.$_passLevel',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '$_passExp / $_passMaxExp XP',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  Text(
                    'Lv.${_passLevel + 1}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 프리미엄 패스 버튼
          GestureDetector(
            onTap: () => _showPremiumPassDialog(),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('✨', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Text(
                    '프리미엄 패스 구매',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 18, color: Color(0xFF10B981)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 선반 스타일 그리드
  Widget _buildShelfGrid(List<ShopItem> items, int userPoints) {
    // 카테고리별로 그룹화
    final categories = <String, List<ShopItem>>{};
    for (final item in items) {
      categories.putIfAbsent(item.category, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: categories.entries.map((entry) {
        return _buildShelfSection(entry.key, entry.value, userPoints);
      }).toList(),
    );
  }

  Widget _buildShelfSection(String category, List<ShopItem> items, int userPoints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 섹션 헤더
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),

        // 심플한 그리드
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) => _buildShelfItem(item, userPoints)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildShelfItem(ShopItem item, int userPoints) {
    final canBuy = userPoints >= item.price && !item.isOwned;
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - 32 - 32) / 4; // 4개씩

    return GestureDetector(
      onTap: canBuy ? () => _showPurchaseDialog(item) : null,
      child: SizedBox(
        width: itemWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 아이템 박스 (네모)
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: canBuy
                          ? item.color.withValues(alpha: 0.5)
                          : const Color(0xFFE2E8F0),
                      width: canBuy ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(item.icon, style: const TextStyle(fontSize: 28)),
                  ),
                ),
                // 배지
                if (item.badge != null)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _getBadgeColors(item.badge!),
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.badge!,
                        style: const TextStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),

            // 이름
            Text(
              item.name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: item.isOwned
                    ? const Color(0xFF94A3B8)
                    : const Color(0xFF1E293B),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // 가격
            if (item.isOwned)
              const Text(
                '보유중',
                style: TextStyle(
                  fontSize: 9,
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('⭐', style: TextStyle(fontSize: 8)),
                  Text(
                    '${item.price}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: canBuy ? item.color : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<Color> _getBadgeColors(String badge) {
    switch (badge) {
      case 'HOT':
        return [const Color(0xFFEF4444), const Color(0xFFDC2626)];
      case 'NEW':
        return [const Color(0xFF6366F1), const Color(0xFF8B5CF6)];
      case 'BEST':
        return [const Color(0xFFF59E0B), const Color(0xFFEAB308)];
      case 'SALE':
        return [const Color(0xFFEC4899), const Color(0xFFDB2777)];
      case 'PRO':
        return [const Color(0xFF8B5CF6), const Color(0xFF6366F1)];
      case 'SET':
        return [const Color(0xFFEC4899), const Color(0xFFF472B6)];
      case 'LTD':
        return [const Color(0xFFF59E0B), const Color(0xFFD97706)];
      case 'REC':
        return [const Color(0xFF10B981), const Color(0xFF059669)];
      default:
        return [const Color(0xFF64748B), const Color(0xFF475569)];
    }
  }

  void _showPointsPurchaseDialog() {
    HapticService.light();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('⭐', style: TextStyle(fontSize: 28)),
                SizedBox(width: 8),
                Text(
                  '포인트 충전',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              '친환경 주행으로 포인트를 모아보세요!',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),

            // 포인트 팩 목록
            _buildPointPackage('100P', '₩1,000', const Color(0xFF94A3B8), false),
            const SizedBox(height: 10),
            _buildPointPackage('500P', '₩4,500', const Color(0xFF22C55E), false, bonus: '+50P'),
            const SizedBox(height: 10),
            _buildPointPackage('1,200P', '₩9,900', const Color(0xFF3B82F6), true, bonus: '+200P', badge: 'BEST'),
            const SizedBox(height: 10),
            _buildPointPackage('2,500P', '₩19,900', const Color(0xFF8B5CF6), false, bonus: '+500P'),

            const SizedBox(height: 24),
            Text(
              '* 친환경 주행으로 더 많은 포인트를 모을 수 있어요!',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildPointPackage(String points, String price, Color color, bool highlighted, {String? bonus, String? badge}) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        HapticService.success();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Text('⭐', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text('$points 충전 완료!'),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted ? color.withValues(alpha: 0.08) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlighted ? color : const Color(0xFFE2E8F0),
            width: highlighted ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('⭐', style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        points,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      if (bonus != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            bonus,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    price,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.7)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showTimeSalePurchaseDialog(TimeSaleItem item) {
    HapticService.light();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '⚡ SALE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              item.icon,
              style: const TextStyle(fontSize: 24),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('결제 금액', style: TextStyle(color: Color(0xFF64748B))),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${item.originalPrice}P',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      Row(
                        children: [
                          const Text('⭐', style: TextStyle(fontSize: 16)),
                          const SizedBox(width: 4),
                          Text(
                            '${item.salePrice}P',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: item.color,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.timer, size: 16, color: Colors.red),
                const SizedBox(width: 4),
                Text(
                  '남은 시간: ${_formatTime(_saleTimeLeft)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [item.color, item.color.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _completeTimeSalePurchase(item);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '구매하기',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _completeTimeSalePurchase(TimeSaleItem item) {
    HapticService.success();

    if (item.name == '메가 번들') {
      ref.read(treeProvider.notifier).addWaterDrops(20);
      ref.read(treeProvider.notifier).addFertilizer(5);
      ref.read(treeProvider.notifier).addSunlight(100);
    } else if (item.name == '프리미엄 비료 5개') {
      ref.read(treeProvider.notifier).addFertilizer(5);
    } else if (item.name == '물방울 50개') {
      ref.read(treeProvider.notifier).addWaterDrops(50);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(item.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text('${item.name}을(를) 구매했어요!'),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showPurchaseDialog(ShopItem item) {
    HapticService.light();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(item.icon, style: const TextStyle(fontSize: 28)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.description,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('결제 금액', style: TextStyle(color: Color(0xFF64748B))),
                  Row(
                    children: [
                      const Text('⭐', style: TextStyle(fontSize: 16)),
                      const SizedBox(width: 4),
                      Text(
                        '${item.price}P',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: item.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [item.color, item.color.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _completePurchase(item);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '구매하기',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _completePurchase(ShopItem item) {
    HapticService.success();
    item.onPurchase?.call();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Text(item.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(
              item.isDonation
                  ? '${item.name}에 참여해주셔서 감사합니다!'
                  : '${item.name}을(를) 구매했어요!',
            ),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showPremiumPassDialog() {
    HapticService.light();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('✨', style: TextStyle(fontSize: 28)),
            SizedBox(width: 10),
            Text(
              '프리미엄 패스',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '프리미엄 패스를 구매하면 추가 보상을 받을 수 있어요!',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            _buildPremiumBenefit('✨', '프리미엄 전용 보상 해금'),
            const SizedBox(height: 8),
            _buildPremiumBenefit('💧', '물방울 획득량 2배'),
            const SizedBox(height: 8),
            _buildPremiumBenefit('🎨', '특별 스킨 & 효과'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('⭐', style: TextStyle(fontSize: 20)),
                  SizedBox(width: 8),
                  Text(
                    '2,900P',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('나중에', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFEAB308)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                HapticService.success();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Row(
                      children: [
                        Text('✨', style: TextStyle(fontSize: 16)),
                        SizedBox(width: 8),
                        Text('프리미엄 패스 구매 완료!'),
                      ],
                    ),
                    backgroundColor: const Color(0xFFF59E0B),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '구매하기',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumBenefit(String icon, String text) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}

/// 타임세일 아이템 모델
class TimeSaleItem {
  final String name;
  final String description;
  final int originalPrice;
  final int salePrice;
  final String icon;
  final Color color;
  final int discountPercent;

  const TimeSaleItem({
    required this.name,
    required this.description,
    required this.originalPrice,
    required this.salePrice,
    required this.icon,
    required this.color,
    required this.discountPercent,
  });
}

/// 상점 아이템 모델
class ShopItem {
  final String id;
  final String name;
  final String description;
  final int price;
  final String icon;
  final Color color;
  final String category;
  final String? badge;
  final bool isOwned;
  final bool isEquipped;
  final bool isDonation;
  final VoidCallback? onPurchase;

  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.icon,
    required this.color,
    required this.category,
    this.badge,
    this.isOwned = false,
    this.isEquipped = false,
    this.isDonation = false,
    this.onPurchase,
  });
}

/// PASS 보상 모델
class PassReward {
  final int level;
  final String icon;
  final String name;
  final bool isClaimed;
  final bool isPremium;

  const PassReward({
    required this.level,
    required this.icon,
    required this.name,
    required this.isClaimed,
    this.isPremium = false,
  });
}
