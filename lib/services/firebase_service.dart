import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session.dart';
import '../models/user_profile.dart';

/// Firebase + 오프라인 스토리지 서비스
/// Firebase 연동 전에는 SharedPreferences로 로컬 저장
/// © 2026 LightOn Plus Lab

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._();
  factory FirebaseService() => _instance;
  FirebaseService._();

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ===== 세션 저장/조회 =====

  /// 세션 저장 (로컬 + Firebase)
  Future<void> saveSession(SessionRecord session) async {
    await _prefs?.setString(
      'session_${session.id}',
      jsonEncode(session.toJson()),
    );

    // 세션 ID 목록에 추가
    final ids = _prefs?.getStringList('session_ids') ?? [];
    if (!ids.contains(session.id)) {
      ids.add(session.id);
      await _prefs?.setStringList('session_ids', ids);
    }

    // TODO: Firestore에 저장
    // await FirebaseFirestore.instance
    //     .collection('sessions')
    //     .doc(session.id)
    //     .set(session.toJson());
  }

  /// 오늘 세션 목록 조회
  Future<List<SessionRecord>> getTodaySessions(String userId) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return _getSessionsAfter(userId, todayStart);
  }

  /// 이번 주 세션 목록 조회
  Future<List<SessionRecord>> getWeekSessions(String userId) async {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekStartDate = DateTime(weekStart.year, weekStart.month, weekStart.day);
    return _getSessionsAfter(userId, weekStartDate);
  }

  /// 특정 날짜 이후 세션 조회
  Future<List<SessionRecord>> _getSessionsAfter(String userId, DateTime after) async {
    final ids = _prefs?.getStringList('session_ids') ?? [];
    final sessions = <SessionRecord>[];

    for (final id in ids) {
      final json = _prefs?.getString('session_$id');
      if (json != null) {
        try {
          final session = SessionRecord.fromJson(jsonDecode(json));
          if (session.userId == userId && session.startTime.isAfter(after)) {
            sessions.add(session);
          }
        } catch (_) {}
      }
    }

    sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
    return sessions;
  }

  /// 일별 통계 조회
  Future<List<DailyStats>> getDailyStats(String userId, int days) async {
    final now = DateTime.now();
    final stats = <DailyStats>[];

    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: i));
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      final ids = _prefs?.getStringList('session_ids') ?? [];
      final daySessions = <SessionRecord>[];

      for (final id in ids) {
        final json = _prefs?.getString('session_$id');
        if (json != null) {
          try {
            final session = SessionRecord.fromJson(jsonDecode(json));
            if (session.userId == userId &&
                session.startTime.isAfter(dayStart) &&
                session.startTime.isBefore(dayEnd)) {
              daySessions.add(session);
            }
          } catch (_) {}
        }
      }

      stats.add(DailyStats.fromSessions(dayStart, daySessions));
    }

    return stats;
  }

  // ===== 사용자 프로필 =====

  /// 프로필 저장
  Future<void> saveProfile(UserProfile profile) async {
    await _prefs?.setString('user_profile', jsonEncode(profile.toJson()));
    // TODO: Firestore 저장
  }

  /// 프로필 로드
  Future<UserProfile?> loadProfile() async {
    final json = _prefs?.getString('user_profile');
    if (json != null) {
      return UserProfile.fromJson(jsonDecode(json));
    }
    return null;
  }

  // ===== 랭킹 =====

  /// 랭킹 조회 (Firestore)
  Future<List<Map<String, dynamic>>> getRanking({int limit = 50}) async {
    // TODO: Firestore에서 랭킹 조회
    // return FirebaseFirestore.instance
    //     .collection('users')
    //     .orderBy('rankPoints', descending: true)
    //     .limit(limit)
    //     .get()
    //     .then((snap) => snap.docs.map((d) => d.data()).toList());
    return [];
  }

  // ===== 가족 연동 =====

  /// 보호자 연결
  Future<bool> linkGuardian(String studentUid, String guardianUid) async {
    // TODO: Firestore 업데이트
    return true;
  }

  /// 학생 세션 조회 (보호자용)
  Future<List<SessionRecord>> getStudentSessions(String studentUid, {int days = 7}) async {
    return _getSessionsAfter(
      studentUid,
      DateTime.now().subtract(Duration(days: days)),
    );
  }

  // ===== Jetson 설정 =====

  /// 젯슨 설정 저장
  Future<void> saveJetsonSettings(Map<String, dynamic> settings) async {
    await _prefs?.setString('jetson_settings', jsonEncode(settings));
  }

  /// 젯슨 설정 로드
  Future<Map<String, dynamic>?> loadJetsonSettings() async {
    final json = _prefs?.getString('jetson_settings');
    if (json != null) return jsonDecode(json);
    return null;
  }

  // ===== 오프라인 큐 =====

  /// 오프라인 데이터 동기화
  Future<void> syncOfflineData() async {
    // TODO: 오프라인에서 저장된 세션을 Firebase에 동기화
    final unsyncedIds = _prefs?.getStringList('unsynced_session_ids') ?? [];
    for (final id in unsyncedIds) {
      final json = _prefs?.getString('session_$id');
      if (json != null) {
        // Firestore 업로드 시도
        // 성공하면 unsynced 목록에서 제거
      }
    }
  }

  // ===== 설정 =====

  Future<void> setSetting(String key, dynamic value) async {
    if (value is String) {
      await _prefs?.setString(key, value);
    } else if (value is bool) {
      await _prefs?.setBool(key, value);
    } else if (value is int) {
      await _prefs?.setInt(key, value);
    } else if (value is double) {
      await _prefs?.setDouble(key, value);
    }
  }

  T? getSetting<T>(String key) {
    return _prefs?.get(key) as T?;
  }
}
