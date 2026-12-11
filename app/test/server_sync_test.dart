import 'dart:async';

import 'package:duck_app/core/auth/auth_repository.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/onboarding/application/onboarding.dart';
import 'package:duck_app/features/onboarding/data/consent_repository.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 서버 인증 흉내
class _FakeAuth implements AuthRepository {
  _FakeAuth({this.signedIn = false});

  bool signedIn;
  int signOutCalls = 0;
  final _changes = StreamController<bool>.broadcast();

  @override
  bool get isSignedIn => signedIn;

  AccountInfo info = const AccountInfo();

  @override
  AccountInfo? get account => signedIn ? info : null;

  @override
  Stream<bool> get signedInChanges => _changes.stream;

  @override
  Future<void> signIn(SocialProvider provider) async {
    signedIn = true;
    _changes.add(true);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    signedIn = false;
    _changes.add(false);
  }

  void expire() {
    signedIn = false;
    _changes.add(false);
  }
}

ProviderContainer _container({
  required _FakeAuth auth,
  required Future<bool> Function() serverOnboarded,
  SessionState stored = const SessionState(),
}) {
  final c = ProviderContainer(
    overrides: [
      sessionStoreProvider.overrideWithValue(MemorySessionStore(stored)),
      authRepositoryProvider.overrideWithValue(auth),
      serverOnboardedProvider.overrideWithValue(serverOnboarded),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('지갑 DB 행', () {
    final now = DateTime(2026, 12, 12, 15);
    String at(DateTime t) => t.toUtc().toIso8601String();

    test('잔액·오늘 적립·포인트 내역을 만든다', () {
      final snap = WalletSnapshot.fromRows(
        wallets: [
          {'currency': 'point', 'balance': 1200},
          {'currency': 'care', 'balance': 30},
        ],
        ledger: [
          {
            'currency': 'point',
            'delta': 300,
            'source': 'provider',
            'created_at': at(DateTime(2026, 12, 12, 9)),
          },
          {
            'currency': 'care',
            'delta': 10,
            'source': 'mission',
            'created_at': at(DateTime(2026, 12, 12, 8)),
          },
          {
            'currency': 'point',
            'delta': -4700,
            'source': 'redemption',
            'created_at': at(DateTime(2026, 12, 12, 10)),
          },
          {
            'currency': 'point',
            'delta': 50,
            'source': 'admin',
            'created_at': at(DateTime(2026, 12, 11, 23)),
          },
        ],
        now: now,
      );

      expect(snap.points, 1200);
      expect(snap.food, 30);
      // 차감과 어제 적립은 빼고 센다
      expect(snap.pointsToday, 300);
      expect(snap.foodToday, 10);
      // 먹이(care) 는 포인트 내역에 넣지 않고, 최근 것이 앞
      expect(snap.history.map((e) => (e.title, e.points)), [
        ('기프티콘 교환', -4700),
        ('광고·제휴 적립', 300),
        ('운영 지급', 50),
      ]);
    });

    test('지갑이 비어 있으면 0', () {
      final snap = WalletSnapshot.fromRows(wallets: [], ledger: [], now: now);
      expect((snap.points, snap.food), (0, 0));
      expect(snap.history, isEmpty);
    });
  });

  group('약관 동의 기록', () {
    test('모든 항목을 동의 여부와 함께 남긴다', () {
      final rows = consentRows('u1', {
        TermsItem.age,
        TermsItem.service,
        TermsItem.privacy,
        TermsItem.benefitPush,
      });
      expect(rows, hasLength(TermsItem.values.length));
      expect(
        {for (final r in rows) r['consent_type']: r['agreed']},
        {
          'age_14': true,
          'terms': true,
          'privacy': true,
          'ad_personalization': false,
          'marketing_push': true,
        },
      );
      expect(rows.every((r) => r['user_id'] == 'u1'), isTrue);
      expect(rows.every((r) => r['version'] == termsVersion), isTrue);
    });

    test('필수 항목이 모두 있어야 온보딩을 마친 것으로 본다', () {
      expect(hasAllRequired(['age_14', 'terms', 'privacy']), isTrue);
      expect(hasAllRequired(['age_14', 'terms', 'marketing_push']), isFalse);
      expect(hasAllRequired([]), isFalse);
    });
  });

  group('서버 세션', () {
    test('로그인하면 서버에서 온보딩 여부를 확인한 뒤 로그인 상태가 된다', () async {
      final c = _container(
        auth: _FakeAuth(),
        serverOnboarded: () async => true,
      );
      await c.read(sessionProvider.notifier).logIn(SocialProvider.google);
      expect(
        c.read(sessionProvider),
        const SessionState(loggedIn: true, onboarded: true),
      );
    });

    test('기기에 온보딩 기록이 있어도 서버에 없으면 온보딩을 한다', () async {
      final c = _container(
        auth: _FakeAuth(),
        serverOnboarded: () async => false,
        stored: const SessionState(onboarded: true),
      );
      await c.read(sessionProvider.notifier).logIn(SocialProvider.google);
      expect(
        c.read(sessionProvider),
        const SessionState(loggedIn: true, onboarded: false),
      );
    });

    test('온보딩 확인에 실패하면 로그인하지 않고 서버 세션도 끊는다', () async {
      final auth = _FakeAuth();
      final c = _container(
        auth: auth,
        serverOnboarded: () async => throw Exception('network'),
      );
      await expectLater(
        c.read(sessionProvider.notifier).logIn(SocialProvider.google),
        throwsException,
      );
      expect(c.read(sessionProvider).loggedIn, isFalse);
      expect(auth.signOutCalls, 1);
    });

    test('앱을 다시 열면 저장된 값으로 시작하고 서버 답으로 맞춘다', () async {
      final c = _container(
        auth: _FakeAuth(signedIn: true),
        serverOnboarded: () async => false,
        stored: const SessionState(loggedIn: true, onboarded: true),
      );
      expect(c.read(sessionProvider).onboarded, isTrue);
      await pumpEventQueue();
      expect(
        c.read(sessionProvider),
        const SessionState(loggedIn: true, onboarded: false),
      );
    });

    test('세션이 만료되면 로그아웃 상태가 된다', () async {
      final auth = _FakeAuth(signedIn: true);
      final c = _container(
        auth: auth,
        serverOnboarded: () async => true,
        stored: const SessionState(loggedIn: true, onboarded: true),
      );
      c.read(sessionProvider);
      await pumpEventQueue();
      auth.expire();
      await pumpEventQueue();
      expect(c.read(sessionProvider).loggedIn, isFalse);
    });
  });

  test('MY 의 계정 정보는 로그인 상태를 따른다', () async {
    final auth = _FakeAuth()
      ..info = const AccountInfo(name: '이덕분', provider: SocialProvider.google);
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );
    addTearDown(container.dispose);

    expect(container.read(accountProvider), isNull);
    await container.read(sessionProvider.notifier).logIn(SocialProvider.google);
    expect(container.read(accountProvider)?.name, '이덕분');
    await container.read(sessionProvider.notifier).logOut();
    expect(container.read(accountProvider), isNull);
  });
}
