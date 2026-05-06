import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/session.dart';
import '../models/posture.dart';

/// 세션 관리 상태
class SessionState {
  final SessionRecord? activeSession;
  final List<SessionRecord> todaySessions;
  final List<SessionRecord> weekSessions;
  final bool isLoading;
  final String? errorMessage;

  const SessionState({
    this.activeSession,
    this.todaySessions = const [],
    this.weekSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  SessionState copyWith({
    SessionRecord? activeSession,
    bool clearActiveSession = false,
    List<SessionRecord>? todaySessions,
    List<SessionRecord>? weekSessions,
    bool? isLoading,
    String? errorMessage,
  }) {
    return SessionState(
      activeSession: clearActiveSession ? null : (activeSession ?? this.activeSession),
      todaySessions: todaySessions ?? this.todaySessions,
      weekSessions: weekSessions ?? this.weekSessions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  bool get hasActiveSession => activeSession != null;

  /// 오늘 총 시간 (분)
  int get todayTotalMinutes {
    return todaySessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }

  /// 오늘 세션 수
  int get todaySessionCount => todaySessions.length;

  /// 오늘 평균 자세 점수
  int get todayAveragePosture {
    if (todaySessions.isEmpty) return 0;
    return todaySessions.fold<int>(0, (sum, s) => sum + s.averagePostureScore) ~/
        todaySessions.length;
  }

  /// 이번 주 총 시간 (분)
  int get weekTotalMinutes {
    return weekSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
  }
}

class SessionNotifier extends StateNotifier<SessionState> {
  SessionNotifier() : super(const SessionState()) {
    _loadSessions();
  }

  final _uuid = const Uuid();

  // 세션 중 자세 데이터 수집용
  final List<int> _postureScores = [];
  final List<int> _focusScores = [];
  int _goodCount = 0;
  int _warningCount = 0;
  int _badCount = 0;
  int _alertCount = 0;

  Future<void> _loadSessions() async {
    state = state.copyWith(isLoading: true);
    try {
      // TODO: Firebase/로컬 스토리지에서 세션 로드
      state = state.copyWith(
        todaySessions: [],
        weekSessions: [],
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: '세션 로드 실패: $e',
      );
    }
  }

  /// 세션 시작
  void startSession({String userId = 'guest', String source = 'local'}) {
    if (state.hasActiveSession) return;

    _postureScores.clear();
    _focusScores.clear();
    _goodCount = 0;
    _warningCount = 0;
    _badCount = 0;
    _alertCount = 0;

    final session = SessionRecord(
      id: _uuid.v4(),
      userId: userId,
      startTime: DateTime.now(),
      source: source,
    );

    state = state.copyWith(activeSession: session);
  }

  /// 세션 종료
  SessionRecord? endSession() {
    if (!state.hasActiveSession) return null;

    final now = DateTime.now();
    final duration = now.difference(state.activeSession!.startTime);

    final total = _goodCount + _warningCount + _badCount;
    final avgPosture = _postureScores.isEmpty
        ? 0
        : _postureScores.reduce((a, b) => a + b) ~/ _postureScores.length;
    final avgFocus = _focusScores.isEmpty
        ? 0
        : _focusScores.reduce((a, b) => a + b) ~/ _focusScores.length;

    final completedSession = state.activeSession!.copyWith(
      endTime: now,
      durationMinutes: duration.inMinutes,
      averagePostureScore: avgPosture,
      averageFocusScore: avgFocus,
      goodPosturePercent: total > 0 ? (_goodCount * 100 ~/ total) : 0,
      warningPosturePercent: total > 0 ? (_warningCount * 100 ~/ total) : 0,
      badPosturePercent: total > 0 ? (_badCount * 100 ~/ total) : 0,
      alertCount: _alertCount,
    );

    // 오늘 세션에 추가
    final todaySessions = [...state.todaySessions, completedSession];
    final weekSessions = [...state.weekSessions, completedSession];

    state = state.copyWith(
      clearActiveSession: true,
      todaySessions: todaySessions,
      weekSessions: weekSessions,
    );

    // TODO: Firebase/로컬 스토리지에 저장
    _saveSession(completedSession);

    return completedSession;
  }

  /// 자세 데이터 기록 (분석 중 호출)
  void recordPosture(PostureData data) {
    if (!state.hasActiveSession) return;

    _postureScores.add(data.postureScore);
    if (data.concentrationScore != null) {
      _focusScores.add(data.concentrationScore!);
    }

    switch (data.status) {
      case PostureStatus.good:
        _goodCount++;
        break;
      case PostureStatus.warning:
        _warningCount++;
        break;
      case PostureStatus.bad:
        _badCount++;
        break;
      case PostureStatus.unknown:
        break;
    }
  }

  /// 알림 카운트 증가
  void incrementAlertCount() {
    _alertCount++;
  }

  Future<void> _saveSession(SessionRecord session) async {
    // TODO: Firestore 저장 + 오프라인 큐
  }

  /// 세션 새로고침
  Future<void> refresh() async {
    await _loadSessions();
  }
}

final sessionProvider =
    StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  return SessionNotifier();
});
