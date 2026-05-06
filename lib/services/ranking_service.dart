import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../widgets/ranking_widget.dart';

/// Firestore 랭킹 서비스
/// rankings/weekly, rankings/monthly 컬렉션 사용
/// © 2026 LightOn Plus Lab

class RankingService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// 주간 랭킹 조회 (상위 20명)
  static Future<List<RankingEntry>> getWeeklyRanking() async {
    try {
      final snap = await _db
          .collection('rankings')
          .doc('weekly')
          .collection('users')
          .orderBy('score', descending: true)
          .limit(20)
          .get();

      return snap.docs.asMap().entries.map((e) {
        return RankingEntry.fromJson(
          {...e.value.data(), 'uid': e.value.id},
          e.key + 1,
        );
      }).toList();
    } catch (e) {
      debugPrint('[Ranking] Weekly fetch error: $e');
      return [];
    }
  }

  /// 월간 랭킹 조회 (상위 20명)
  static Future<List<RankingEntry>> getMonthlyRanking() async {
    try {
      final snap = await _db
          .collection('rankings')
          .doc('monthly')
          .collection('users')
          .orderBy('score', descending: true)
          .limit(20)
          .get();

      return snap.docs.asMap().entries.map((e) {
        return RankingEntry.fromJson(
          {...e.value.data(), 'uid': e.value.id},
          e.key + 1,
        );
      }).toList();
    } catch (e) {
      debugPrint('[Ranking] Monthly fetch error: $e');
      return [];
    }
  }

  /// 내 점수 업데이트
  static Future<void> updateMyScore({
    required String uid,
    required String nickname,
    required int score,
    double focusHours = 0,
  }) async {
    try {
      final data = {
        'nickname': nickname,
        'score': score,
        'focusHours': focusHours,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // 주간 + 월간 동시 업데이트
      final batch = _db.batch();
      batch.set(
        _db.collection('rankings').doc('weekly').collection('users').doc(uid),
        data,
        SetOptions(merge: true),
      );
      batch.set(
        _db.collection('rankings').doc('monthly').collection('users').doc(uid),
        data,
        SetOptions(merge: true),
      );
      await batch.commit();

      debugPrint('[Ranking] Score updated: $nickname = $score');
    } catch (e) {
      debugPrint('[Ranking] Update error: $e');
    }
  }
}
