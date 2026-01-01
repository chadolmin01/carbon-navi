import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../../core/services/ubi_scoring_service.dart';
import '../../../../core/services/insurance_calculator_service.dart';

/// UBI 점수 카드 위젯
class UBIScoreCard extends StatelessWidget {
  final int overallScore;
  final int safetyScore;
  final int ecoScore;
  final int consistencyScore;
  final String currentTier;
  final double discountRate;
  final InsuranceCalculation? insuranceCalc;

  const UBIScoreCard({
    super.key,
    required this.overallScore,
    required this.safetyScore,
    required this.ecoScore,
    required this.consistencyScore,
    required this.currentTier,
    required this.discountRate,
    this.insuranceCalc,
  });

  @override
  Widget build(BuildContext context) {
    final tier = UBITier.getTierByScore(overallScore);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(tier.colorValue).withValues(alpha: 0.9),
            Color(tier.colorValue).withValues(alpha: 0.7),
            Color(tier.colorValue).withValues(alpha: 0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Color(tier.colorValue).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단: 등급 및 점수
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 등급 배지
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tier.icon,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tier.koreanName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // 할인율
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    discountRate > 0 ? '-${discountRate.toStringAsFixed(0)}%' : '${discountRate.toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    '보험료 할인',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 중앙: 점수 원형 그래프
          Center(
            child: SizedBox(
              width: 140,
              height: 140,
              child: CustomPaint(
                painter: _ScoreCirclePainter(
                  score: overallScore,
                  color: Colors.white,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$overallScore',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        '종합점수',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // 하단: 세부 점수
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildScoreItem('안전', safetyScore, Icons.shield_outlined),
                _buildDivider(),
                _buildScoreItem('친환경', ecoScore, Icons.eco_outlined),
                _buildDivider(),
                _buildScoreItem('일관성', consistencyScore, Icons.trending_up_rounded),
              ],
            ),
          ),

          // 보험료 절감 정보
          if (insuranceCalc != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.savings_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '예상 월 절감액',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '${_formatCurrency(insuranceCalc!.savingsAmount.round())}원',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        '연간',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        '${_formatCurrency(insuranceCalc!.annualSavings.round())}원',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreItem(String label, int score, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 4),
        Text(
          '$score',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.2),
    );
  }

  String _formatCurrency(int amount) {
    if (amount >= 10000) {
      return '${(amount / 10000).toStringAsFixed(1)}만';
    }
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}

/// 점수 원형 그래프 페인터
class _ScoreCirclePainter extends CustomPainter {
  final int score;
  final Color color;

  _ScoreCirclePainter({
    required this.score,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // 배경 원
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // 점수 원호
    final scorePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    final sweepAngle = (score / 100) * 2 * math.pi;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      scorePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// 할인 항목 리스트 위젯
class DiscountItemsList extends StatelessWidget {
  final List<DiscountItem> items;

  const DiscountItemsList({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.discount_outlined, color: Color(0xFF6366F1), size: 22),
              SizedBox(width: 10),
              Text(
                '할인 상세 내역',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...items.map((item) => _buildDiscountItem(item)),
        ],
      ),
    );
  }

  Widget _buildDiscountItem(DiscountItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // 적용 상태 아이콘
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: item.isApplied
                  ? const Color(0xFF10B981).withValues(alpha: 0.1)
                  : const Color(0xFFE5E7EB),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              item.isApplied ? Icons.check_rounded : Icons.lock_outline,
              size: 16,
              color: item.isApplied ? const Color(0xFF10B981) : const Color(0xFF9CA3AF),
            ),
          ),
          const SizedBox(width: 12),
          // 항목 정보
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: item.isApplied ? const Color(0xFF1F2937) : const Color(0xFF9CA3AF),
                  ),
                ),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                if (item.requirement != null)
                  Text(
                    item.requirement!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF3B82F6),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
          // 할인율
          Text(
            item.rate > 0 ? '+${item.rate.toStringAsFixed(1)}%' : '${item.rate.toStringAsFixed(1)}%',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: item.isApplied
                  ? (item.rate > 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                  : const Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }
}

/// 다음 등급 안내 위젯
class NextTierCard extends StatelessWidget {
  final int currentScore;
  final double monthlyPremium;

  const NextTierCard({
    super.key,
    required this.currentScore,
    this.monthlyPremium = 150000,
  });

  @override
  Widget build(BuildContext context) {
    final benefits = InsuranceCalculatorService.getUpgradeBenefits(
      currentScore: currentScore,
      monthlyPremium: monthlyPremium,
    );

    if (benefits['canUpgrade'] == false) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          children: [
            Text('🏆', style: TextStyle(fontSize: 32)),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '축하합니다!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    '최고 등급을 달성했습니다',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final tips = benefits['tips'] as List<String>;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: Color(0xFF6366F1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '다음 등급으로 업그레이드',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${benefits['currentTier']} → ${benefits['nextTier']}',
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+${benefits['pointsNeeded']}점',
                  style: const TextStyle(
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 혜택 정보
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildBenefitItem(
                  '추가 할인',
                  '+${(benefits['additionalDiscountRate'] as double).toStringAsFixed(0)}%',
                  Icons.percent,
                ),
                Container(width: 1, height: 30, color: const Color(0xFFD1FAE5)),
                _buildBenefitItem(
                  '월 절감',
                  '${((benefits['monthlySavings'] as double) / 10000).toStringAsFixed(1)}만원',
                  Icons.savings_outlined,
                ),
                Container(width: 1, height: 30, color: const Color(0xFFD1FAE5)),
                _buildBenefitItem(
                  '연 절감',
                  '${((benefits['annualSavings'] as double) / 10000).toStringAsFixed(1)}만원',
                  Icons.calendar_month_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // 팁
          const Text(
            '등급 업그레이드 팁',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: Color(0xFF374151),
            ),
          ),
          const SizedBox(height: 8),
          ...tips.map((tip) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lightbulb_outline, size: 16, color: Color(0xFFF59E0B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tip,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF10B981)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            color: Color(0xFF10B981),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}
