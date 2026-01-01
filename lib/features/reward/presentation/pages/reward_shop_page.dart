import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../tree/presentation/providers/tree_provider.dart';
import '../providers/reward_provider.dart';

/// 인앱 아이템 상점 페이지
class RewardShopPage extends ConsumerStatefulWidget {
  const RewardShopPage({super.key});

  @override
  ConsumerState<RewardShopPage> createState() => _RewardShopPageState();
}

class _RewardShopPageState extends ConsumerState<RewardShopPage>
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
    final rewardState = ref.watch(rewardProvider);
    final treeState = ref.watch(treeProvider);
    final userPoints = rewardState.totalPoints;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // 헤더
            _buildHeader(context, userPoints, treeState),

            // 탭바
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF64748B),
                indicator: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF10B981), const Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: '성장 아이템'),
                  Tab(text: '꾸미기'),
                  Tab(text: '기부'),
                ],
              ),
            ),

            // 탭 내용
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildGrowthItemsTab(userPoints),
                  _buildDecorationTab(userPoints),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF10B981),
            const Color(0xFF059669),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단 네비게이션
          Row(
            children: [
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
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new, size: 18, color: Colors.white),
                ),
              ),
              const Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🏪', style: TextStyle(fontSize: 22)),
                    SizedBox(width: 8),
                    Text(
                      '나무 상점',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 40),
            ],
          ),
          const SizedBox(height: 14),

          // 보유 재화 표시
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCurrencyItem('⭐', '$userPoints', '포인트', const Color(0xFFF59E0B)),
                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                _buildCurrencyItem('💧', '${treeState.waterDrops}', '물방울', const Color(0xFF3B82F6)),
                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                _buildCurrencyItem('🌿', '${treeState.fertilizer}', '비료', const Color(0xFF10B981)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyItem(String icon, String value, String label, Color color) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
      ],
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
        effect: '+5% × 3',
        color: const Color(0xFF3B82F6),
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(3),
      ),
      ShopItem(
        id: 'water_10',
        name: '물방울 10개',
        description: '더 많은 물방울을 한번에!',
        price: 150,
        icon: '💧',
        effect: '+5% × 10',
        color: const Color(0xFF3B82F6),
        badge: '인기',
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(10),
      ),
      ShopItem(
        id: 'water_30',
        name: '물방울 30개',
        description: '물방울 대량 팩!',
        price: 400,
        icon: '💧',
        effect: '+5% × 30',
        color: const Color(0xFF3B82F6),
        badge: '할인',
        onPurchase: () => ref.read(treeProvider.notifier).addWaterDrops(30),
      ),
      ShopItem(
        id: 'fertilizer_1',
        name: '비료 1개',
        description: '나무 성장을 촉진해요',
        price: 100,
        icon: '🌿',
        effect: '+10%',
        color: const Color(0xFF10B981),
        onPurchase: () => ref.read(treeProvider.notifier).addFertilizer(1),
      ),
      ShopItem(
        id: 'fertilizer_5',
        name: '비료 5개',
        description: '비료를 모아서 구매하세요',
        price: 450,
        icon: '🌿',
        effect: '+10% × 5',
        color: const Color(0xFF10B981),
        badge: '할인',
        onPurchase: () => ref.read(treeProvider.notifier).addFertilizer(5),
      ),
      ShopItem(
        id: 'premium_fertilizer',
        name: '프리미엄 비료',
        description: '2배 효과의 특별한 비료!',
        price: 250,
        icon: '✨',
        effect: '+20%',
        color: const Color(0xFFF59E0B),
        badge: '프리미엄',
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
        effect: '+30% 햇볕',
        color: const Color(0xFFF59E0B),
        onPurchase: () => ref.read(treeProvider.notifier).addSunlight(30),
      ),
      ShopItem(
        id: 'sunshine_full',
        name: '햇볕 만땅',
        description: '햇볕 게이지 100% 충전!',
        price: 200,
        icon: '🌞',
        effect: '+100% 햇볕',
        color: const Color(0xFFF59E0B),
        badge: '인기',
        onPurchase: () => ref.read(treeProvider.notifier).addSunlight(100),
      ),
      ShopItem(
        id: 'growth_bundle',
        name: '성장 번들',
        description: '물방울 5개 + 비료 2개 세트',
        price: 280,
        icon: '🎁',
        effect: '번들 할인',
        color: const Color(0xFFEC4899),
        badge: '세트',
        onPurchase: () {
          ref.read(treeProvider.notifier).addWaterDrops(5);
          ref.read(treeProvider.notifier).addFertilizer(2);
        },
      ),
    ];

    return _buildItemGrid(items, userPoints);
  }

  Widget _buildDecorationTab(int userPoints) {
    final items = [
      ShopItem(
        id: 'pot_classic',
        name: '클래식 화분',
        description: '기본 테라코타 화분',
        price: 300,
        icon: '🪴',
        effect: '화분 스킨',
        color: const Color(0xFFB45309),
        isOwned: true,
      ),
      ShopItem(
        id: 'pot_modern',
        name: '모던 화분',
        description: '세련된 흰색 화분',
        price: 500,
        icon: '🏺',
        effect: '화분 스킨',
        color: const Color(0xFF6366F1),
      ),
      ShopItem(
        id: 'pot_gold',
        name: '골드 화분',
        description: '황금빛 럭셔리 화분',
        price: 800,
        icon: '🏆',
        effect: '화분 스킨',
        color: const Color(0xFFF59E0B),
        badge: '한정',
      ),
      ShopItem(
        id: 'bg_forest',
        name: '숲 배경',
        description: '푸른 숲 테마 배경',
        price: 400,
        icon: '🌲',
        effect: '배경 테마',
        color: const Color(0xFF059669),
      ),
      ShopItem(
        id: 'bg_sunset',
        name: '석양 배경',
        description: '따뜻한 노을 배경',
        price: 400,
        icon: '🌅',
        effect: '배경 테마',
        color: const Color(0xFFEA580C),
      ),
      ShopItem(
        id: 'bg_night',
        name: '별빛 배경',
        description: '밤하늘 별빛 테마',
        price: 450,
        icon: '🌙',
        effect: '배경 테마',
        color: const Color(0xFF6366F1),
      ),
      ShopItem(
        id: 'bg_ocean',
        name: '바다 배경',
        description: '시원한 바다 테마',
        price: 400,
        icon: '🌊',
        effect: '배경 테마',
        color: const Color(0xFF0EA5E9),
      ),
      ShopItem(
        id: 'effect_sparkle',
        name: '반짝이 효과',
        description: '나무 주변 반짝임 효과',
        price: 600,
        icon: '✨',
        effect: '특수 효과',
        color: const Color(0xFFEAB308),
        badge: '인기',
      ),
      ShopItem(
        id: 'effect_rainbow',
        name: '무지개 효과',
        description: '무지개빛 오로라 효과',
        price: 800,
        icon: '🌈',
        effect: '특수 효과',
        color: const Color(0xFFEC4899),
        badge: '한정',
      ),
      ShopItem(
        id: 'effect_leaf',
        name: '낙엽 효과',
        description: '떨어지는 나뭇잎 효과',
        price: 500,
        icon: '🍂',
        effect: '특수 효과',
        color: const Color(0xFFD97706),
      ),
      ShopItem(
        id: 'effect_snow',
        name: '눈 효과',
        description: '겨울 눈송이 효과',
        price: 550,
        icon: '❄️',
        effect: '특수 효과',
        color: const Color(0xFF38BDF8),
      ),
      ShopItem(
        id: 'effect_firefly',
        name: '반딧불 효과',
        description: '반딧불이 반짝 효과',
        price: 700,
        icon: '🪲',
        effect: '특수 효과',
        color: const Color(0xFF84CC16),
        badge: '신규',
      ),
    ];

    return _buildItemGrid(items, userPoints);
  }

  Widget _buildDonationTab(int userPoints) {
    final items = [
      ShopItem(
        id: 'donate_tree',
        name: '나무 심기',
        description: '실제 나무 1그루를 심어요',
        price: 200,
        icon: '🌳',
        effect: '환경 기여',
        color: const Color(0xFF10B981),
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_ocean',
        name: '해양 정화',
        description: '바다를 깨끗하게 해요',
        price: 300,
        icon: '🌊',
        effect: '환경 기여',
        color: const Color(0xFF0EA5E9),
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_animal',
        name: '동물 보호',
        description: '멸종위기 동물을 지켜요',
        price: 250,
        icon: '🐼',
        effect: '환경 기여',
        color: const Color(0xFF22C55E),
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_air',
        name: '대기질 개선',
        description: '깨끗한 공기를 위해',
        price: 350,
        icon: '🌬️',
        effect: '환경 기여',
        color: const Color(0xFF8B5CF6),
        isDonation: true,
        badge: '추천',
      ),
      ShopItem(
        id: 'donate_forest',
        name: '숲 복원',
        description: '산불 피해 숲 복원',
        price: 400,
        icon: '🏔️',
        effect: '환경 기여',
        color: const Color(0xFF059669),
        isDonation: true,
      ),
      ShopItem(
        id: 'donate_coral',
        name: '산호초 살리기',
        description: '바다 생태계 보호',
        price: 350,
        icon: '🐠',
        effect: '환경 기여',
        color: const Color(0xFF06B6D4),
        isDonation: true,
        badge: '신규',
      ),
    ];

    return _buildItemGrid(items, userPoints);
  }

  Widget _buildItemGrid(List<ShopItem> items, int userPoints, {int crossAxisCount = 3}) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildShopCard(items[index], userPoints),
    );
  }

  Widget _buildShopCard(ShopItem item, int userPoints) {
    final canBuy = userPoints >= item.price && !item.isOwned;

    return GestureDetector(
      onTap: canBuy ? () => _showPurchaseDialog(item) : null,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: canBuy ? item.color.withValues(alpha: 0.3) : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: item.color.withValues(alpha: canBuy ? 0.15 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 아이콘 영역 (작게)
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          item.color.withValues(alpha: 0.15),
                          item.color.withValues(alpha: 0.08),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(item.icon, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 이름 (크게)
                  Expanded(
                    child: Center(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: item.isOwned ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // 가격 버튼 (크게)
                  if (item.isOwned)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, size: 14, color: Color(0xFF10B981)),
                          SizedBox(width: 4),
                          Text(
                            '보유중',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        gradient: canBuy
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [item.color, item.color.withValues(alpha: 0.85)],
                              )
                            : null,
                        color: canBuy ? null : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: canBuy
                            ? [
                                BoxShadow(
                                  color: item.color.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        '${item.price}P',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: canBuy ? Colors.white : const Color(0xFF94A3B8),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),

            // 배지 (인기, 할인 등)
            if (item.badge != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: item.badge == '프리미엄'
                          ? [const Color(0xFFF59E0B), const Color(0xFFEAB308)]
                          : item.badge == '한정'
                              ? [const Color(0xFFEC4899), const Color(0xFFDB2777)]
                              : item.badge == '신규'
                                  ? [const Color(0xFF6366F1), const Color(0xFF8B5CF6)]
                                  : item.badge == '세트'
                                      ? [const Color(0xFFEC4899), const Color(0xFFF472B6)]
                                      : [const Color(0xFF10B981), const Color(0xFF059669)],
                    ),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(14),
                      bottomLeft: Radius.circular(10),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    item.badge!,
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showPurchaseDialog(ShopItem item) {
    HapticService.light();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Text(item.icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                  Text(
                    '${item.price} P',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF59E0B),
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
            child: const Text('취소', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _completePurchase(item);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('구매하기'),
          ),
        ],
      ),
    );
  }

  void _completePurchase(ShopItem item) {
    HapticService.success();

    // 포인트 차감 (MVP에서는 시뮬레이션)
    // ref.read(rewardProvider.notifier).usePoints(item.price);

    // 아이템 효과 적용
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
}

/// 상점 아이템 모델
class ShopItem {
  final String id;
  final String name;
  final String description;
  final int price;
  final String icon;
  final String effect;
  final Color color;
  final String? badge;
  final bool isOwned;
  final bool isDonation;
  final VoidCallback? onPurchase;

  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.icon,
    required this.effect,
    required this.color,
    this.badge,
    this.isOwned = false,
    this.isDonation = false,
    this.onPurchase,
  });
}
