/// 사용자 프로필 모델
/// © 2026 LightOn Plus Lab

enum UserRole {
  student,  // 학생
  guardian, // 보호자
}

class UserProfile {
  final String uid;
  final String? email;
  final String displayName;
  final String? photoUrl;
  final UserRole role;
  final String? guardianId;      // 학생의 보호자 UID
  final List<String> studentIds; // 보호자의 학생 UID 목록
  final int totalSessionMinutes;
  final int totalSessions;
  final int currentStreak;       // 연속 일수
  final int bestStreak;
  final int rankPoints;
  final DateTime createdAt;
  final DateTime? lastActiveAt;
  final Map<String, dynamic>? settings;

  const UserProfile({
    required this.uid,
    this.email,
    required this.displayName,
    this.photoUrl,
    this.role = UserRole.student,
    this.guardianId,
    this.studentIds = const [],
    this.totalSessionMinutes = 0,
    this.totalSessions = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.rankPoints = 0,
    required this.createdAt,
    this.lastActiveAt,
    this.settings,
  });

  /// 랭킹 레벨 (포인트 기반)
  String get rankLevel {
    if (rankPoints >= 10000) return '마스터';
    if (rankPoints >= 5000) return '다이아몬드';
    if (rankPoints >= 2000) return '플래티넘';
    if (rankPoints >= 1000) return '골드';
    if (rankPoints >= 500) return '실버';
    return '브론즈';
  }

  String get rankEmoji {
    if (rankPoints >= 10000) return '👑';
    if (rankPoints >= 5000) return '💎';
    if (rankPoints >= 2000) return '🏆';
    if (rankPoints >= 1000) return '🥇';
    if (rankPoints >= 500) return '🥈';
    return '🥉';
  }

  UserProfile copyWith({
    String? displayName,
    String? photoUrl,
    UserRole? role,
    String? guardianId,
    List<String>? studentIds,
    int? totalSessionMinutes,
    int? totalSessions,
    int? currentStreak,
    int? bestStreak,
    int? rankPoints,
    DateTime? lastActiveAt,
    Map<String, dynamic>? settings,
  }) {
    return UserProfile(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      guardianId: guardianId ?? this.guardianId,
      studentIds: studentIds ?? this.studentIds,
      totalSessionMinutes: totalSessionMinutes ?? this.totalSessionMinutes,
      totalSessions: totalSessions ?? this.totalSessions,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      rankPoints: rankPoints ?? this.rankPoints,
      createdAt: createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      settings: settings ?? this.settings,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] ?? '',
      email: json['email'],
      displayName: json['displayName'] ?? '사용자',
      photoUrl: json['photoUrl'],
      role: json['role'] == 'guardian' ? UserRole.guardian : UserRole.student,
      guardianId: json['guardianId'],
      studentIds: List<String>.from(json['studentIds'] ?? []),
      totalSessionMinutes: json['totalSessionMinutes'] ?? 0,
      totalSessions: json['totalSessions'] ?? 0,
      currentStreak: json['currentStreak'] ?? 0,
      bestStreak: json['bestStreak'] ?? 0,
      rankPoints: json['rankPoints'] ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      lastActiveAt: json['lastActiveAt'] != null
          ? DateTime.parse(json['lastActiveAt'])
          : null,
      settings: json['settings'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'role': role == UserRole.guardian ? 'guardian' : 'student',
      'guardianId': guardianId,
      'studentIds': studentIds,
      'totalSessionMinutes': totalSessionMinutes,
      'totalSessions': totalSessions,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'rankPoints': rankPoints,
      'createdAt': createdAt.toIso8601String(),
      'lastActiveAt': lastActiveAt?.toIso8601String(),
      'settings': settings,
    };
  }
}
