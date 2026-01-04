import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';

/// 커뮤니티 페이지 - 에코 드라이버 소셜 기능
class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildRankingSection(context),
              const SizedBox(height: 20),
              _buildChallengeSection(context),
              const SizedBox(height: 20),
              _buildFeedSection(context),
              const SizedBox(height: 20),
              _buildRegionStats(context),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  /// 헤더 - 커뮤니티 타이틀 + 내 순위 뱃지
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF10B981), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '에코 드라이버 커뮤니티',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '함께 만드는 깨끗한 지구',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                SizedBox(width: 6),
                Text(
                  '23위',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 에코 드라이버 랭킹 섹션
  Widget _buildRankingSection(BuildContext context) {
    final rankings = _getDummyRankings();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.emoji_events,
                  color: Color(0xFFF59E0B),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '이번 주 에코 드라이버',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: const Text(
                  '전체보기',
                  style: TextStyle(
                    color: Color(0xFF10B981),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 상위 3명 (카드 형태)
          Row(
            children: [
              Expanded(child: _buildTopRankCard(rankings[1], 2)),
              const SizedBox(width: 8),
              Expanded(child: _buildTopRankCard(rankings[0], 1)),
              const SizedBox(width: 8),
              Expanded(child: _buildTopRankCard(rankings[2], 3)),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          // 4-7위
          ...rankings.skip(3).take(4).map((user) => _buildRankListItem(user)),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          // 내 순위
          _buildMyRankItem(),
        ],
      ),
    );
  }

  Widget _buildTopRankCard(_RankUser user, int displayRank) {
    final isFirst = displayRank == 1;
    final medalColor = displayRank == 1
        ? const Color(0xFFFFD700)
        : displayRank == 2
            ? const Color(0xFFC0C0C0)
            : const Color(0xFFCD7F32);

    return Container(
      padding: EdgeInsets.all(isFirst ? 12 : 10),
      decoration: BoxDecoration(
        color: isFirst ? const Color(0xFFFEF9C3) : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: isFirst
            ? Border.all(color: const Color(0xFFFCD34D), width: 2)
            : null,
      ),
      child: Column(
        children: [
          Container(
            width: isFirst ? 50 : 40,
            height: isFirst ? 50 : 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medalColor.withValues(alpha: 0.2),
              border: Border.all(color: medalColor, width: 2),
            ),
            child: Center(
              child: Text(
                user.name.substring(0, 1),
                style: TextStyle(
                  fontSize: isFirst ? 20 : 16,
                  fontWeight: FontWeight.bold,
                  color: medalColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            user.badge,
            style: TextStyle(fontSize: isFirst ? 18 : 14),
          ),
          const SizedBox(height: 4),
          Text(
            user.name,
            style: TextStyle(
              fontSize: isFirst ? 13 : 11,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            '${user.co2Saved.toStringAsFixed(1)}kg',
            style: TextStyle(
              fontSize: isFirst ? 12 : 10,
              color: const Color(0xFF10B981),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankListItem(_RankUser user) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${user.rank}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
            ),
            child: Center(
              child: Text(
                user.name.substring(0, 1),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF10B981),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              user.name,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            '${user.co2Saved.toStringAsFixed(1)}kg',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF10B981),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Lv.${user.level}',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyRankItem() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF10B981),
            ),
            child: const Center(
              child: Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '나',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '23위 (상위 12%)',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
          const Text(
            '45.2kg',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF10B981),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Lv.3',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 챌린지 섹션
  Widget _buildChallengeSection(BuildContext context) {
    final challenges = _getDummyChallenges();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.flag,
                  color: Color(0xFF10B981),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '진행 중인 챌린지',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...challenges.map((c) => _buildChallengeCard(c)),
        ],
      ),
    );
  }

  Widget _buildChallengeCard(_Challenge challenge) {
    return _PressableCard(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(challenge.isJoined
              ? '${challenge.title} 진행 중!'
              : '${challenge.title}에 참여했습니다!'),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: challenge.isJoined
              ? Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3))
              : null,
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                challenge.icon,
                style: const TextStyle(fontSize: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  challenge.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: challenge.isJoined
                      ? const Color(0xFF10B981)
                      : Colors.grey[300],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  challenge.isJoined ? '참여중' : '참여하기',
                  style: TextStyle(
                    fontSize: 11,
                    color: challenge.isJoined ? Colors.white : Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 진행률 바
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: challenge.progress,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${(challenge.progress * 100).toInt()}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Icon(Icons.people, size: 14, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                '${challenge.participants}명',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.timer, size: 14, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                'D-${challenge.daysLeft}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }

  /// 피드 섹션
  Widget _buildFeedSection(BuildContext context) {
    final feeds = _getDummyFeeds();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E7FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.campaign,
                  color: Color(0xFF6366F1),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                '에코 드라이버 소식',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...feeds.map((f) => _buildFeedItem(f)),
        ],
      ),
    );
  }

  Widget _buildFeedItem(_FeedItem feed) {
    return _PressableCard(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${feed.userName} 님의 활동을 응원합니다! 👏'),
            backgroundColor: const Color(0xFF6366F1),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: feed.iconBgColor,
                ),
                child: Center(
                  child: Text(
                    feed.icon,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${feed.userName} 님',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      feed.timeAgo,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            feed.content,
            style: const TextStyle(fontSize: 14),
          ),
          if (feed.subContent != null) ...[
            const SizedBox(height: 4),
            Text(
              feed.subContent!,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF10B981),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.favorite_border, size: 16, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                '${feed.likes}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(width: 16),
              Icon(Icons.chat_bubble_outline, size: 16, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                '${feed.comments}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }

  /// 지역별 통계 섹션
  Widget _buildRegionStats(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14B8A6).withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              const Text(
                '우리 지역 환경 기여',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.white70, size: 14),
              const SizedBox(width: 4),
              Text(
                '서울특별시 강남구',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text(
                  '이번 달 총 절감량',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '2,456 kg CO2',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('참여 드라이버', '1,234명'),
                    Container(width: 1, height: 30, color: Colors.white30),
                    _buildStatItem('전국 순위', '12위 / 250'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  // ===== 더미 데이터 =====

  List<_RankUser> _getDummyRankings() {
    return [
      _RankUser(rank: 1, name: '에코마스터', co2Saved: 156.3, level: 8, badge: '1'),
      _RankUser(rank: 2, name: '그린라이더', co2Saved: 142.1, level: 7, badge: '2'),
      _RankUser(rank: 3, name: '지구지킴이', co2Saved: 138.9, level: 6, badge: '3'),
      _RankUser(rank: 4, name: '클린드라이버', co2Saved: 125.4, level: 5, badge: ''),
      _RankUser(rank: 5, name: '에코히어로', co2Saved: 118.2, level: 5, badge: ''),
      _RankUser(rank: 6, name: '친환경매니아', co2Saved: 105.8, level: 4, badge: ''),
      _RankUser(rank: 7, name: '그린워리어', co2Saved: 98.5, level: 4, badge: ''),
    ];
  }

  List<_Challenge> _getDummyChallenges() {
    return [
      _Challenge(
        title: '이번 주 100km 에코주행',
        icon: '🚗',
        progress: 0.78,
        participants: 1234,
        daysLeft: 3,
        isJoined: true,
      ),
      _Challenge(
        title: '나무 레벨 5 달성하기',
        icon: '🌳',
        progress: 0.60,
        participants: 892,
        daysLeft: 5,
        isJoined: false,
      ),
      _Challenge(
        title: '일주일 연속 에코점수 80점 이상',
        icon: '⭐',
        progress: 0.43,
        participants: 567,
        daysLeft: 4,
        isJoined: true,
      ),
    ];
  }

  List<_FeedItem> _getDummyFeeds() {
    return [
      _FeedItem(
        userName: '그린라이더',
        icon: '🌱',
        iconBgColor: const Color(0xFFDCFCE7),
        content: '오늘 12.5kg CO2 절감!',
        subContent: '🌳→🌲 나무 레벨업!',
        likes: 23,
        comments: 5,
        timeAgo: '2분 전',
      ),
      _FeedItem(
        userName: '에코마스터',
        icon: '🏆',
        iconBgColor: const Color(0xFFFEF3C7),
        content: '주간 챌린지 완료!',
        subContent: '+500P 획득',
        likes: 45,
        comments: 12,
        timeAgo: '15분 전',
      ),
      _FeedItem(
        userName: '지구지킴이',
        icon: '🎯',
        iconBgColor: const Color(0xFFE0E7FF),
        content: '이번 달 100km 에코주행 달성!',
        subContent: null,
        likes: 31,
        comments: 8,
        timeAgo: '1시간 전',
      ),
      _FeedItem(
        userName: '클린드라이버',
        icon: '🌿',
        iconBgColor: const Color(0xFFDCFCE7),
        content: '첫 에코주행 완료!',
        subContent: '환영합니다! 🎉',
        likes: 67,
        comments: 15,
        timeAgo: '2시간 전',
      ),
    ];
  }
}

// ===== 모델 클래스 =====

class _RankUser {
  final int rank;
  final String name;
  final double co2Saved;
  final int level;
  final String badge;

  _RankUser({
    required this.rank,
    required this.name,
    required this.co2Saved,
    required this.level,
    required this.badge,
  });
}

class _Challenge {
  final String title;
  final String icon;
  final double progress;
  final int participants;
  final int daysLeft;
  final bool isJoined;

  _Challenge({
    required this.title,
    required this.icon,
    required this.progress,
    required this.participants,
    required this.daysLeft,
    required this.isJoined,
  });
}

class _FeedItem {
  final String userName;
  final String icon;
  final Color iconBgColor;
  final String content;
  final String? subContent;
  final int likes;
  final int comments;
  final String timeAgo;

  _FeedItem({
    required this.userName,
    required this.icon,
    required this.iconBgColor,
    required this.content,
    this.subContent,
    required this.likes,
    required this.comments,
    required this.timeAgo,
  });
}

/// 터치 반응이 있는 카드 위젯 (터치 시 축소 효과)
class _PressableCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scaleFactor;

  const _PressableCard({
    required this.child,
    this.onTap,
    this.scaleFactor = 0.92, // 터치 시 8% 축소
  });

  @override
  State<_PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<_PressableCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: widget.scaleFactor).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
    HapticService.light();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onTap?.call();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
