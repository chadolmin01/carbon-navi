import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'driving_event_detector_service.dart';

/// 저장된 주행 기록
class SavedTrip {
  final int? id;
  final DateTime startTime;
  final DateTime endTime;
  final double distanceKm;
  final double avgSpeedKmh;
  final double maxSpeedKmh;
  final double co2EmissionKg;
  final double score;
  final String grade;
  final int totalEvents;
  final int negativeEvents;
  final int positiveEvents;
  final List<DetectedDrivingEvent> events;
  final DrivingSessionStats stats;

  SavedTrip({
    this.id,
    required this.startTime,
    required this.endTime,
    required this.distanceKm,
    required this.avgSpeedKmh,
    required this.maxSpeedKmh,
    required this.co2EmissionKg,
    required this.score,
    required this.grade,
    required this.totalEvents,
    required this.negativeEvents,
    required this.positiveEvents,
    required this.events,
    required this.stats,
  });

  Duration get duration => endTime.difference(startTime);

  Map<String, dynamic> toMap() => {
    'start_time': startTime.toIso8601String(),
    'end_time': endTime.toIso8601String(),
    'distance_km': distanceKm,
    'avg_speed_kmh': avgSpeedKmh,
    'max_speed_kmh': maxSpeedKmh,
    'co2_emission_kg': co2EmissionKg,
    'score': score,
    'grade': grade,
    'total_events': totalEvents,
    'negative_events': negativeEvents,
    'positive_events': positiveEvents,
    'events_json': jsonEncode(events.map((e) => e.toJson()).toList()),
    'stats_json': jsonEncode(stats.toJson()),
  };

  factory SavedTrip.fromMap(Map<String, dynamic> map) {
    final eventsJson = jsonDecode(map['events_json'] as String) as List;
    final statsJson = jsonDecode(map['stats_json'] as String) as Map<String, dynamic>;

    return SavedTrip(
      id: map['id'] as int?,
      startTime: DateTime.parse(map['start_time'] as String),
      endTime: DateTime.parse(map['end_time'] as String),
      distanceKm: (map['distance_km'] as num).toDouble(),
      avgSpeedKmh: (map['avg_speed_kmh'] as num).toDouble(),
      maxSpeedKmh: (map['max_speed_kmh'] as num).toDouble(),
      co2EmissionKg: (map['co2_emission_kg'] as num).toDouble(),
      score: (map['score'] as num).toDouble(),
      grade: map['grade'] as String,
      totalEvents: map['total_events'] as int,
      negativeEvents: map['negative_events'] as int,
      positiveEvents: map['positive_events'] as int,
      events: eventsJson.map((e) => _eventFromJson(e as Map<String, dynamic>)).toList(),
      stats: _statsFromJson(statsJson),
    );
  }

  static DetectedDrivingEvent _eventFromJson(Map<String, dynamic> json) {
    return DetectedDrivingEvent(
      type: DetectedEventType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DetectedEventType.smoothDriving,
      ),
      timestamp: DateTime.parse(json['timestamp'] as String),
      latitude: json['latitude'] as double?,
      longitude: json['longitude'] as double?,
      speed: json['speed'] as double?,
      acceleration: json['acceleration'] as double?,
      severity: (json['severity'] as num).toDouble(),
      message: json['message'] as String,
    );
  }

  static DrivingSessionStats _statsFromJson(Map<String, dynamic> json) {
    final stats = DrivingSessionStats();
    stats.rapidAccelerationCount = json['rapidAccelerationCount'] as int? ?? 0;
    stats.hardBrakingCount = json['hardBrakingCount'] as int? ?? 0;
    stats.sharpTurnCount = json['sharpTurnCount'] as int? ?? 0;
    stats.speedingCount = json['speedingCount'] as int? ?? 0;
    stats.smoothDrivingCount = json['smoothDrivingCount'] as int? ?? 0;
    stats.ecoSpeedCount = json['ecoSpeedCount'] as int? ?? 0;
    stats.totalDistance = (json['totalDistance'] as num?)?.toDouble() ?? 0;
    stats.maxSpeed = (json['maxSpeed'] as num?)?.toDouble() ?? 0;
    stats.avgSpeed = (json['avgSpeed'] as num?)?.toDouble() ?? 0;
    stats.totalScoreImpact = (json['totalScoreImpact'] as num?)?.toDouble() ?? 0;
    return stats;
  }
}

/// 월간 통계
class MonthlyDrivingStats {
  final int year;
  final int month;
  final int tripCount;
  final double totalDistanceKm;
  final double avgScore;
  final double totalCo2Kg;
  final int totalNegativeEvents;
  final int totalPositiveEvents;

  MonthlyDrivingStats({
    required this.year,
    required this.month,
    required this.tripCount,
    required this.totalDistanceKm,
    required this.avgScore,
    required this.totalCo2Kg,
    required this.totalNegativeEvents,
    required this.totalPositiveEvents,
  });
}

/// 주행 데이터 로컬 저장소 서비스
class TripDatabaseService {
  static final TripDatabaseService _instance = TripDatabaseService._internal();
  factory TripDatabaseService() => _instance;
  TripDatabaseService._internal();

  Database? _database;

  static const String _tableName = 'trips';
  static const String _dbName = 'carbon_navi_trips.db';
  static const int _dbVersion = 1;

  /// 데이터베이스 초기화
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    debugPrint('📁 데이터베이스 경로: $path');

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        distance_km REAL NOT NULL,
        avg_speed_kmh REAL NOT NULL,
        max_speed_kmh REAL NOT NULL,
        co2_emission_kg REAL NOT NULL,
        score REAL NOT NULL,
        grade TEXT NOT NULL,
        total_events INTEGER NOT NULL,
        negative_events INTEGER NOT NULL,
        positive_events INTEGER NOT NULL,
        events_json TEXT NOT NULL,
        stats_json TEXT NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 인덱스 생성
    await db.execute('CREATE INDEX idx_start_time ON $_tableName (start_time)');
    await db.execute('CREATE INDEX idx_score ON $_tableName (score)');

    debugPrint('✅ 주행 기록 테이블 생성 완료');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 향후 스키마 업그레이드 시 사용
  }

  /// 주행 기록 저장
  Future<int> saveTrip(SavedTrip trip) async {
    final db = await database;
    final id = await db.insert(_tableName, trip.toMap());
    debugPrint('💾 주행 기록 저장 완료 (ID: $id)');
    return id;
  }

  /// 주행 기록 조회 (최신순)
  Future<List<SavedTrip>> getTrips({int limit = 50, int offset = 0}) async {
    final db = await database;
    final results = await db.query(
      _tableName,
      orderBy: 'start_time DESC',
      limit: limit,
      offset: offset,
    );
    return results.map((map) => SavedTrip.fromMap(map)).toList();
  }

  /// 특정 기간 주행 기록 조회
  Future<List<SavedTrip>> getTripsByDateRange(DateTime start, DateTime end) async {
    final db = await database;
    final results = await db.query(
      _tableName,
      where: 'start_time >= ? AND start_time <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'start_time DESC',
    );
    return results.map((map) => SavedTrip.fromMap(map)).toList();
  }

  /// 오늘 주행 기록 조회
  Future<List<SavedTrip>> getTodayTrips() async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    return getTripsByDateRange(todayStart, todayEnd);
  }

  /// 이번 주 주행 기록 조회
  Future<List<SavedTrip>> getThisWeekTrips() async {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartDate = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return getTripsByDateRange(weekStartDate, now);
  }

  /// 이번 달 주행 기록 조회
  Future<List<SavedTrip>> getThisMonthTrips() async {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    return getTripsByDateRange(monthStart, now);
  }

  /// 주행 기록 삭제
  Future<int> deleteTrip(int id) async {
    final db = await database;
    return await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 모든 주행 기록 삭제
  Future<int> deleteAllTrips() async {
    final db = await database;
    return await db.delete(_tableName);
  }

  /// 총 주행 기록 수
  Future<int> getTripCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// 전체 통계
  Future<Map<String, dynamic>> getOverallStats() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT
        COUNT(*) as trip_count,
        COALESCE(SUM(distance_km), 0) as total_distance,
        COALESCE(AVG(score), 0) as avg_score,
        COALESCE(SUM(co2_emission_kg), 0) as total_co2,
        COALESCE(MAX(score), 0) as best_score,
        COALESCE(SUM(negative_events), 0) as total_negative_events,
        COALESCE(SUM(positive_events), 0) as total_positive_events
      FROM $_tableName
    ''');

    if (result.isEmpty) {
      return {
        'tripCount': 0,
        'totalDistanceKm': 0.0,
        'avgScore': 0.0,
        'totalCo2Kg': 0.0,
        'bestScore': 0.0,
        'totalNegativeEvents': 0,
        'totalPositiveEvents': 0,
      };
    }

    final row = result.first;
    return {
      'tripCount': row['trip_count'] as int,
      'totalDistanceKm': (row['total_distance'] as num).toDouble(),
      'avgScore': (row['avg_score'] as num).toDouble(),
      'totalCo2Kg': (row['total_co2'] as num).toDouble(),
      'bestScore': (row['best_score'] as num).toDouble(),
      'totalNegativeEvents': row['total_negative_events'] as int,
      'totalPositiveEvents': row['total_positive_events'] as int,
    };
  }

  /// 월간 통계 조회
  Future<List<MonthlyDrivingStats>> getMonthlyStats({int months = 6}) async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT
        strftime('%Y', start_time) as year,
        strftime('%m', start_time) as month,
        COUNT(*) as trip_count,
        COALESCE(SUM(distance_km), 0) as total_distance,
        COALESCE(AVG(score), 0) as avg_score,
        COALESCE(SUM(co2_emission_kg), 0) as total_co2,
        COALESCE(SUM(negative_events), 0) as negative_events,
        COALESCE(SUM(positive_events), 0) as positive_events
      FROM $_tableName
      WHERE start_time >= date('now', '-$months months')
      GROUP BY year, month
      ORDER BY year DESC, month DESC
    ''');

    return result.map((row) => MonthlyDrivingStats(
      year: int.parse(row['year'] as String),
      month: int.parse(row['month'] as String),
      tripCount: row['trip_count'] as int,
      totalDistanceKm: (row['total_distance'] as num).toDouble(),
      avgScore: (row['avg_score'] as num).toDouble(),
      totalCo2Kg: (row['total_co2'] as num).toDouble(),
      totalNegativeEvents: row['negative_events'] as int,
      totalPositiveEvents: row['positive_events'] as int,
    )).toList();
  }

  /// 점수 추이 (최근 N개 주행)
  Future<List<double>> getScoreTrend({int count = 10}) async {
    final db = await database;
    final result = await db.query(
      _tableName,
      columns: ['score'],
      orderBy: 'start_time DESC',
      limit: count,
    );
    return result.map((row) => (row['score'] as num).toDouble()).toList().reversed.toList();
  }

  /// 연속 주행 일수 계산
  Future<int> getStreakDays() async {
    final trips = await getTrips(limit: 100);
    if (trips.isEmpty) return 0;

    int streak = 1;
    DateTime lastDate = DateTime(
      trips.first.startTime.year,
      trips.first.startTime.month,
      trips.first.startTime.day,
    );

    for (int i = 1; i < trips.length; i++) {
      final tripDate = DateTime(
        trips[i].startTime.year,
        trips[i].startTime.month,
        trips[i].startTime.day,
      );

      final diff = lastDate.difference(tripDate).inDays;
      if (diff == 1) {
        streak++;
        lastDate = tripDate;
      } else if (diff > 1) {
        break;
      }
    }

    return streak;
  }

  /// 데이터베이스 닫기
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
