/// 자세 상태 모델
/// © 2026 LightOn Plus Lab

enum PostureStatus {
  good,    // 좋음 (녹)
  warning, // 보통 (노)
  bad,     // 나쁨 (빨)
  unknown, // 미확인
}

enum PostureSeverity {
  excellent, // 85+
  good,      // 70-84
  warning,   // 50-69
  critical,  // 0-49
}

class PostureData {
  final int postureScore;
  final double neckAngle;
  final double neckForward;
  final double shoulderTilt;
  final double bodyRotation;
  final String rotationDirection;
  final bool isGoodPosture;
  final List<String> issues;
  final PostureSeverity severity;
  final int? concentrationScore;
  final String? concentrationPattern;
  final bool isCalibrated;
  final int overallScore;
  final List<PostureWarning> warnings;
  final String source; // 'local', 'jetson-tof', 'jetson-pose'
  final String? serverType;
  final DateTime timestamp;
  final bool isEstimated;

  // LED 상태 + 이석 감지 + 집중도 (Jetson 확장 데이터)
  final String? ledColor;       // 'green', 'yellow', 'red' 등
  final bool isAway;            // 이석 감지
  final int? focusLevel;        // 집중도 0~100

  const PostureData({
    required this.postureScore,
    this.neckAngle = 0,
    this.neckForward = 0,
    this.shoulderTilt = 0,
    this.bodyRotation = 0,
    this.rotationDirection = 'none',
    this.isGoodPosture = true,
    this.issues = const [],
    this.severity = PostureSeverity.good,
    this.concentrationScore,
    this.concentrationPattern,
    this.isCalibrated = false,
    required this.overallScore,
    this.warnings = const [],
    this.source = 'local',
    this.serverType,
    required this.timestamp,
    this.isEstimated = false,
    this.ledColor,
    this.isAway = false,
    this.focusLevel,
  });

  PostureStatus get status {
    if (postureScore >= 80) return PostureStatus.good;
    if (postureScore >= 50) return PostureStatus.warning;
    return PostureStatus.bad;
  }

  factory PostureData.empty() {
    return PostureData(
      postureScore: 0,
      overallScore: 0,
      timestamp: DateTime.now(),
      isAway: false,
    );
  }

  factory PostureData.fromJson(Map<String, dynamic> json) {
    return PostureData(
      postureScore: json['postureScore'] ?? 0,
      neckAngle: (json['neckAngle'] ?? 0).toDouble(),
      neckForward: (json['neckForward'] ?? 0).toDouble(),
      shoulderTilt: (json['shoulderTilt'] ?? 0).toDouble(),
      bodyRotation: (json['bodyRotation'] ?? 0).toDouble(),
      rotationDirection: json['rotationDirection'] ?? 'none',
      isGoodPosture: json['isGoodPosture'] ?? true,
      issues: List<String>.from(json['issues'] ?? []),
      severity: _parseSeverity(json['severity']),
      concentrationScore: json['concentrationScore'],
      concentrationPattern: json['concentrationPattern'],
      isCalibrated: json['isCalibrated'] ?? false,
      overallScore: json['overallScore'] ?? 0,
      warnings: (json['warnings'] as List?)
              ?.map((w) => PostureWarning.fromJson(w))
              .toList() ??
          [],
      source: json['source'] ?? 'local',
      serverType: json['serverType'],
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      isEstimated: json['isEstimated'] ?? false,
      ledColor: json['ledColor'] ?? json['led_color'],
      isAway: json['isAway'] ?? json['is_away'] ?? false,
      focusLevel: json['focusLevel'] ?? json['focus_level'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'postureScore': postureScore,
      'neckAngle': neckAngle,
      'neckForward': neckForward,
      'shoulderTilt': shoulderTilt,
      'bodyRotation': bodyRotation,
      'rotationDirection': rotationDirection,
      'isGoodPosture': isGoodPosture,
      'issues': issues,
      'severity': severity.name,
      'concentrationScore': concentrationScore,
      'concentrationPattern': concentrationPattern,
      'isCalibrated': isCalibrated,
      'overallScore': overallScore,
      'warnings': warnings.map((w) => w.toJson()).toList(),
      'source': source,
      'serverType': serverType,
      'timestamp': timestamp.toIso8601String(),
      'isEstimated': isEstimated,
      'ledColor': ledColor,
      'isAway': isAway,
      'focusLevel': focusLevel,
    };
  }

  static PostureSeverity _parseSeverity(String? value) {
    switch (value) {
      case 'excellent':
        return PostureSeverity.excellent;
      case 'good':
        return PostureSeverity.good;
      case 'warning':
        return PostureSeverity.warning;
      case 'critical':
        return PostureSeverity.critical;
      default:
        return PostureSeverity.good;
    }
  }
}

class PostureWarning {
  final String type;
  final String level; // 'info', 'warning', 'critical'
  final String message;
  final double? value;

  const PostureWarning({
    required this.type,
    required this.level,
    required this.message,
    this.value,
  });

  factory PostureWarning.fromJson(Map<String, dynamic> json) {
    return PostureWarning(
      type: json['type'] ?? '',
      level: json['level'] ?? 'info',
      message: json['message'] ?? '',
      value: (json['value'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'level': level,
      'message': message,
      'value': value,
    };
  }
}
