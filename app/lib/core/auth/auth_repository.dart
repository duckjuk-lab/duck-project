import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

/// 로그인 수단
enum SocialProvider { google, kakao }

/// 사용자가 로그인 창을 닫았을 때. 오류 안내 없이 조용히 넘긴다.
class SignInCanceled implements Exception {
  const SignInCanceled();
}

/// 아직 연결하지 않은 로그인 수단을 눌렀을 때
class SignInUnavailable implements Exception {
  const SignInUnavailable(this.provider);

  final SocialProvider provider;
}

/// 로그인한 계정을 화면에 보여 줄 정보
class AccountInfo {
  const AccountInfo({this.name, this.provider});

  /// 소셜 계정의 이름. 받지 못했으면 null.
  final String? name;

  /// 가입한 로그인 수단. 알 수 없으면 null.
  final SocialProvider? provider;
}

/// 서버 인증. 로그인 여부의 기준은 이 저장소다.
abstract interface class AuthRepository {
  bool get isSignedIn;

  /// 로그인하지 않았으면 null.
  AccountInfo? get account;

  /// 로그인·로그아웃·세션 만료 때 바뀐 값을 알린다.
  Stream<bool> get signedInChanges;

  /// 실패하면 [SignInCanceled], [SignInUnavailable] 또는 그 밖의 예외를 던진다.
  Future<void> signIn(SocialProvider provider);

  Future<void> signOut();
}

/// Supabase Auth. 구글은 기기에서 받은 ID 토큰을 Supabase 에 넘겨 세션을 만든다.
class SupabaseAuthRepository implements AuthRepository {
  /// [_googleWebClientId] 는 Google Cloud 웹 애플리케이션 OAuth 클라이언트 ID.
  SupabaseAuthRepository(this._auth, this._googleWebClientId);

  final GoTrueClient _auth;
  final String _googleWebClientId;
  Future<void>? _googleInit;

  @override
  bool get isSignedIn => _auth.currentSession != null;

  @override
  AccountInfo? get account {
    final user = _auth.currentUser;
    if (user == null) return null;
    final name = user.userMetadata?['full_name'] ?? user.userMetadata?['name'];
    return AccountInfo(
      name: name is String && name.trim().isNotEmpty ? name.trim() : null,
      provider: switch (user.appMetadata['provider']) {
        'google' => SocialProvider.google,
        'kakao' => SocialProvider.kakao,
        _ => null,
      },
    );
  }

  @override
  Stream<bool> get signedInChanges =>
      _auth.onAuthStateChange.map((s) => s.session != null).distinct();

  @override
  Future<void> signIn(SocialProvider provider) => switch (provider) {
    SocialProvider.google => _signInWithGoogle(),
    SocialProvider.kakao => throw const SignInUnavailable(SocialProvider.kakao),
  };

  Future<void> _signInWithGoogle() async {
    if (_googleWebClientId.isEmpty) {
      throw const SignInUnavailable(SocialProvider.google);
    }
    final google = GoogleSignIn.instance;
    await (_googleInit ??= google.initialize(
      serverClientId: _googleWebClientId,
    ));

    final GoogleSignInAccount account;
    try {
      account = await google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCanceled();
      }
      rethrow;
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google ID 토큰을 받지 못했어요');
    }
    await _auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    // 다음 로그인 때 계정을 다시 고를 수 있게 구글 쪽 선택도 지운다
    if (_googleInit != null) {
      await GoogleSignIn.instance.signOut();
    }
  }
}

/// 서버 없이 실행할 때(SUPABASE_URL 미설정, 테스트)는 null.
/// 그때는 로그인 버튼을 누르면 바로 로그인된 것으로 본다.
final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return SupabaseAuthRepository(
    Supabase.instance.client.auth,
    Env.googleWebClientId,
  );
});
