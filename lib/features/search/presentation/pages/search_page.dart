import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../shared/widgets/animated_widgets.dart';

/// 검색 기록 Provider
final searchHistoryProvider = StateNotifierProvider<SearchHistoryNotifier, SearchHistoryState>((ref) {
  return SearchHistoryNotifier();
});

class SearchHistoryState {
  final List<String> recentSearches;
  final List<SavedPlace> savedPlaces;
  final bool isLoaded;

  SearchHistoryState({
    this.recentSearches = const [],
    this.savedPlaces = const [],
    this.isLoaded = false,
  });

  SearchHistoryState copyWith({
    List<String>? recentSearches,
    List<SavedPlace>? savedPlaces,
    bool? isLoaded,
  }) {
    return SearchHistoryState(
      recentSearches: recentSearches ?? this.recentSearches,
      savedPlaces: savedPlaces ?? this.savedPlaces,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class SavedPlace {
  final String id;
  final String name;
  final String address;
  final String type; // 'home', 'work', 'favorite'
  final IconData icon;

  SavedPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.type,
    required this.icon,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'type': type,
  };

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    IconData icon;
    switch (json['type']) {
      case 'home':
        icon = Icons.home_rounded;
        break;
      case 'work':
        icon = Icons.work_rounded;
        break;
      default:
        icon = Icons.star_rounded;
    }
    return SavedPlace(
      id: json['id'],
      name: json['name'],
      address: json['address'],
      type: json['type'],
      icon: icon,
    );
  }
}

class SearchHistoryNotifier extends StateNotifier<SearchHistoryState> {
  SearchHistoryNotifier() : super(SearchHistoryState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();

    // 최근 검색 로드
    final recentJson = prefs.getStringList('recent_searches') ?? [];

    // 저장된 장소 로드
    final savedJson = prefs.getString('saved_places');
    List<SavedPlace> savedPlaces = [];

    if (savedJson != null) {
      final List<dynamic> decoded = jsonDecode(savedJson);
      savedPlaces = decoded.map((e) => SavedPlace.fromJson(e)).toList();
    } else {
      // 기본 장소 설정
      savedPlaces = [
        SavedPlace(
          id: 'home',
          name: '집',
          address: '서울시 마포구 월드컵북로 21',
          type: 'home',
          icon: Icons.home_rounded,
        ),
        SavedPlace(
          id: 'work',
          name: '회사',
          address: '서울시 강남구 테헤란로 152',
          type: 'work',
          icon: Icons.work_rounded,
        ),
      ];
      _savePlaces(savedPlaces);
    }

    state = state.copyWith(
      recentSearches: recentJson,
      savedPlaces: savedPlaces,
      isLoaded: true,
    );
  }

  Future<void> addRecentSearch(String query) async {
    if (query.isEmpty) return;

    final updated = [query, ...state.recentSearches.where((s) => s != query)];
    final limited = updated.take(10).toList(); // 최대 10개

    state = state.copyWith(recentSearches: limited);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_searches', limited);
  }

  Future<void> removeRecentSearch(String query) async {
    final updated = state.recentSearches.where((s) => s != query).toList();
    state = state.copyWith(recentSearches: updated);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_searches', updated);
  }

  Future<void> clearRecentSearches() async {
    state = state.copyWith(recentSearches: []);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recent_searches', []);
  }

  Future<void> addSavedPlace(SavedPlace place) async {
    final updated = [...state.savedPlaces, place];
    state = state.copyWith(savedPlaces: updated);
    await _savePlaces(updated);
  }

  Future<void> removeSavedPlace(String id) async {
    final updated = state.savedPlaces.where((p) => p.id != id).toList();
    state = state.copyWith(savedPlaces: updated);
    await _savePlaces(updated);
  }

  Future<void> updateSavedPlace(SavedPlace place) async {
    final updated = state.savedPlaces.map((p) => p.id == place.id ? place : p).toList();
    state = state.copyWith(savedPlaces: updated);
    await _savePlaces(updated);
  }

  Future<void> _savePlaces(List<SavedPlace> places) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(places.map((p) => p.toJson()).toList());
    await prefs.setString('saved_places', json);
  }
}

/// 경로 검색 페이지
class SearchPage extends ConsumerStatefulWidget {
  final String initialOrigin;
  final Function(String origin, String destination) onSearch;
  final VoidCallback onClose;

  const SearchPage({
    super.key,
    required this.initialOrigin,
    required this.onSearch,
    required this.onClose,
  });

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late TextEditingController _originController;
  late TextEditingController _destinationController;
  final FocusNode _originFocus = FocusNode();
  final FocusNode _destinationFocus = FocusNode();

  bool _isOriginFocused = false;
  bool _isDestinationFocused = true; // 기본적으로 도착지에 포커스

  @override
  void initState() {
    super.initState();
    _originController = TextEditingController(text: widget.initialOrigin);
    _destinationController = TextEditingController();

    _originFocus.addListener(() {
      setState(() => _isOriginFocused = _originFocus.hasFocus);
    });
    _destinationFocus.addListener(() {
      setState(() => _isDestinationFocused = _destinationFocus.hasFocus);
    });

    // 도착지 입력창에 자동 포커스
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _destinationFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _originFocus.dispose();
    _destinationFocus.dispose();
    super.dispose();
  }

  void _onSelectPlace(String placeName) {
    HapticService.light();

    if (_isDestinationFocused || (!_isOriginFocused && !_isDestinationFocused)) {
      _destinationController.text = placeName;
      // 검색 기록 추가 후 검색 실행
      ref.read(searchHistoryProvider.notifier).addRecentSearch(placeName);
      _performSearch();
    } else {
      _originController.text = placeName;
      _destinationFocus.requestFocus();
    }
  }

  void _performSearch() {
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();

    if (destination.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('도착지를 입력해주세요'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    // 검색 기록에 추가
    ref.read(searchHistoryProvider.notifier).addRecentSearch(destination);

    // 검색 실행
    widget.onSearch(origin.isEmpty ? '현재 위치' : origin, destination);
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(searchHistoryProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // 헤더 + 검색 입력
          _buildSearchHeader(),

          // 검색 결과/추천
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 저장된 장소 (집, 회사, 즐겨찾기)
                  if (historyState.savedPlaces.isNotEmpty) ...[
                    _buildSavedPlaces(historyState.savedPlaces),
                    const SizedBox(height: 16),
                  ],

                  // 최근 검색
                  if (historyState.recentSearches.isNotEmpty) ...[
                    _buildRecentSearches(historyState.recentSearches),
                    const SizedBox(height: 16),
                  ],

                  // 추천 장소
                  _buildSuggestedPlaces(),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 상단 바
          Row(
            children: [
              GestureDetector(
                onTap: widget.onClose,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(Icons.arrow_back, size: 24),
                ),
              ),
              const Expanded(
                child: Text(
                  '경로 검색',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 40), // 균형 맞추기
            ],
          ),

          const SizedBox(height: 16),

          // 출발지/도착지 입력
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                // 출발지
                _buildInputRow(
                  controller: _originController,
                  focusNode: _originFocus,
                  icon: Icons.trip_origin,
                  iconColor: AppColors.primary,
                  hint: '출발지',
                  isFocused: _isOriginFocused,
                ),

                // 연결선
                Padding(
                  padding: const EdgeInsets.only(left: 11),
                  child: Column(
                    children: List.generate(3, (index) => Container(
                      width: 2,
                      height: 4,
                      margin: const EdgeInsets.symmetric(vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(1),
                      ),
                    )),
                  ),
                ),

                // 도착지
                _buildInputRow(
                  controller: _destinationController,
                  focusNode: _destinationFocus,
                  icon: Icons.location_on,
                  iconColor: const Color(0xFFEF4444),
                  hint: '도착지를 입력하세요',
                  isFocused: _isDestinationFocused,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputRow({
    required TextEditingController controller,
    required FocusNode focusNode,
    required IconData icon,
    required Color iconColor,
    required String hint,
    required bool isFocused,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isFocused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: isFocused
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5)
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              style: const TextStyle(fontSize: 15),
              onSubmitted: (_) => _performSearch(),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                setState(() {});
              },
              child: Icon(Icons.clear, size: 18, color: Colors.grey[400]),
            ),
        ],
      ),
    );
  }

  Widget _buildSavedPlaces(List<SavedPlace> places) {
    // 집, 회사 먼저, 그 다음 즐겨찾기
    final homeWork = places.where((p) => p.type == 'home' || p.type == 'work').toList();
    final favorites = places.where((p) => p.type == 'favorite').toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // 집, 회사 가로 버튼
          if (homeWork.isNotEmpty)
            Row(
              children: homeWork.map((place) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: place == homeWork.last ? 0 : 8,
                    ),
                    child: TapBounce(
                      onTap: () => _onSelectPlace(place.address),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(place.icon, size: 20, color: AppColors.primary),
                            const SizedBox(width: 8),
                            Text(
                              place.name,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          // 즐겨찾기
          if (favorites.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '즐겨찾기',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    HapticService.light();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('즐겨찾기 관리 기능 준비 중'),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                      ),
                    );
                  },
                  child: Text(
                    '편집',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...favorites.map((place) => _buildPlaceItem(place)),
          ],
        ],
      ),
    );
  }

  Widget _buildPlaceItem(SavedPlace place) {
    return TapBounce(
      onTap: () => _onSelectPlace(place.address),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(place.icon, size: 18, color: AppColors.primary),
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
                  Text(
                    place.address,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSearches(List<String> searches) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '최근 검색',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticService.light();
                  ref.read(searchHistoryProvider.notifier).clearRecentSearches();
                },
                child: Text(
                  '전체 삭제',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[500],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...searches.take(5).map((search) => _buildRecentSearchItem(search)),
        ],
      ),
    );
  }

  Widget _buildRecentSearchItem(String search) {
    return TapBounce(
      onTap: () => _onSelectPlace(search),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        margin: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(Icons.history, size: 20, color: Colors.grey[400]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                search,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticService.light();
                ref.read(searchHistoryProvider.notifier).removeRecentSearch(search);
              },
              child: Icon(Icons.close, size: 18, color: Colors.grey[400]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestedPlaces() {
    final suggestions = [
      {'name': '강남역', 'address': '서울 강남구 강남대로 396', 'icon': Icons.subway_rounded},
      {'name': '서울역', 'address': '서울 용산구 한강대로 405', 'icon': Icons.train_rounded},
      {'name': '홍대입구역', 'address': '서울 마포구 양화로 160', 'icon': Icons.subway_rounded},
      {'name': '판교역', 'address': '경기 성남시 분당구 판교역로 160', 'icon': Icons.subway_rounded},
      {'name': '인천국제공항', 'address': '인천 중구 공항로 272', 'icon': Icons.flight_rounded},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '추천 장소',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          ...suggestions.map((place) => TapBounce(
            onTap: () => _onSelectPlace(place['address'] as String),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              margin: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      place['icon'] as IconData,
                      size: 18,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place['name'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          place['address'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: Colors.grey[400]),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}
