import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/services/ubi_scoring_service.dart';

/// 주행 기록 카드 위젯
class DrivingHistoryCard extends StatelessWidget {
  final TripRecord trip;

  const DrivingHistoryCard({
    super.key,
    required this.trip,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('M월 d일 (E)', 'ko_KR');
    final timeFormat = DateFormat('HH:mm');
    final score = UBIScoringService.calculateTripScore(trip);

    // 연비 계산 (CO2 배출량 기반 추정)
    final fuelEfficiency = trip.distanceKm / (trip.co2EmissionKg / 2.31 + 0.01); // 2.31kg CO2/L 가솔린

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 상단: 날짜 및 점수
          Row(
            children: [
              // 날짜
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateFormat.format(trip.startTime),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${timeFormat.format(trip.startTime)} - ${timeFormat.format(trip.endTime)}',
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // 점수 배지
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getScoreColor(score.overallScore).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      score.grade,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${score.overallScore}점',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _getScoreColor(score.overallScore),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 중간: 주행 정보
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoItem(
                  Icons.route,
                  '${trip.distanceKm.toStringAsFixed(1)}km',
                  '거리',
                ),
                Container(width: 1, height: 30, color: const Color(0xFFE5E7EB)),
                _buildInfoItem(
                  Icons.timer_outlined,
                  '${trip.durationMinutes}분',
                  '시간',
                ),
                Container(width: 1, height: 30, color: const Color(0xFFE5E7EB)),
                _buildInfoItem(
                  Icons.speed,
                  '${trip.avgSpeedKmh.toStringAsFixed(0)}km/h',
                  '평균속도',
                ),
                Container(width: 1, height: 30, color: const Color(0xFFE5E7EB)),
                _buildInfoItem(
                  Icons.local_gas_station_outlined,
                  '${fuelEfficiency.toStringAsFixed(1)}km/L',
                  '연비',
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 하단: 이벤트 요약
          if (trip.events.isNotEmpty) ...[
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_outlined,
                  size: 16,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 6),
                Text(
                  '운전 이벤트 ${trip.events.length}건',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                ..._buildEventBadges(trip.events.map((e) => e.event).toList()),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 14,
                        color: Color(0xFF10B981),
                      ),
                      SizedBox(width: 4),
                      Text(
                        '안전 운전 완료',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '+${score.earnedPoints}P',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6366F1),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF6B7280)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF9CA3AF),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildEventBadges(List<DrivingEvent> events) {
    final eventCounts = <DrivingEvent, int>{};
    for (final event in events) {
      eventCounts[event] = (eventCounts[event] ?? 0) + 1;
    }

    return eventCounts.entries.take(3).map((entry) {
      return Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: _getEventColor(entry.key).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _getEventEmoji(entry.key),
                style: const TextStyle(fontSize: 10),
              ),
              const SizedBox(width: 4),
              Text(
                '${entry.value}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _getEventColor(entry.key),
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Color _getScoreColor(int score) {
    if (score >= 90) return const Color(0xFF10B981);
    if (score >= 80) return const Color(0xFF3B82F6);
    if (score >= 70) return const Color(0xFFF59E0B);
    if (score >= 60) return const Color(0xFFF97316);
    return const Color(0xFFEF4444);
  }

  Color _getEventColor(DrivingEvent event) {
    switch (event) {
      case DrivingEvent.rapidAcceleration:
        return const Color(0xFFF97316);
      case DrivingEvent.hardBraking:
        return const Color(0xFFEF4444);
      case DrivingEvent.speeding:
        return const Color(0xFFDC2626);
      case DrivingEvent.sharpTurn:
        return const Color(0xFFF59E0B);
      case DrivingEvent.idling:
        return const Color(0xFF6B7280);
      case DrivingEvent.phoneUsage:
        return const Color(0xFFEC4899);
      case DrivingEvent.seatbeltOff:
        return const Color(0xFFDC2626);
      case DrivingEvent.nightDriving:
        return const Color(0xFF3B82F6);
      case DrivingEvent.longDriving:
        return const Color(0xFF6366F1);
      case DrivingEvent.smoothAcceleration:
      case DrivingEvent.gentleBraking:
      case DrivingEvent.ecoSpeed:
      case DrivingEvent.safeTurn:
        return const Color(0xFF10B981);
    }
  }

  String _getEventEmoji(DrivingEvent event) {
    switch (event) {
      case DrivingEvent.rapidAcceleration:
        return '🚀';
      case DrivingEvent.hardBraking:
        return '🛑';
      case DrivingEvent.speeding:
        return '⚡';
      case DrivingEvent.sharpTurn:
        return '↩️';
      case DrivingEvent.idling:
        return '🅿️';
      case DrivingEvent.phoneUsage:
        return '📱';
      case DrivingEvent.seatbeltOff:
        return '🚨';
      case DrivingEvent.nightDriving:
        return '🌙';
      case DrivingEvent.longDriving:
        return '⏰';
      case DrivingEvent.smoothAcceleration:
        return '✨';
      case DrivingEvent.gentleBraking:
        return '👍';
      case DrivingEvent.ecoSpeed:
        return '🌿';
      case DrivingEvent.safeTurn:
        return '✅';
    }
  }
}
