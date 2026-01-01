import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/kakao_mobility_service.dart';
import '../../../../shared/widgets/animated_widgets.dart';

/// 즐겨찾기 장소 모델
class FavoritePlace {
  final String name;
  final String address;
  final IconData icon;
  final String? type; // home, work, school, etc.

  const FavoritePlace({
    required this.name,
    required this.address,
    required this.icon,
    this.type,
  });
}

/// 최근 검색 모델
class RecentSearch {
  final String origin;
  final String destination;
  final DateTime timestamp;

  const RecentSearch({
    required this.origin,
    required this.destination,
    required this.timestamp,
  });
}

/// 검색 바텀시트 (구글맵/카카오 스타일)
class SearchBottomSheet extends StatefulWidget {
  final ScrollController scrollController;
  final void Function(String origin, String destination) onSearch;
  final VoidCallback? onClose;
  final String? initialOrigin;
  final String? initialDestination;
  final String? focusField; // 'origin' or 'destination'

  const SearchBottomSheet({
    super.key,
    required this.scrollController,
    required this.onSearch,
    this.onClose,
    this.initialOrigin,
    this.initialDestination,
    this.focusField,
  });

  @override
  State<SearchBottomSheet> createState() => _SearchBottomSheetState();
}

class _SearchBottomSheetState extends State<SearchBottomSheet> {
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _originFocus = FocusNode();
  final _destinationFocus = FocusNode();

  bool _isOriginFocused = false;
  bool _isDestinationFocused = false;

  // 장소 검색 결과
  List<KakaoPlace> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounceTimer;

  // Mock 데이터
  final List<FavoritePlace> _favorites = const [
    FavoritePlace(name: '집', address: '서울시 강남구', icon: Icons.home, type: 'home'),
    FavoritePlace(name: '회사', address: '서울시 영등포구 여의도동', icon: Icons.work, type: 'work'),
    FavoritePlace(name: '학교', address: '서울시 관악구 신림동', icon: Icons.school, type: 'school'),
    FavoritePlace(name: '판교', address: '경기도 성남시 분당구 판교역로', icon: Icons.location_city, type: 'other'),
  ];

  final List<RecentSearch> _recentSearches = [
    RecentSearch(
      origin: '강남역',
      destination: '홍대입구',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    RecentSearch(
      origin: '서울역',
      destination: '판교역',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    RecentSearch(
      origin: '잠실역',
      destination: '여의도',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  void initState() {
    super.initState();

    // 초기값 설정
    if (widget.initialOrigin != null) {
      _originController.text = widget.initialOrigin!;
    }
    if (widget.initialDestination != null) {
      _destinationController.text = widget.initialDestination!;
    }

    _originFocus.addListener(() {
      setState(() => _isOriginFocused = _originFocus.hasFocus);
    });
    _destinationFocus.addListener(() {
      setState(() => _isDestinationFocused = _destinationFocus.hasFocus);
    });

    // 지정된 필드 또는 도착지에 포커스
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.focusField == 'origin') {
        _originFocus.requestFocus();
      } else {
        _destinationFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _originFocus.dispose();
    _destinationFocus.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// 장소 검색 (디바운스 적용)
  void _onSearchTextChanged(String query) {
    _debounceTimer?.cancel();

    if (query.length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final results = await KakaoMobilityService.searchPlaces(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    });
  }

  /// 검색 결과 선택
  void _onPlaceSelect(KakaoPlace place) {
    HapticService.selection();
    if (_isOriginFocused) {
      _originController.text = place.name;
      setState(() => _searchResults = []);
      _destinationFocus.requestFocus();
    } else {
      _destinationController.text = place.name;
      setState(() => _searchResults = []);
      _trySearch();
    }
  }

  void _onFavoriteSelect(FavoritePlace place) {
    HapticService.selection();
    if (_isOriginFocused) {
      _originController.text = place.name;
      _destinationFocus.requestFocus();
    } else {
      _destinationController.text = place.name;
      _trySearch();
    }
  }

  void _onRecentSearchSelect(RecentSearch search) {
    HapticService.selection();
    _originController.text = search.origin;
    _destinationController.text = search.destination;
    _trySearch();
  }

  void _swapLocations() {
    HapticService.light();
    final temp = _originController.text;
    _originController.text = _destinationController.text;
    _destinationController.text = temp;
  }

  void _trySearch() {
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();

    if (origin.isEmpty) {
      _originController.text = '현재 위치';
    }

    if (destination.isNotEmpty) {
      HapticService.medium();
      widget.onSearch(
        _originController.text.isEmpty ? '현재 위치' : _originController.text,
        destination,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // 드래그 핸들
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // 검색 입력 영역
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                // 출발/도착 아이콘
                Column(
                  children: [
                    _buildLocationDot(AppColors.primary),
                    Container(
                      width: 2,
                      height: 24,
                      color: Colors.grey.shade300,
                    ),
                    _buildLocationDot(AppColors.error),
                  ],
                ),
                const SizedBox(width: 12),
                // 입력 필드
                Expanded(
                  child: Column(
                    children: [
                      _buildInputField(
                        controller: _originController,
                        focusNode: _originFocus,
                        hint: '출발지 (현재 위치)',
                        isFocused: _isOriginFocused,
                      ),
                      const SizedBox(height: 8),
                      _buildInputField(
                        controller: _destinationController,
                        focusNode: _destinationFocus,
                        hint: '도착지를 입력하세요',
                        isFocused: _isDestinationFocused,
                        onSubmitted: (_) => _trySearch(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // 스왑 버튼
                IconButton(
                  onPressed: _swapLocations,
                  icon: const Icon(Icons.swap_vert),
                  color: AppColors.textSecondary,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // 스크롤 가능 영역
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                // 검색 결과 표시 (검색 중이거나 결과가 있을 때)
                if (_isSearching || _searchResults.isNotEmpty) ...[
                  _buildSearchResults(),
                ] else ...[
                  // 즐겨찾기
                  FadeSlideIn(
                    delayMs: 100,
                    child: _buildSectionHeader(Icons.star, '즐겨찾기'),
                  ),
                  const SizedBox(height: 12),
                  FadeSlideIn(
                    delayMs: 150,
                    child: _buildFavoritesList(),
                  ),

                  const SizedBox(height: 24),

                  // 최근 검색
                  FadeSlideIn(
                    delayMs: 200,
                    child: _buildSectionHeader(Icons.history, '최근 검색'),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(_recentSearches.length, (index) {
                    return FadeSlideIn(
                      delayMs: 250 + (index * 50),
                      child: _buildRecentSearchItem(_recentSearches[index]),
                    );
                  }),

                  const SizedBox(height: 24),

                  // CO2 비교하기 버튼
                  FadeSlideIn(
                    delayMs: 400,
                    child: _buildSearchButton(),
                  ),
                ],

                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationDot(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required bool isFocused,
    void Function(String)? onSubmitted,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isFocused ? Colors.white : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFocused ? AppColors.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: AppColors.textTertiary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    controller.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close, size: 18),
                  color: AppColors.textTertiary,
                )
              : null,
        ),
        style: const TextStyle(fontSize: 15),
        onChanged: (value) {
          setState(() {});
          _onSearchTextChanged(value);
        },
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesList() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _favorites.map((place) {
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TapBounce(
              onTap: () => _onFavoriteSelect(place),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _getFavoriteColor(place.type).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        place.icon,
                        size: 20,
                        color: _getFavoriteColor(place.type),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      place.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Color _getFavoriteColor(String? type) {
    switch (type) {
      case 'home':
        return AppColors.success;
      case 'work':
        return AppColors.primary;
      case 'school':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  Widget _buildRecentSearchItem(RecentSearch search) {
    final timeAgo = _getTimeAgo(search.timestamp);

    return TapBounce(
      onTap: () => _onRecentSearchSelect(search),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.history,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${search.origin} → ${search.destination}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeAgo,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.north_east,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}분 전';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}시간 전';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}일 전';
    } else {
      return '${time.month}월 ${time.day}일';
    }
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('검색 결과가 없습니다'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(Icons.search, '검색 결과'),
        const SizedBox(height: 12),
        ..._searchResults.map((place) => _buildPlaceItem(place)),
      ],
    );
  }

  Widget _buildPlaceItem(KakaoPlace place) {
    return TapBounce(
      onTap: () => _onPlaceSelect(place),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.place,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place.roadAddress.isNotEmpty ? place.roadAddress : place.address,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (place.category.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      place.category,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.north_east,
              size: 16,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchButton() {
    final hasDestination = _destinationController.text.trim().isNotEmpty;

    return TapBounce(
      onTap: hasDestination ? _trySearch : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: hasDestination ? AppColors.primaryGradient : null,
          color: hasDestination ? null : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(16),
          boxShadow: hasDestination
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.eco,
              color: hasDestination ? Colors.white : AppColors.textTertiary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'CO2 비교하기',
              style: TextStyle(
                color: hasDestination ? Colors.white : AppColors.textTertiary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 검색 바텀시트 표시 헬퍼
void showSearchBottomSheet({
  required BuildContext context,
  required void Function(String origin, String destination) onSearch,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => SearchBottomSheet(
        scrollController: scrollController,
        onSearch: (origin, destination) {
          Navigator.pop(context);
          onSearch(origin, destination);
        },
      ),
    ),
  );
}
