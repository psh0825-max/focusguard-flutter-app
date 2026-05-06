import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/posture.dart';
import '../models/session.dart';
import '../config/constants.dart';

/// AI 코치 서비스 (Gemini API)
/// 자세 코칭 조언, 세션 분석 리포트 생성
/// React: AICoachPanel.jsx + claude.js 참고
/// © 2026 LightOn Plus Lab

class CoachMessage {
  final String id;
  final String trigger; // posture_danger, focus_drop, session_end, daily_report, weekly_report
  final String message;
  final DateTime timestamp;

  CoachMessage({
    required this.id,
    required this.trigger,
    required this.message,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class AICoachService {
  static const String _apiKey = 'AIzaSyB55FB0QaVdC_t-LeQ7_WLFoCtC8ewU15o';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/${AppConstants.geminiModel}:generateContent';

  final List<CoachMessage> _messages = [];
  final StreamController<List<CoachMessage>> _messageController =
      StreamController<List<CoachMessage>>.broadcast();

  /// 코칭 메시지 스트림
  Stream<List<CoachMessage>> get messageStream => _messageController.stream;

  /// 현재 메시지 목록
  List<CoachMessage> get messages => List.unmodifiable(_messages);

  /// 자세 위험 시 실시간 코칭 조언 요청
  Future<String?> getPostureAdvice(PostureData posture) async {
    final issues = posture.issues;
    if (issues.isEmpty && posture.postureScore >= 80) return null;

    final issueDesc = issues.map((i) {
      switch (i) {
        case 'turtle_neck':
          return '거북목 (목이 앞으로 나옴)';
        case 'shoulder_imbalance':
          return '어깨 불균형';
        case 'spine_misalignment':
          return '척추 틀어짐';
        case 'body_rotated':
          return '몸 회전';
        default:
          return i;
      }
    }).join(', ');

    final prompt = '''당신은 자세 교정 전문 AI 코치입니다.
학생의 현재 자세 상태:
- 자세 점수: ${posture.postureScore}/100
- 문제: $issueDesc
- 목 각도: ${posture.neckAngle.toStringAsFixed(1)}°
- 목 전방: ${posture.neckForward.toStringAsFixed(1)}cm
- 어깨 기울기: ${posture.shoulderTilt.toStringAsFixed(1)}°

한국어로 짧고 따뜻한 교정 조언을 2~3문장으로 해주세요.
예시: "목이 앞으로 나왔어요. 턱을 당기고 귀가 어깨 위에 오도록 해보세요 😊"
JSON 없이 텍스트만 반환하세요.''';

    final response = await _callGemini(prompt);
    if (response != null) {
      _addMessage(CoachMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: 'posture_danger',
        message: response,
      ));
    }
    return response;
  }

  /// 집중도 저하 시 조언
  Future<String?> getFocusAdvice(int focusLevel) async {
    if (focusLevel >= 70) return null;

    final prompt = '''당신은 학습 집중 코치입니다.
학생의 현재 집중도: $focusLevel/100 (저하 상태)

집중력을 회복할 수 있는 짧고 실용적인 조언을 2문장으로 해주세요.
한국어로 따뜻하게 작성하세요. JSON 없이 텍스트만.''';

    final response = await _callGemini(prompt);
    if (response != null) {
      _addMessage(CoachMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: 'focus_drop',
        message: response,
      ));
    }
    return response;
  }

  /// 세션 종료 후 분석 리포트
  Future<String?> getSessionReport(SessionRecord session) async {
    final prompt = '''당신은 자세/집중 분석 전문가입니다.
세션 결과를 분석해주세요:

- 세션 시간: ${session.durationMinutes}분
- 평균 자세 점수: ${session.averagePostureScore}/100
- 평균 집중도: ${session.averageFocusScore}/100
- 좋은 자세 비율: ${session.goodPosturePercent}%
- 경고 자세 비율: ${session.warningPosturePercent}%
- 나쁜 자세 비율: ${session.badPosturePercent}%
- 알림 횟수: ${session.alertCount}회
- 이석 시간: ${session.awaySeconds}초 (${session.awayCount}회)

세션 요약과 개선 팁을 한국어로 4~5문장으로 작성하세요.
격려와 구체적 개선 방안을 포함해주세요. JSON 없이 텍스트만.''';

    final response = await _callGemini(prompt);
    if (response != null) {
      _addMessage(CoachMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: 'session_end',
        message: response,
      ));
    }
    return response;
  }

  /// 일일 리포트
  Future<String?> getDailyReport(List<SessionRecord> sessions) async {
    if (sessions.isEmpty) return null;

    final totalMin =
        sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final avgPosture =
        sessions.fold<int>(0, (sum, s) => sum + s.averagePostureScore) ~/
            sessions.length;
    final avgFocus =
        sessions.fold<int>(0, (sum, s) => sum + s.averageFocusScore) ~/
            sessions.length;

    final prompt = '''당신은 학습 집중도 전문 코치입니다.
오늘 학생의 데이터를 분석해주세요:

- 총 세션: ${sessions.length}회
- 총 집중 시간: $totalMin분
- 평균 자세 점수: $avgPosture/100
- 평균 집중도: $avgFocus/100

일일 리포트를 한국어로 작성하세요:
1. 오늘의 성과 요약 (1문장)
2. 잘한 점 (1문장)  
3. 개선할 점 (1문장)
4. 내일을 위한 팁 (1문장)
JSON 없이 텍스트만.''';

    final response = await _callGemini(prompt);
    if (response != null) {
      _addMessage(CoachMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        trigger: 'daily_report',
        message: response,
      ));
    }
    return response;
  }

  /// AI 인사이트 생성 (세션 데이터 기반)
  Future<List<Map<String, String>>?> getAIInsights(
      List<SessionRecord> sessions) async {
    if (sessions.isEmpty) return null;

    final totalMin =
        sessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final avgPosture =
        sessions.fold<int>(0, (sum, s) => sum + s.averagePostureScore) ~/
            sessions.length;
    final avgFocus =
        sessions.fold<int>(0, (sum, s) => sum + s.averageFocusScore) ~/
            sessions.length;

    final prompt = '''당신은 학습 집중도 전문 코치입니다.
최근 세션 데이터:
- 총 세션: ${sessions.length}회
- 총 시간: $totalMin분
- 평균 자세: $avgPosture/100
- 평균 집중도: $avgFocus/100

정확히 3개의 개인화된 인사이트를 JSON 배열로 반환하세요:
[
  {"icon": "이모지", "title": "짧은 제목", "desc": "설명 50자 이내", "color": "#hex"}
]
긍정 1개, 개선 1개, 팁 1개. 한국어로.
JSON 배열만 반환하세요.''';

    final response = await _callGemini(prompt);
    if (response == null) return null;

    try {
      final match = RegExp(r'\[[\s\S]*\]').firstMatch(response);
      if (match == null) return null;

      final list = jsonDecode(match.group(0)!) as List;
      return list
          .map((e) => Map<String, String>.from(
              (e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
          .toList();
    } catch (e) {
      debugPrint('[AICoach] 인사이트 파싱 실패: $e');
      return null;
    }
  }

  /// 메시지 제거
  void dismissMessage(String id) {
    _messages.removeWhere((m) => m.id == id);
    _messageController.add(_messages);
  }

  /// 전체 메시지 삭제
  void clearMessages() {
    _messages.clear();
    _messageController.add(_messages);
  }

  /// Gemini API 호출
  Future<String?> _callGemini(String prompt) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.7,
                'maxOutputTokens': 512,
              },
            }),
          )
          .timeout(Duration(seconds: AppConstants.apiTimeoutSec));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]
            ?['text'] as String?;
        return text?.trim();
      } else {
        debugPrint('[AICoach] API 오류: ${response.statusCode} ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[AICoach] 요청 실패: $e');
      return null;
    }
  }

  void _addMessage(CoachMessage message) {
    _messages.insert(0, message);
    // 최대 50개 유지
    if (_messages.length > 50) {
      _messages.removeRange(50, _messages.length);
    }
    _messageController.add(_messages);
  }

  void dispose() {
    _messageController.close();
  }
}
