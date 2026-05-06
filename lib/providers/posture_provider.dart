import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/posture.dart';
import '../config/constants.dart';

/// 자세 분석 상태
class PostureState {
  final PostureData? currentPosture;
  final bool isAnalyzing;
  final bool isCameraReady;
  final String analysisSource; // 'local', 'jetson'
  final List<PostureData> recentHistory; // 최근 N개 데이터
  final int goodCount;
  final int warningCount;
  final int badCount;
  final DateTime? lastAlertTime;
  final String? errorMessage;

  const PostureState({
    this.currentPosture,
    this.isAnalyzing = false,
    this.isCameraReady = false,
    this.analysisSource = 'local',
    this.recentHistory = const [],
    this.goodCount = 0,
    this.warningCount = 0,
    this.badCount = 0,
    this.lastAlertTime,
    this.errorMessage,
  });

  PostureState copyWith({
    PostureData? currentPosture,
    bool? isAnalyzing,
    bool? isCameraReady,
    String? analysisSource,
    List<PostureData>? recentHistory,
    int? goodCount,
    int? warningCount,
    int? badCount,
    DateTime? lastAlertTime,
    String? errorMessage,
  }) {
    return PostureState(
      currentPosture: currentPosture ?? this.currentPosture,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      isCameraReady: isCameraReady ?? this.isCameraReady,
      analysisSource: analysisSource ?? this.analysisSource,
      recentHistory: recentHistory ?? this.recentHistory,
      goodCount: goodCount ?? this.goodCount,
      warningCount: warningCount ?? this.warningCount,
      badCount: badCount ?? this.badCount,
      lastAlertTime: lastAlertTime ?? this.lastAlertTime,
      errorMessage: errorMessage,
    );
  }

  /// 현재 자세 상태
  PostureStatus get currentStatus {
    return currentPosture?.status ?? PostureStatus.unknown;
  }

  /// 좋은 자세 비율 (%)
  int get goodPercent {
    final total = goodCount + warningCount + badCount;
    if (total == 0) return 0;
    return ((goodCount / total) * 100).round();
  }

  /// 평균 자세 점수
  int get averageScore {
    if (recentHistory.isEmpty) return 0;
    return recentHistory.fold<int>(0, (sum, p) => sum + p.postureScore) ~/
        recentHistory.length;
  }
}

class PostureNotifier extends StateNotifier<PostureState> {
  PostureNotifier() : super(const PostureState());

  Timer? _analysisTimer;

  /// 카메라 준비 완료
  void setCameraReady(bool ready) {
    state = state.copyWith(isCameraReady: ready);
  }

  /// 분석 시작
  void startAnalysis() {
    state = state.copyWith(isAnalyzing: true, errorMessage: null);
  }

  /// 분석 중지
  void stopAnalysis() {
    _analysisTimer?.cancel();
    state = state.copyWith(isAnalyzing: false);
  }

  /// 자세 데이터 업데이트 (ML Kit 또는 Jetson에서 호출)
  void updatePosture(PostureData data) {
    // 히스토리 업데이트 (최대 100개)
    final history = [...state.recentHistory, data];
    if (history.length > 100) {
      history.removeRange(0, history.length - 100);
    }

    // 카운터 업데이트
    int good = state.goodCount;
    int warning = state.warningCount;
    int bad = state.badCount;

    switch (data.status) {
      case PostureStatus.good:
        good++;
        break;
      case PostureStatus.warning:
        warning++;
        break;
      case PostureStatus.bad:
        bad++;
        break;
      case PostureStatus.unknown:
        break;
    }

    // 알림 필요 여부 체크
    DateTime? alertTime = state.lastAlertTime;
    if (data.status == PostureStatus.bad) {
      final now = DateTime.now();
      if (alertTime == null ||
          now.difference(alertTime).inSeconds >=
              AppConstants.alertCooldownSec) {
        alertTime = now;
        // TODO: 알림 발생 (진동 + 소리)
      }
    }

    state = state.copyWith(
      currentPosture: data,
      recentHistory: history,
      goodCount: good,
      warningCount: warning,
      badCount: bad,
      lastAlertTime: alertTime,
      analysisSource: data.source,
    );
  }

  /// 분석 소스 변경 (로컬 ↔ Jetson)
  void setSource(String source) {
    state = state.copyWith(analysisSource: source);
  }

  /// 카운터 리셋
  void resetCounters() {
    state = state.copyWith(
      goodCount: 0,
      warningCount: 0,
      badCount: 0,
      recentHistory: [],
    );
  }

  /// 에러 설정
  void setError(String message) {
    state = state.copyWith(errorMessage: message);
  }

  @override
  void dispose() {
    _analysisTimer?.cancel();
    super.dispose();
  }
}

final postureProvider =
    StateNotifierProvider<PostureNotifier, PostureState>((ref) {
  return PostureNotifier();
});
