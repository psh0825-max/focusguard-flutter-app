import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_profile.dart';

/// 인증 상태
enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

class AuthState {
  final AuthStatus status;
  final UserProfile? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserProfile? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _init();
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Future<void> _init() async {
    // Firebase Auth 상태 리스닝
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: UserProfile(
            uid: user.uid,
            email: user.email,
            displayName: user.displayName ?? user.email?.split('@').first ?? '사용자',
            photoUrl: user.photoURL,
            createdAt: user.metadata.creationTime ?? DateTime.now(),
          ),
        );
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    });
  }

  /// 이메일 로그인
  Future<void> signInWithEmail(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // authStateChanges가 자동으로 state 업데이트
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'user-not-found':
          msg = '등록되지 않은 이메일입니다';
          break;
        case 'wrong-password':
          msg = '비밀번호가 올바르지 않습니다';
          break;
        case 'invalid-email':
          msg = '이메일 형식이 올바르지 않습니다';
          break;
        case 'too-many-requests':
          msg = '너무 많은 시도입니다. 잠시 후 다시 시도하세요';
          break;
        default:
          msg = '로그인 실패: ${e.message}';
      }
      state = AuthState(status: AuthStatus.error, errorMessage: msg);
    } catch (e) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: '로그인 실패: $e',
      );
    }
  }

  /// 이메일 회원가입
  Future<void> signUpWithEmail(String email, String password, String name) async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await credential.user?.updateDisplayName(name);
      // authStateChanges가 자동으로 state 업데이트
    } on FirebaseAuthException catch (e) {
      String msg;
      switch (e.code) {
        case 'email-already-in-use':
          msg = '이미 사용 중인 이메일입니다';
          break;
        case 'weak-password':
          msg = '비밀번호가 너무 약합니다 (6자 이상)';
          break;
        default:
          msg = '회원가입 실패: ${e.message}';
      }
      state = AuthState(status: AuthStatus.error, errorMessage: msg);
    } catch (e) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: '회원가입 실패: $e',
      );
    }
  }

  /// Google 로그인
  Future<void> signInWithGoogle() async {
    state = state.copyWith(status: AuthStatus.loading);
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        // 사용자가 취소
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      debugPrint('[Auth] Google 로그인 성공: ${googleUser.displayName}');
      // authStateChanges가 자동으로 state 업데이트
    } catch (e) {
      debugPrint('[Auth] Google 로그인 실패: $e');
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: 'Google 로그인 실패: $e',
      );
    }
  }

  /// 로그아웃
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      debugPrint('[Auth] 로그아웃 오류: $e');
    }
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void updateProfile(UserProfile updatedProfile) {
    state = state.copyWith(user: updatedProfile);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
