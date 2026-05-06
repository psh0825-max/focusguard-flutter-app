/// 세션 기록 모델
/// © 2026 LightOn Plus Lab

class SessionRecord {
  final String id;
  final String userId;
  final DateTime startTime;
  final DateTime? endTime;
  final int durationMinutes;
  final int averagePostureScore;
  final int averageFocusScore;
  final int goodPosturePercent;
  final int warningPosturePercent;
  final int badPosturePercent;
  final int alertCount;
  final int awaySeconds;
  final int awayCount;
  final String source; // 'local', 'jetson'
  final bool isSynced;
  final Map<String, dynamic>? metadata;

  const SessionRecord({
    required this.id,
    required this.userId,
    required this.startTime,
    this.endTime,
    this.durationMinutes = 0,
    this.averagePostureScore = 0,
    this.averageFocusScore = 0,
    this.goodPosturePercent = 0,
    this.warningPosturePercent = 0,
    this.badPosturePercent = 0,
    this.alertCount = 0,
    this.awaySeconds = 0,
    this.awayCount = 0,
    this.source = 'local',
    this.isSynced = false,
    this.metadata,
  });

  bool get isActive => endTime == null;

  Duration get duration {
    if (endTime != null) {
      return endTime!.difference(startTime);
    }
    return DateTime.now().difference(startTime);
  }

  String get formattedDuration {
    final d = duration;
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}시간 ${minutes}분';
    }
    return '${minutes}분';
  }

  SessionRecord copyWith({
    DateTime? endTime,
    int? durationMinutes,
    int? averagePostureScore,
    int? averageFocusScore,
    int? goodPosturePercent,
    int? warningPosturePercent,
    int? badPosturePercent,
    int? alertCount,
    int? awaySeconds,
    int? awayCount,
    bool? isSynced,
    Map<String, dynamic>? metadata,
  }) {
    return SessionRecord(
      id: id,
      userId: userId,
      startTime: startTime,
      endTime: endTime ?? this.endTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      averagePostureScore: averagePostureScore ?? this.averagePostureScore,
      averageFocusScore: averageFocusScore ?? this.averageFocusScore,
      goodPosturePercent: goodPosturePercent ?? this.goodPosturePercent,
      warningPosturePercent: warningPosturePercent ?? this.warningPosturePercent,
      badPosturePercent: badPosturePercent ?? this.badPosturePercent,
      alertCount: alertCount ?? this.alertCount,
      awaySeconds: awaySeconds ?? this.awaySeconds,
      awayCount: awayCount ?? this.awayCount,
      source: source,
      isSynced: isSynced ?? this.isSynced,
      metadata: metadata ?? this.metadata,
    );
  }

  factory SessionRecord.fromJson(Map<String, dynamic> json) {
    return SessionRecord(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      startTime: DateTime.parse(json['startTime']),
      endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
      durationMinutes: json['durationMinutes'] ?? 0,
      averagePostureScore: json['averagePostureScore'] ?? 0,
      averageFocusScore: json['averageFocusScore'] ?? 0,
      goodPosturePercent: json['goodPosturePercent'] ?? 0,
      warningPosturePercent: json['warningPosturePercent'] ?? 0,
      badPosturePercent: json['badPosturePercent'] ?? 0,
      alertCount: json['alertCount'] ?? 0,
      awaySeconds: json['awaySeconds'] ?? 0,
      awayCount: json['awayCount'] ?? 0,
      source: json['source'] ?? 'local',
      isSynced: json['isSynced'] ?? false,
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'durationMinutes': durationMinutes,
      'averagePostureScore': averagePostureScore,
      'averageFocusScore': averageFocusScore,
      'goodPosturePercent': goodPosturePercent,
      'warningPosturePercent': warningPosturePercent,
      'badPosturePercent': badPosturePercent,
      'alertCount': alertCount,
      'awaySeconds': awaySeconds,
      'awayCount': awayCount,
      'source': source,
      'isSynced': isSynced,
      'metadata': metadata,
    };
  }
}

/// 일별 통계
class DailyStats {
  final DateTime date;
  final int totalMinutes;
  final int sessionCount;
  final int averagePostureScore;
  final int averageFocusScore;
  final int goodPosturePercent;

  const DailyStats({
    required this.date,
    this.totalMinutes = 0,
    this.sessionCount = 0,
    this.averagePostureScore = 0,
    this.averageFocusScore = 0,
    this.goodPosturePercent = 0,
  });

  factory DailyStats.fromSessions(DateTime date, List<SessionRecord> sessions) {
    if (sessions.isEmpty) {
      return DailyStats(date: date);
    }

    final totalMin = sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final avgPosture = sessions.fold<int>(0, (sum, s) => sum + s.averagePostureScore) ~/ sessions.length;
    final avgFocus = sessions.fold<int>(0, (sum, s) => sum + s.averageFocusScore) ~/ sessions.length;
    final avgGoodPercent = sessions.fold<int>(0, (sum, s) => sum + s.goodPosturePercent) ~/ sessions.length;

    return DailyStats(
      date: date,
      totalMinutes: totalMin,
      sessionCount: sessions.length,
      averagePostureScore: avgPosture,
      averageFocusScore: avgFocus,
      goodPosturePercent: avgGoodPercent,
    );
  }
}
