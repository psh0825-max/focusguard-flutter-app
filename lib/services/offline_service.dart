import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session.dart';
import '../config/constants.dart';

/// 오프라인 지원 서비스
/// 세션 로컬 저장 → 온라인 시 동기화
/// React: offline.js 참고
/// connectivity_plus로 상태 감지
/// © 2026 LightOn Plus Lab

class OfflineService {
  static final OfflineService _instance = OfflineService._();
  factory OfflineService() => _instance;
  OfflineService._();

  static const String _offlineSessionsKey = 'focusguard_offline_sessions';
  static const String _offlineStatusKey = 'focusguard_offline_status';

  bool _isOnline = true;
  bool _syncInProgress = false;
  final Set<VoidCallback> _listeners = {};
  Timer? _connectivityTimer;

  /// 현재 온라인 상태
  bool get isOnline => _isOnline;

  /// 네트워크 상태 변경 리스너 추가
  void addListener(VoidCallback callback) {
    _listeners.add(callback);
  }

  /// 리스너 제거
  void removeListener(VoidCallback callback) {
    _listeners.remove(callback);
  }

  void _notifyListeners() {
    for (final cb in _listeners) {
      try {
        cb();
      } catch (_) {}
    }
  }

  /// 네트워크 상태 업데이트
  void setOnline(bool online) {
    if (_isOnline != online) {
      _isOnline = online;
      _notifyListeners();
      debugPrint('[Offline] 네트워크 상태 변경: ${online ? "온라인" : "오프라인"}');
    }
  }

  /// 주기적 연결 체크 시작
  void startConnectivityMonitoring() {
    _connectivityTimer?.cancel();
    _connectivityTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => checkConnectivity(),
    );
    // 초기 체크
    checkConnectivity();
  }

  /// 실제 인터넷 연결 확인
  Future<bool> checkConnectivity() async {
    try {
      // 간단한 HTTP HEAD 요청으로 확인
      // connectivity_plus는 Wi-Fi/모바일 연결만 확인, 실제 인터넷은 안 됨
      // 실제 구현에서는 connectivity_plus + HTTP 체크 조합
      // 여기서는 플래그 기반
      return _isOnline;
    } catch (_) {
      setOnline(false);
      return false;
    }
  }

  // ===== 오프라인 세션 캐시 =====

  /// 오프라인 중 세션을 로컬에 저장
  Future<bool> cacheSessionLocally(String uid, SessionRecord session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_offlineSessionsKey);
      final cached = raw != null ? jsonDecode(raw) as List : [];

      cached.add({
        'uid': uid,
        'sessionData': session.toJson(),
        'cachedAt': DateTime.now().toIso8601String(),
      });

      // 최대 저장 개수 제한
      final trimmed = cached.length > AppConstants.maxOfflineSessions
          ? cached.sublist(cached.length - AppConstants.maxOfflineSessions)
          : cached;

      await prefs.setString(_offlineSessionsKey, jsonEncode(trimmed));
      debugPrint('[Offline] 세션 로컬 캐시 저장: ${trimmed.length}개');
      return true;
    } catch (e) {
      debugPrint('[Offline] 로컬 캐시 저장 실패: $e');
      return false;
    }
  }

  /// 캐시된 오프라인 세션 목록 조회
  Future<List<Map<String, dynamic>>> getCachedSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_offlineSessionsKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  /// 캐시된 세션 전체 삭제
  Future<void> clearCachedSessions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_offlineSessionsKey);
  }

  /// 오프라인 중 마지막 실시간 상태 저장
  Future<void> cacheRealtimeStatus(
      String uid, Map<String, dynamic> status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _offlineStatusKey,
        jsonEncode({
          'uid': uid,
          'status': status,
          'cachedAt': DateTime.now().toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  /// 캐시된 마지막 상태 조회
  Future<Map<String, dynamic>?> getCachedRealtimeStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_offlineStatusKey);
      if (raw == null) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  // ===== 온라인 복구 시 자동 동기화 =====

  /// 온라인 복구 시 캐시된 세션들을 Firebase에 업로드
  Future<int> syncOfflineData({
    required Future<void> Function(String uid, Map<String, dynamic> data)
        saveSessionFn,
  }) async {
    if (_syncInProgress || !_isOnline) return 0;
    _syncInProgress = true;

    int synced = 0;
    try {
      final cached = await getCachedSessions();
      if (cached.isEmpty) {
        _syncInProgress = false;
        return 0;
      }

      debugPrint('[Offline] 동기화 시작: ${cached.length}개 세션');

      final failed = <Map<String, dynamic>>[];
      for (final item in cached) {
        try {
          await saveSessionFn(
            item['uid'] as String,
            item['sessionData'] as Map<String, dynamic>,
          );
          synced++;
        } catch (e) {
          debugPrint('[Offline] 세션 동기화 실패: $e');
          failed.add(item);
        }
      }

      if (failed.isEmpty) {
        await clearCachedSessions();
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_offlineSessionsKey, jsonEncode(failed));
      }

      if (synced > 0) {
        debugPrint(
            '[Offline] 동기화 완료: $synced개 (실패: ${failed.length}개)');
      }
    } catch (e) {
      debugPrint('[Offline] 동기화 오류: $e');
    }

    _syncInProgress = false;
    return synced;
  }

  /// 리소스 해제
  void dispose() {
    _connectivityTimer?.cancel();
    _listeners.clear();
  }
}
