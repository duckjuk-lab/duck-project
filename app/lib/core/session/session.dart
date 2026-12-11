import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/auth_repository.dart';

/// 로그인했는지, 온보딩을 마쳤는지.
/// 서버가 있으면 [loggedIn] 은 Supabase 세션([authRepositoryProvider])을,
/// [onboarded] 는 서버의 필수 약관 동의 기록([serverOnboardedProvider])을 따른다.
/// 기기에 저장한 값은 앱을 다시 열 때 서버 답을 받기 전까지 쓰는 캐시다.
/// 서버가 없으면(테스트, SUPABASE_URL 미설정) 기기에 저장한 값만 쓴다.
@immutable
class SessionState {
  const SessionState({this.loggedIn = false, this.onboarded = false});

  final bool loggedIn;

  /// 한 번 마치면 로그아웃해도 다시 보여 주지 않는다.
  final bool onboarded;

  SessionState copyWith({bool? loggedIn, bool? onboarded}) => SessionState(
    loggedIn: loggedIn ?? this.loggedIn,
    onboarded: onboarded ?? this.onboarded,
  );

  @override
  bool operator ==(Object other) =>
      other is SessionState &&
      other.loggedIn == loggedIn &&
      other.onboarded == onboarded;

  @override
  int get hashCode => Object.hash(loggedIn, onboarded);
}

/// 세션을 어디에 저장할지
abstract interface class SessionStore {
  SessionState load();
  Future<void> save(SessionState state);
}

/// 메모리에만 둔다 (테스트, 저장소 준비 전 기본값)
class MemorySessionStore implements SessionStore {
  MemorySessionStore([this._state = const SessionState()]);

  SessionState _state;

  @override
  SessionState load() => _state;

  @override
  Future<void> save(SessionState state) async => _state = state;
}

/// 기기에 저장한다 (앱을 다시 열어도 유지)
class PrefsSessionStore implements SessionStore {
  PrefsSessionStore(this._prefs);

  final SharedPreferences _prefs;

  static const _loggedInKey = 'session.loggedIn';
  static const _onboardedKey = 'session.onboarded';

  @override
  SessionState load() => SessionState(
    loggedIn: _prefs.getBool(_loggedInKey) ?? false,
    onboarded: _prefs.getBool(_onboardedKey) ?? false,
  );

  @override
  Future<void> save(SessionState state) async {
    await _prefs.setBool(_loggedInKey, state.loggedIn);
    await _prefs.setBool(_onboardedKey, state.onboarded);
  }
}

/// 서버에 온보딩(필수 약관 동의) 기록이 있는지 묻는 함수. 서버가 없으면 null.
/// 약관은 onboarding 기능이 알고 있으므로 bootstrap 에서 끼운다.
final serverOnboardedProvider = Provider<Future<bool> Function()?>(
  (ref) => null,
);

/// 앱 시작 때 [PrefsSessionStore] 로 바꿔 끼운다 (bootstrap).
final sessionStoreProvider = Provider<SessionStore>(
  (ref) => MemorySessionStore(),
);

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    final stored = ref.read(sessionStoreProvider).load();
    final auth = ref.read(authRepositoryProvider);
    if (auth == null) return stored;

    // 세션 만료·다른 곳에서의 로그아웃을 반영한다.
    // 로그인은 [logIn] 이 온보딩 여부까지 확인한 뒤 반영한다.
    final sub = auth.signedInChanges.listen((signedIn) {
      if (!signedIn && state.loggedIn) _set(state.copyWith(loggedIn: false));
    });
    ref.onDispose(sub.cancel);

    final signedIn = auth.isSignedIn;
    if (signedIn) unawaited(_refreshOnboarded());
    return stored.copyWith(loggedIn: signedIn);
  }

  /// 서버가 없으면 바로 로그인된 것으로 본다.
  /// 실패하면 [AuthRepository.signIn] 의 예외를 그대로 던진다.
  Future<void> logIn(SocialProvider provider) async {
    final auth = ref.read(authRepositoryProvider);
    if (auth == null) {
      _set(state.copyWith(loggedIn: true));
      return;
    }
    await auth.signIn(provider);
    // 온보딩 화면을 잠깐 보였다가 홈으로 가지 않도록, 확인한 뒤에 로그인 상태로 바꾼다
    final bool onboarded;
    try {
      onboarded = await _serverOnboarded() ?? state.onboarded;
    } catch (_) {
      await auth.signOut();
      rethrow;
    }
    _set(state.copyWith(loggedIn: true, onboarded: onboarded));
  }

  Future<bool?> _serverOnboarded() async =>
      ref.read(serverOnboardedProvider)?.call();

  /// 앱을 다시 열었을 때: 저장된 값으로 먼저 보여 주고 서버 답으로 맞춘다
  Future<void> _refreshOnboarded() async {
    try {
      final onboarded = await _serverOnboarded();
      if (!ref.mounted || onboarded == null) return;
      if (onboarded != state.onboarded) {
        _set(state.copyWith(onboarded: onboarded));
      }
    } catch (e) {
      debugPrint('[session] 온보딩 여부 확인 실패: $e');
    }
  }

  void finishOnboarding() => _set(state.copyWith(onboarded: true));

  /// 로그아웃해도 온보딩을 마친 기록은 남긴다.
  Future<void> logOut() async {
    _set(state.copyWith(loggedIn: false));
    await ref.read(authRepositoryProvider)?.signOut();
  }

  /// 레이아웃·접근성 테스트에서 화면마다 필요한 상태로 바꾼다.
  @visibleForTesting
  void debugSet(SessionState next) => state = next;

  void _set(SessionState next) {
    state = next;
    unawaited(ref.read(sessionStoreProvider).save(next));
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// 화면에 보여 줄 내 계정. 로그인 상태가 바뀌면 다시 읽는다.
/// 서버 없이 실행하면 시안 값을 쓴다.
final accountProvider = Provider<AccountInfo?>((ref) {
  final loggedIn = ref.watch(sessionProvider.select((s) => s.loggedIn));
  final auth = ref.watch(authRepositoryProvider);
  if (auth == null) {
    return const AccountInfo(name: '김덕분', provider: SocialProvider.kakao);
  }
  return loggedIn ? auth.account : null;
});
