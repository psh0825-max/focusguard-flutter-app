import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/posture.dart';
import '../config/constants.dart';

/// Jetson 이벤트
class JetsonEvent {
  final String type;
  final Map<String, dynamic> data;

  const JetsonEvent({required this.type, this.data = const {}});
}

typedef JetsonEventListener = void Function(JetsonEvent event);

/// Jetson Orin Nano WebSocket 연결 서비스
/// 하이브리드 방식: 젯슨 연결 시 고급 분석, 미연결 시 로컬 MediaPipe
///
/// 지원 서버 타입:
/// - 'tof': JETSON_DEPLOY_PACKAGE (ToF 카메라 + 브로드캐스트)
/// - 'pose': pose_server.py (앱 카메라 + 프레임 분석)
/// © 2026 LightOn Plus Lab

class JetsonService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  bool isConnected = false;
  bool isConnecting = false;
  String? serverUrl;
  String? serverType; // 'tof' | 'pose'
  int _reconnectAttempts = 0;
  Timer? _pingTimer;
  DateTime? _lastMessageTime;
  int _frameId = 0;
  DateTime? _lastFrameSentAt;

  final Set<JetsonEventListener> _listeners = {};
  Map<String, dynamic>? lastData;

  /// 리스너 등록
  void addListener(JetsonEventListener listener) {
    _listeners.add(listener);
  }

  /// 리스너 제거
  void removeListener(JetsonEventListener listener) {
    _listeners.remove(listener);
  }

  void _notifyListeners(JetsonEvent event) {
    for (final listener in _listeners) {
      try {
        listener(event);
      } catch (e) {
        // 리스너 에러 무시
      }
    }
  }

  /// 젯슨 서버에 연결
  Future<void> connect(String serverIp, {int port = 8765, String serverType = 'auto'}) async {
    if (isConnected || isConnecting) return;

    isConnecting = true;
    _notifyListeners(JetsonEvent(
      type: 'connecting',
      data: {'ip': serverIp, 'port': port},
    ));

    try {
      // 서버 타입 결정
      if (serverType == 'auto') {
        this.serverType = await _detectServerType(serverIp, port);
      } else {
        this.serverType = serverType;
      }

      _notifyListeners(JetsonEvent(
        type: 'server_type_detected',
        data: {'serverType': this.serverType!},
      ));

      // URL 설정
      if (this.serverType == 'pose') {
        serverUrl = 'ws://$serverIp:$port/ws/pose';
      } else {
        serverUrl = 'ws://$serverIp:$port';
      }

      await _createConnection();
    } catch (e) {
      isConnecting = false;
      this.serverType = null;
      _notifyListeners(JetsonEvent(
        type: 'error',
        data: {'error': e.toString()},
      ));
    }
  }

  /// 서버 타입 자동 감지
  Future<String> _detectServerType(String ip, int port) async {
    // TODO: HTTP health check로 pose 서버 감지
    // 기본: tof 서버로 가정
    return 'tof';
  }

  /// WebSocket 연결 생성
  Future<void> _createConnection() async {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(serverUrl!));

      // 타임아웃
      final timeout = Timer(
        Duration(milliseconds: AppConstants.jetsonConnectTimeoutMs),
        () {
          if (!isConnected) {
            _channel?.sink.close();
            _notifyListeners(const JetsonEvent(
              type: 'error',
              data: {'error': '연결 시간 초과'},
            ));
          }
        },
      );

      _subscription = _channel!.stream.listen(
        (message) {
          timeout.cancel();
          if (!isConnected) {
            isConnected = true;
            isConnecting = false;
            _reconnectAttempts = 0;
            _notifyListeners(JetsonEvent(
              type: 'connected',
              data: {'url': serverUrl!},
            ));
            _startPing();
          }
          _handleMessage(message);
        },
        onError: (error) {
          timeout.cancel();
          _handleClose('오류: $error');
        },
        onDone: () {
          timeout.cancel();
          _handleClose('연결 종료');
        },
      );
    } catch (e) {
      isConnecting = false;
      _notifyListeners(JetsonEvent(
        type: 'error',
        data: {'error': 'WebSocket 연결 오류: $e'},
      ));
    }
  }

  /// 메시지 처리
  void _handleMessage(dynamic rawMessage) {
    try {
      final data = jsonDecode(rawMessage as String) as Map<String, dynamic>;
      lastData = data;
      _lastMessageTime = DateTime.now();

      final type = data['type'] as String?;

      if (serverType == 'tof') {
        _handleTofMessage(type, data);
      } else if (serverType == 'pose') {
        _handlePoseMessage(type, data);
      }
    } catch (e) {
      // 파싱 에러 무시
    }
  }

  /// ToF 서버 메시지 처리
  void _handleTofMessage(String? type, Map<String, dynamic> data) {
    switch (type) {
      case 'health_data':
        final postureData = _convertTofToPostureData(data);
        _notifyListeners(JetsonEvent(
          type: 'posture_data',
          data: {'posture': postureData.toJson(), 'raw': data},
        ));
        break;
      case 'ai_feedback':
        _notifyListeners(JetsonEvent(type: 'ai_feedback', data: data));
        break;
      case 'ai_profile':
        _notifyListeners(JetsonEvent(type: 'ai_profile', data: data));
        break;
      case 'history':
        _notifyListeners(JetsonEvent(type: 'history', data: data));
        break;
      case 'initial':
        _notifyListeners(JetsonEvent(type: 'initial', data: data));
        break;
      case 'pong':
      case 'heartbeat':
        break; // 무시
      default:
        _notifyListeners(JetsonEvent(type: 'message', data: data));
    }
  }

  /// Pose 서버 메시지 처리
  void _handlePoseMessage(String? type, Map<String, dynamic> data) {
    switch (type) {
      case 'analysis':
        final postureData = _convertPoseToPostureData(data);
        _notifyListeners(JetsonEvent(
          type: 'posture_data',
          data: {'posture': postureData.toJson(), 'raw': data},
        ));
        break;
      case 'connected':
        _notifyListeners(JetsonEvent(type: 'initial', data: data));
        break;
      case 'error':
        _notifyListeners(JetsonEvent(
          type: 'analysis_error',
          data: {'error': data['message']},
        ));
        break;
      case 'pong':
        break;
      default:
        _notifyListeners(JetsonEvent(type: 'message', data: data));
    }
  }

  /// ToF 데이터 → PostureData 변환
  PostureData _convertTofToPostureData(Map<String, dynamic> data) {
    final posture = data['posture'] as Map<String, dynamic>? ?? {};
    final concentration = data['concentration'] as Map<String, dynamic>? ?? {};
    final warnings = data['warnings'] as List? ?? [];

    final neckForward = _toDouble(posture['neck_forward']);
    final spineTilt = _toDouble(posture['spine_tilt']);
    final hipTilt = _toDouble(posture['hip_tilt']);
    final score = _toInt(posture['score']);

    final issues = <String>[];
    if (neckForward > 10) issues.add('turtle_neck');
    if (spineTilt.abs() > 5) issues.add('shoulder_imbalance');
    if (hipTilt.abs() > 5) issues.add('spine_misalignment');
    if (hipTilt.abs() > 15) issues.add('body_rotated');

    return PostureData(
      postureScore: score,
      neckAngle: _toDouble(posture['neck_angle']),
      neckForward: neckForward,
      shoulderTilt: spineTilt,
      bodyRotation: hipTilt.abs(),
      rotationDirection: hipTilt.abs() > 5 ? 'lateral' : 'none',
      isGoodPosture: score >= 70,
      issues: issues,
      severity: _getSeverity(score),
      concentrationScore: _toIntNullable(concentration['score']),
      concentrationPattern: concentration['pattern'] as String?,
      isCalibrated: concentration['is_calibrated'] == true,
      overallScore: _toInt(data['overall_score']),
      warnings: (warnings)
          .map((w) => PostureWarning.fromJson(w as Map<String, dynamic>))
          .toList(),
      source: 'jetson-tof',
      serverType: 'tof',
      timestamp: DateTime.now(),
    );
  }

  /// Pose 데이터 → PostureData 변환
  PostureData _convertPoseToPostureData(Map<String, dynamic> data) {
    final posture = data['posture'] as Map<String, dynamic>? ?? {};

    return PostureData(
      postureScore: _toInt(posture['score']),
      neckAngle: _toDouble(posture['neckAngle']),
      neckForward: _toDouble(posture['neckAngle']),
      shoulderTilt: _toDouble(posture['shoulderTilt']),
      bodyRotation: _toDouble(posture['spineOffset']),
      isGoodPosture: posture['isGoodPosture'] == true,
      issues: List<String>.from(posture['issues'] ?? []),
      severity: _parseSeverity(posture['severity'] as String?),
      overallScore: _toInt(posture['score']),
      source: 'jetson-pose',
      serverType: 'pose',
      timestamp: DateTime.now(),
    );
  }

  /// 프레임 전송 (Pose 서버 전용)
  bool sendFrame(String imageData) {
    if (!isConnected || _channel == null || serverType != 'pose') return false;

    final now = DateTime.now();
    if (_lastFrameSentAt != null &&
        now.difference(_lastFrameSentAt!).inMilliseconds <
            AppConstants.jetsonFrameThrottleMs) {
      return false;
    }
    _lastFrameSentAt = now;

    try {
      _frameId++;
      _channel!.sink.add(jsonEncode({
        'type': 'frame',
        'frameId': _frameId,
        'image': imageData,
      }));
      return true;
    } catch (e) {
      return false;
    }
  }

  /// AI 리포트 요청
  bool requestAIReport({String reportType = 'daily'}) {
    if (!isConnected || _channel == null) return false;
    _channel!.sink.add(jsonEncode({
      'type': 'get_ai_report',
      'report_type': reportType,
    }));
    return true;
  }

  /// AI 프로필 조회
  bool getAIProfile() {
    if (!isConnected || _channel == null) return false;
    _channel!.sink.add(jsonEncode({'type': 'get_ai_profile'}));
    return true;
  }

  /// TTS 설정
  bool setTTS(bool enabled, {String? voice}) {
    if (!isConnected || _channel == null) return false;
    _channel!.sink.add(jsonEncode({
      'type': 'set_tts',
      'enabled': enabled,
      if (voice != null) 'voice': voice,
    }));
    return true;
  }

  /// 분석 리셋
  void resetAnalysis() {
    if (isConnected && _channel != null && serverType == 'pose') {
      _channel!.sink.add(jsonEncode({'type': 'reset'}));
    }
  }

  /// 히스토리 요청
  void requestHistory() {
    if (isConnected && _channel != null) {
      _channel!.sink.add(jsonEncode({'type': 'get_history'}));
    }
  }

  /// 명령 전송
  bool sendCommand(String command, {Map<String, dynamic>? data}) {
    if (!isConnected || _channel == null) return false;
    _channel!.sink.add(jsonEncode({
      'type': 'command',
      'command': command,
      ...?data,
    }));
    return true;
  }

  /// 연결 해제
  void disconnect() {
    _stopPing();
    _subscription?.cancel();
    _channel?.sink.close(1000, '사용자 연결 해제');
    _channel = null;
    isConnected = false;
    isConnecting = false;
    serverUrl = null;
    serverType = null;
    _reconnectAttempts = AppConstants.jetsonMaxReconnectAttempts;
  }

  /// 젯슨 자동 검색 (같은 WiFi 네트워크에서)
  Future<String?> discoverJetson({int port = 8765}) async {
    debugPrint('[Jetson] Starting auto-discovery on port $port...');
    _notifyListeners(const JetsonEvent(type: 'discovering'));

    // 일반적인 IP 대역 + 자주 쓰는 IP
    final ranges = ['192.168.0', '192.168.1', '10.0.0'];
    final commonIps = [1, 2, 3, 4, 5, 10, 11, 12, 20, 30, 40, 45, 50, 100, 101, 102, 103, 104, 105, 110, 200];

    for (final range in ranges) {
      // 동시에 여러 IP 시도
      final futures = commonIps.map((n) => _tryConnect('$range.$n', port));
      final results = await Future.wait(futures);

      for (final ip in results) {
        if (ip != null) {
          debugPrint('[Jetson] Found at: $ip');
          _notifyListeners(JetsonEvent(
            type: 'discovered',
            data: {'ip': ip, 'port': port},
          ));
          return ip;
        }
      }
    }

    debugPrint('[Jetson] Not found in network');
    _notifyListeners(const JetsonEvent(type: 'discovery_failed'));
    return null;
  }

  /// 특정 IP에 WebSocket 연결 시도 (타임아웃 2초)
  Future<String?> _tryConnect(String ip, int port) async {
    try {
      final uri = Uri.parse('ws://$ip:$port');
      final channel = WebSocketChannel.connect(uri);
      
      final completer = Completer<String?>();
      Timer? timeout;
      StreamSubscription? sub;

      timeout = Timer(const Duration(seconds: 2), () {
        if (!completer.isCompleted) {
          completer.complete(null);
          sub?.cancel();
          channel.sink.close();
        }
      });

      sub = channel.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String);
            // FocusGuard 서버는 연결 즉시 'initial' 메시지를 보냄
            if (json['type'] == 'initial' || json['type'] == 'health_data') {
              if (!completer.isCompleted) {
                timeout?.cancel();
                completer.complete(ip);
                sub?.cancel();
                channel.sink.close();
              }
            }
          } catch (_) {}
        },
        onError: (_) {
          if (!completer.isCompleted) {
            timeout?.cancel();
            completer.complete(null);
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            timeout?.cancel();
            completer.complete(null);
          }
        },
      );

      return completer.future;
    } catch (_) {
      return null;
    }
  }

  /// Ping 시작
  void _startPing() {
    _stopPing();
    _lastMessageTime = DateTime.now();

    _pingTimer = Timer.periodic(
      Duration(milliseconds: AppConstants.jetsonPingIntervalMs),
      (_) {
        if (isConnected && _channel != null) {
          final now = DateTime.now();
          if (_lastMessageTime == null ||
              now.difference(_lastMessageTime!).inSeconds > 30) {
            _channel!.sink.add(jsonEncode({'type': 'ping'}));
          }
        }
      },
    );
  }

  void _stopPing() {
    _pingTimer?.cancel();
    _pingTimer = null;
  }

  /// 연결 종료 핸들러
  void _handleClose(String reason) {
    isConnected = false;
    isConnecting = false;
    _stopPing();

    _notifyListeners(JetsonEvent(
      type: 'disconnected',
      data: {'reason': reason},
    ));

    // 자동 재연결
    if (serverUrl != null &&
        _reconnectAttempts < AppConstants.jetsonMaxReconnectAttempts) {
      _reconnectAttempts++;
      Future.delayed(
        Duration(milliseconds: AppConstants.jetsonReconnectDelayMs),
        () {
          if (!isConnected) _createConnection();
        },
      );
    }
  }

  /// 상태 조회
  Map<String, dynamic> getStatus() {
    return {
      'isConnected': isConnected,
      'isConnecting': isConnecting,
      'serverUrl': serverUrl,
      'serverType': serverType,
      'reconnectAttempts': _reconnectAttempts,
      'supportsFrameAnalysis': serverType == 'pose',
      'supportsConcentration': serverType == 'tof',
    };
  }

  // 유틸리티
  double _toDouble(dynamic v) =>
      (v is num) ? v.toDouble() : 0.0;

  int _toInt(dynamic v) =>
      (v is num) ? v.toInt() : 0;

  int? _toIntNullable(dynamic v) =>
      (v is num) ? v.toInt() : null;

  PostureSeverity _getSeverity(int score) {
    if (score >= 85) return PostureSeverity.excellent;
    if (score >= 70) return PostureSeverity.good;
    if (score >= 50) return PostureSeverity.warning;
    return PostureSeverity.critical;
  }

  PostureSeverity _parseSeverity(String? value) {
    switch (value) {
      case 'excellent': return PostureSeverity.excellent;
      case 'good': return PostureSeverity.good;
      case 'warning': return PostureSeverity.warning;
      case 'critical': return PostureSeverity.critical;
      default: return PostureSeverity.good;
    }
  }
}
