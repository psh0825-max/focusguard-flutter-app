import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_profile.dart';

/// 가족 연동 서비스
/// 보호자 코드 생성 → 학생이 코드 입력 → 연결
/// 보호자가 학생 자세 실시간 모니터링
/// React: firestore.js의 linkToGuardian, subscribeToStudent 참고
/// Firestore: users/{uid}/linkedStudents, users/{uid}/guardian
/// © 2026 LightOn Plus Lab

class FamilyMember {
  final String uid;
  final String displayName;
  final String role; // 'student' or 'guardian'
  final int? lastPostureScore;
  final int? lastFocusLevel;
  final bool isOnline;
  final DateTime? lastActiveAt;

  const FamilyMember({
    required this.uid,
    required this.displayName,
    required this.role,
    this.lastPostureScore,
    this.lastFocusLevel,
    this.isOnline = false,
    this.lastActiveAt,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      uid: json['uid'] ?? '',
      displayName: json['displayName'] ?? '알 수 없음',
      role: json['role'] ?? 'student',
      lastPostureScore: json['lastPostureScore'],
      lastFocusLevel: json['lastFocusLevel'],
      isOnline: json['isOnline'] ?? false,
      lastActiveAt: json['lastActiveAt'] != null
          ? DateTime.parse(json['lastActiveAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'role': role,
        'lastPostureScore': lastPostureScore,
        'lastFocusLevel': lastFocusLevel,
        'isOnline': isOnline,
        'lastActiveAt': lastActiveAt?.toIso8601String(),
      };
}

class FamilyService {
  static final FamilyService _instance = FamilyService._();
  factory FamilyService() => _instance;
  FamilyService._();

  final StreamController<List<FamilyMember>> _membersController =
      StreamController<List<FamilyMember>>.broadcast();

  Stream<List<FamilyMember>> get membersStream => _membersController.stream;

  List<FamilyMember> _members = [];
  List<FamilyMember> get members => List.unmodifiable(_members);

  String? _familyCode;
  String? get familyCode => _familyCode;

  /// 보호자 코드 생성 (6자리 영숫자)
  Future<String> generateFamilyCode(String guardianUid) async {
    final random = Random();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final code = List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
    _familyCode = code;

    // 로컬 저장 (Firestore 연동 전)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('family_code', code);
    await prefs.setString('family_code_uid', guardianUid);

    debugPrint('[Family] 보호자 코드 생성: $code');

    // TODO: Firestore에 저장
    // await FirebaseFirestore.instance
    //     .doc('users/$guardianUid')
    //     .update({'familyCode': code, 'role': 'guardian'});

    return code;
  }

  /// 학생이 보호자 코드 입력 → 연결
  Future<bool> linkWithCode(String studentUid, String code) async {
    final upperCode = code.toUpperCase().trim();
    debugPrint('[Family] 코드 입력: $upperCode (학생: $studentUid)');

    // TODO: Firestore에서 보호자 찾기
    // final guardian = await findGuardianByCode(upperCode);
    // if (guardian == null) return false;
    // await linkToGuardian(studentUid, guardian.id);

    // 로컬 저장 (임시)
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('family_code');
    final guardianUid = prefs.getString('family_code_uid');

    if (savedCode != upperCode || guardianUid == null) {
      debugPrint('[Family] 코드 불일치');
      return false;
    }

    // 연결 정보 저장
    await prefs.setString('linked_guardian_$studentUid', guardianUid);
    final students = prefs.getStringList('linked_students_$guardianUid') ?? [];
    if (!students.contains(studentUid)) {
      students.add(studentUid);
      await prefs.setStringList('linked_students_$guardianUid', students);
    }

    debugPrint('[Family] 연결 성공: $studentUid → $guardianUid');
    await _loadMembers(studentUid);
    return true;
  }

  /// 연결 해제
  Future<void> unlinkFamily(String studentUid, String guardianUid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('linked_guardian_$studentUid');

    final students = prefs.getStringList('linked_students_$guardianUid') ?? [];
    students.remove(studentUid);
    await prefs.setStringList('linked_students_$guardianUid', students);

    _members.removeWhere((m) => m.uid == guardianUid || m.uid == studentUid);
    _membersController.add(_members);
  }

  /// 연결된 가족 멤버 로드
  Future<void> _loadMembers(String uid) async {
    // TODO: Firestore에서 연결된 사용자 정보 로드
    // 로컬 임시 데이터
    _members = [];
    _membersController.add(_members);
  }

  /// 학생 상태 업데이트 (보호자에게 보이는 실시간 상태)
  Future<void> updateStudentStatus({
    required String studentUid,
    required int postureScore,
    int? focusLevel,
    bool isOnline = true,
  }) async {
    // TODO: Firestore realtimeStatus 업데이트
    // await FirebaseFirestore.instance
    //     .doc('users/$studentUid')
    //     .update({
    //       'realtimeStatus': {
    //         'postureScore': postureScore,
    //         'focusLevel': focusLevel,
    //         'isOnline': isOnline,
    //         'updatedAt': FieldValue.serverTimestamp(),
    //       }
    //     });
    debugPrint('[Family] 학생 상태 업데이트: score=$postureScore, focus=$focusLevel');
  }

  /// 보호자가 학생 실시간 모니터링 구독
  StreamSubscription? subscribeToStudent(
      String studentUid, void Function(FamilyMember) callback) {
    // TODO: Firestore onSnapshot 구독
    // return FirebaseFirestore.instance
    //     .doc('users/$studentUid')
    //     .snapshots()
    //     .listen((snapshot) {
    //       final data = snapshot.data();
    //       if (data != null) callback(FamilyMember.fromJson(data));
    //     });
    return null;
  }

  /// 보호자에게 연결된 학생 목록 조회
  Future<List<FamilyMember>> getLinkedStudents(String guardianUid) async {
    final prefs = await SharedPreferences.getInstance();
    final studentIds =
        prefs.getStringList('linked_students_$guardianUid') ?? [];

    // TODO: Firestore에서 학생 프로필 조회
    return studentIds
        .map((id) => FamilyMember(
              uid: id,
              displayName: '학생',
              role: 'student',
            ))
        .toList();
  }

  /// 저장된 가족 코드 불러오기
  Future<String?> loadFamilyCode() async {
    final prefs = await SharedPreferences.getInstance();
    _familyCode = prefs.getString('family_code');
    return _familyCode;
  }

  void dispose() {
    _membersController.close();
  }
}
