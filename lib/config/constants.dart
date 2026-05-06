/// FocusGuard 상수 정의
/// © 2026 LightOn Plus Lab

class AppConstants {
  AppConstants._();

  // ===== 앱 정보 =====
  static const String appName = 'FocusGuard';
  static const String appVersion = '1.0.0';
  static const String companyName = '라이트온 플러스 랩';
  static const String companyNameEn = 'LightOn Plus Lab';
  static const String ceoName = '박승혁';
  static const String businessNumber = '229-15-70907';
  static const String salesRegistration = '제 2026-안양동안-0514 호';
  static const String address = '경기도 안양시 동안구 관평로 333, 6동 504호';
  static const String phone = '070-8098-5734';
  static const String email = 'support@lightonpluslab.com';
  static const String copyright = '© 2026 LightOn Plus Lab';

  // ===== 자세 점수 기준 =====
  static const int postureGoodThreshold = 80;
  static const int postureWarningThreshold = 50;

  // ===== 자세 각도 기준 =====
  static const double neckForwardLimit = 10.0; // 거북목 기준 (도)
  static const double shoulderTiltLimit = 5.0; // 어깨 기울기 기준 (도)
  static const double spineTiltLimit = 5.0;    // 척추 기울기 기준 (도)
  static const double bodyRotationLimit = 15.0; // 몸 회전 기준 (도)

  // ===== 세션 설정 =====
  static const int minSessionDurationSec = 60;    // 최소 세션 길이 (초)
  static const int sessionAutoEndMinutes = 120;     // 자동 종료 (분)
  static const int alertCooldownSec = 30;           // 알림 쿨다운 (초)

  // ===== Jetson 연결 =====
  static const int jetsonDefaultPort = 8765;
  static const int jetsonConnectTimeoutMs = 10000;
  static const int jetsonReconnectDelayMs = 3000;
  static const int jetsonMaxReconnectAttempts = 5;
  static const int jetsonPingIntervalMs = 30000;
  static const int jetsonFrameThrottleMs = 100; // 초당 최대 10프레임

  // ===== API =====
  static const String geminiModel = 'gemini-2.0-flash';
  static const int apiTimeoutSec = 30;

  // ===== 카메라 =====
  static const double cameraFrameRate = 15.0; // ML Kit 분석 FPS
  static const int cameraResolutionWidth = 640;
  static const int cameraResolutionHeight = 480;

  // ===== 오프라인 =====
  static const int maxOfflineSessions = 100;
  static const String offlineStorageKey = 'offline_sessions';

  // ===== 공유 =====
  static const String shareHashtag = '#FocusGuard';
  static const String shareUrl = 'https://focusguard.app';
}
