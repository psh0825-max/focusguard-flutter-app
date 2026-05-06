import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/posture.dart';
import '../config/constants.dart';

/// Jetson TOF 카메라 자세 분석 서비스
/// Jetson 서버에서 WebSocket으로 자세 데이터 수신
/// © 2026 LightOn Plus Lab

class PoseService {
  WebSocketChannel? _channel;
  bool _isConnected = false;
  String? _serverUrl;
  StreamSubscription? _subscription;
  
  final StreamController<PostureData> _postureController = 
      StreamController<PostureData>.broadcast();
  
  /// 자세 데이터 스트림
  Stream<PostureData> get postureStream => _postureController.stream;
  
  /// 연결 상태
  bool get isConnected => _isConnected;

  /// Jetson 서버에 연결
  Future<bool> connect(String serverIp, {int port = 8765}) async {
    try {
      _serverUrl = 'ws://$serverIp:$port';
      debugPrint('[PoseService] Connecting to $_serverUrl');
      
      _channel = WebSocketChannel.connect(Uri.parse(_serverUrl!));
      
      _subscription = _channel!.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String) as Map<String, dynamic>;
            final posture = _parsePostureData(json);
            if (posture != null) {
              _postureController.add(posture);
            }
          } catch (e) {
            debugPrint('[PoseService] Parse error: $e');
          }
        },
        onError: (error) {
          debugPrint('[PoseService] WebSocket error: $error');
          _isConnected = false;
        },
        onDone: () {
          debugPrint('[PoseService] WebSocket closed');
          _isConnected = false;
        },
      );
      
      _isConnected = true;
      debugPrint('[PoseService] Connected to $_serverUrl');
      return true;
    } catch (e) {
      debugPrint('[PoseService] Connection failed: $e');
      _isConnected = false;
      return false;
    }
  }

  /// Jetson에서 받은 JSON → PostureData 변환
  PostureData? _parsePostureData(Map<String, dynamic> json) {
    try {
      // Jetson 서버 응답 형식:
      // {
      //   "type": "pose_data",
      //   "posture": "good" | "warning" | "bad",
      //   "score": 85,
      //   "neck_angle": 12.5,
      //   "neck_forward": 8.3,
      //   "shoulder_tilt": 2.1,
      //   "body_rotation": 3.5,
      //   "spine_angle": 5.2,
      //   "issues": ["turtle_neck"],
      //   "timestamp": 1234567890
      // }
      
      final type = json['type'] as String?;
      if (type != 'pose_data' && type != 'posture') return null;
      
      final score = (json['score'] as num?)?.toInt() ?? 
                     (json['overallScore'] as num?)?.toInt() ?? 50;
      final neckAngle = (json['neck_angle'] as num?)?.toDouble() ?? 
                        (json['neckAngle'] as num?)?.toDouble() ?? 0;
      final neckForward = (json['neck_forward'] as num?)?.toDouble() ?? 
                          (json['neckForward'] as num?)?.toDouble() ?? 0;
      final shoulderTilt = (json['shoulder_tilt'] as num?)?.toDouble() ?? 
                           (json['shoulderTilt'] as num?)?.toDouble() ?? 0;
      final bodyRotation = (json['body_rotation'] as num?)?.toDouble() ?? 
                           (json['bodyRotation'] as num?)?.toDouble() ?? 0;
      
      final issuesList = json['issues'] as List<dynamic>?;
      final issues = issuesList?.map((e) => e.toString()).toList() ?? [];
      
      // LED 상태 + 이석 감지 + 집중도 (확장 데이터)
      final ledColor = json['led_color'] as String? ?? json['ledColor'] as String?;
      final isAway = json['is_away'] as bool? ?? json['isAway'] as bool? ?? false;
      final focusLevel = (json['focus_level'] as num?)?.toInt() ?? 
                         (json['focusLevel'] as num?)?.toInt();
      
      return PostureData(
        postureScore: score,
        neckAngle: neckAngle,
        neckForward: neckForward,
        shoulderTilt: shoulderTilt,
        bodyRotation: bodyRotation,
        isGoodPosture: score >= AppConstants.postureGoodThreshold,
        issues: issues,
        severity: _getSeverity(score),
        overallScore: score,
        source: 'jetson',
        timestamp: DateTime.now(),
        ledColor: ledColor,
        isAway: isAway,
        focusLevel: focusLevel,
      );
    } catch (e) {
      debugPrint('[PoseService] Parse posture error: $e');
      return null;
    }
  }
  
  /// 점수 → 심각도
  PostureSeverity _getSeverity(int score) {
    if (score >= 85) return PostureSeverity.excellent;
    if (score >= 70) return PostureSeverity.good;
    if (score >= 50) return PostureSeverity.warning;
    return PostureSeverity.critical;
  }

  /// Jetson에 명령 전송
  void sendCommand(String command, [Map<String, dynamic>? params]) {
    if (!_isConnected || _channel == null) return;
    
    final msg = jsonEncode({
      'type': 'command',
      'command': command,
      if (params != null) ...params,
    });
    
    try {
      _channel!.sink.add(msg);
      debugPrint('[PoseService] Sent: $command');
    } catch (e) {
      debugPrint('[PoseService] Send error: $e');
    }
  }

  /// 분석 시작 요청
  void startAnalysis() => sendCommand('start');
  
  /// 분석 중지 요청
  void stopAnalysis() => sendCommand('stop');
  
  /// LED 상태 변경
  void setLedStatus(String color) => sendCommand('led', {'color': color});

  /// 연결 해제
  Future<void> disconnect() async {
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    _isConnected = false;
    debugPrint('[PoseService] Disconnected');
  }

  /// 리소스 해제
  Future<void> dispose() async {
    await disconnect();
    _postureController.close();
  }
}
