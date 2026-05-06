import 'dart:async';
import 'package:flutter/foundation.dart';

/// TTS 음성 안내 서비스
/// flutter_tts 사용
/// "목을 바로 세워주세요", "자세가 좋아요!" 음성 알림
/// React: tts.js 참고
/// © 2026 LightOn Plus Lab

/// TTS 서비스 (flutter_tts 래퍼)
/// flutter_tts가 pubspec에 추가되면 실제 구현 활성화
class TtsService {
  static final TtsService _instance = TtsService._();
  factory TtsService() => _instance;
  TtsService._();

  bool _isInitialized = false;
  bool _isEnabled = true;
  double _rate = 0.5;    // 0.0 ~ 1.0
  double _pitch = 1.05;  // 0.5 ~ 2.0
  double _volume = 1.0;  // 0.0 ~ 1.0

  // TODO: flutter_tts 활성화 시 사용
  // FlutterTts? _flutterTts;

  bool get isEnabled => _isEnabled;
  set isEnabled(bool value) => _isEnabled = value;

  /// TTS 초기화
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // TODO: flutter_tts 패키지 추가 후 활성화
      // _flutterTts = FlutterTts();
      // await _flutterTts!.setLanguage('ko-KR');
      // await _flutterTts!.setSpeechRate(_rate);
      // await _flutterTts!.setPitch(_pitch);
      // await _flutterTts!.setVolume(_volume);
      //
      // // iOS 설정
      // await _flutterTts!.setIosAudioCategory(
      //   IosTextToSpeechAudioCategory.ambient,
      // );
      //
      // debugPrint('[TTS] 초기화 완료 (ko-KR)');

      _isInitialized = true;
      debugPrint('[TTS] 초기화 완료 (대기 모드 - flutter_tts 추가 필요)');
    } catch (e) {
      debugPrint('[TTS] 초기화 실패: $e');
    }
  }

  /// 텍스트 음성 출력
  Future<void> speak(String text) async {
    if (!_isEnabled || !_isInitialized) return;

    try {
      debugPrint('[TTS] 말하기: $text');
      // TODO: flutter_tts 활성화
      // await _flutterTts?.stop();
      // await _flutterTts?.speak(text);
    } catch (e) {
      debugPrint('[TTS] 말하기 실패: $e');
    }
  }

  /// 음성 정지
  Future<void> stop() async {
    try {
      // await _flutterTts?.stop();
    } catch (_) {}
  }

  /// 자세 경고 음성
  Future<void> speakPostureWarning(String issue) async {
    final message = _getPostureMessage(issue);
    await speak(message);
  }

  /// 자세 칭찬 음성
  Future<void> speakPosturePraise() async {
    await speak('자세가 좋아요! 이 자세를 유지해주세요.');
  }

  /// 집중도 경고 음성
  Future<void> speakFocusWarning() async {
    await speak('집중력이 떨어지고 있어요. 잠깐 스트레칭을 해볼까요?');
  }

  /// 이석 감지 음성
  Future<void> speakAwayDetected() async {
    await speak('자리를 비운 것 같아요. 돌아오면 다시 시작할게요.');
  }

  /// 세션 시작 음성
  Future<void> speakSessionStart() async {
    await speak('세션이 시작되었습니다. 바른 자세로 앉아주세요.');
  }

  /// 세션 종료 음성
  Future<void> speakSessionEnd(int durationMinutes, int avgScore) async {
    await speak('$durationMinutes분 동안 수고하셨어요. 평균 자세 점수는 $avgScore점입니다.');
  }

  /// 여러 문장 순서대로 읽기
  Future<void> speakSequence(List<String> lines,
      {Duration delay = const Duration(milliseconds: 400)}) async {
    for (final line in lines) {
      await speak(line);
      await Future.delayed(delay);
    }
  }

  /// 자세 이슈 → 안내 메시지 매핑
  String _getPostureMessage(String issue) {
    switch (issue) {
      case 'turtle_neck':
        return '목이 앞으로 나왔어요. 턱을 당기고 목을 바로 세워주세요.';
      case 'shoulder_imbalance':
        return '어깨가 한쪽으로 기울었어요. 양쪽 어깨를 수평으로 맞춰주세요.';
      case 'spine_misalignment':
        return '척추가 틀어졌어요. 등을 곧게 펴고 앉아주세요.';
      case 'body_rotated':
        return '몸이 돌아가 있어요. 화면을 정면으로 바라봐주세요.';
      case 'leaning_forward':
        return '상체가 앞으로 숙여졌어요. 허리를 의자 등받이에 기대주세요.';
      case 'head_tilt':
        return '머리가 기울어졌어요. 머리를 바로 세워주세요.';
      default:
        return '자세를 바르게 해주세요.';
    }
  }

  /// 음성 속도 설정
  Future<void> setRate(double rate) async {
    _rate = rate;
    // await _flutterTts?.setSpeechRate(rate);
  }

  /// 음성 높낮이 설정
  Future<void> setPitch(double pitch) async {
    _pitch = pitch;
    // await _flutterTts?.setPitch(pitch);
  }

  /// 음성 볼륨 설정
  Future<void> setVolume(double volume) async {
    _volume = volume;
    // await _flutterTts?.setVolume(volume);
  }

  /// 리소스 해제
  void dispose() {
    // _flutterTts?.stop();
  }
}
