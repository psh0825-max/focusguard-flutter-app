import 'package:flutter/services.dart';

/// 알림 서비스 (나쁜 자세 시 진동 + 소리)
/// © 2026 LightOn Plus Lab

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  bool _isInitialized = false;
  bool _isEnabled = true;
  bool _vibrationEnabled = true;
  bool _soundEnabled = true;

  /// 초기화
  Future<void> initialize() async {
    if (_isInitialized) return;

    // TODO: flutter_local_notifications 초기화
    // final initSettings = InitializationSettings(
    //   android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    //   iOS: DarwinInitializationSettings(),
    // );
    // await FlutterLocalNotificationsPlugin().initialize(initSettings);

    _isInitialized = true;
  }

  /// 나쁜 자세 알림
  Future<void> notifyBadPosture({
    String title = '자세를 바로잡으세요!',
    String body = '나쁜 자세가 감지되었습니다. 허리를 펴고 목을 뒤로 빼주세요.',
    List<String> issues = const [],
  }) async {
    if (!_isEnabled) return;

    // 진동
    if (_vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }

    // 알림
    // TODO: flutter_local_notifications로 알림 표시
    // await FlutterLocalNotificationsPlugin().show(
    //   0,
    //   title,
    //   _getBodyFromIssues(issues) ?? body,
    //   const NotificationDetails(
    //     android: AndroidNotificationDetails(
    //       'posture_alert',
    //       '자세 알림',
    //       importance: Importance.high,
    //       priority: Priority.high,
    //       playSound: true,
    //       enableVibration: true,
    //     ),
    //     iOS: DarwinNotificationDetails(
    //       sound: 'alert.aiff',
    //     ),
    //   ),
    // );
  }

  /// 세션 완료 알림
  Future<void> notifySessionComplete({
    required int durationMinutes,
    required int averageScore,
  }) async {
    if (!_isEnabled) return;

    final emoji = averageScore >= 80 ? '🎉' : averageScore >= 60 ? '👍' : '💪';

    // TODO: 알림 표시
    // await FlutterLocalNotificationsPlugin().show(
    //   1,
    //   '$emoji 세션 완료!',
    //   '${durationMinutes}분 동안 평균 자세 점수: $averageScore점',
    //   ...
    // );
  }

  /// 이슈별 메시지 생성
  String? _getBodyFromIssues(List<String> issues) {
    if (issues.isEmpty) return null;

    final messages = <String>[];
    for (final issue in issues) {
      switch (issue) {
        case 'turtle_neck':
          messages.add('거북목 자세입니다. 목을 뒤로 빼세요.');
          break;
        case 'shoulder_imbalance':
          messages.add('어깨가 기울어져 있습니다.');
          break;
        case 'spine_misalignment':
          messages.add('척추가 틀어져 있습니다.');
          break;
        case 'body_rotated':
          messages.add('몸이 한쪽으로 돌아가 있습니다.');
          break;
        default:
          messages.add('자세를 바로잡아 주세요.');
      }
    }

    return messages.join(' ');
  }

  /// 가벼운 진동 (경고)
  void lightVibrate() {
    if (_vibrationEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  /// 강한 진동 (위험)
  void heavyVibrate() {
    if (_vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  // ===== 설정 =====

  void setEnabled(bool enabled) => _isEnabled = enabled;
  void setVibrationEnabled(bool enabled) => _vibrationEnabled = enabled;
  void setSoundEnabled(bool enabled) => _soundEnabled = enabled;

  bool get isEnabled => _isEnabled;
  bool get vibrationEnabled => _vibrationEnabled;
  bool get soundEnabled => _soundEnabled;
}
