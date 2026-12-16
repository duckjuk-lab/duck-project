import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/clock.dart';
import '../../../core/config/env.dart';

/// 청소년 보호 (확정안 #11). 청소년보호법의 청소년은 만 19세 미만이다.
const adultAge = 19;

/// 이보다 어리면 법정대리인 동의가 필요해 가입을 받지 않는다
const minSignUpAge = 14;

/// 출생연도로 본 만 나이 중 가장 어린 값. 연도만으로는 생일 전후를 몰라 어린 쪽으로 본다.
int youngestAge(int birthYear, DateTime now) => now.year - birthYear - 1;

/// 만 14세 미만일 수 있으면 true (가입을 받지 않는다)
bool tooYoungToJoin(int birthYear, DateTime now) =>
    youngestAge(birthYear, now) < minSignUpAge;

/// 청소년(만 19세 미만)일 수 있으면 true. 모르면(null) 청소년으로 본다.
bool maybeMinor(int? birthYear, DateTime now) =>
    birthYear == null || youngestAge(birthYear, now) < adultAge;

/// 고를 수 있는 출생연도 (만 14세가 될 수 있는 해부터 1930년까지, 최근 연도 먼저).
/// 맨 위 해는 생일 전후를 몰라 가입을 받지 않는다 (고르면 `만 14세부터` 안내).
List<int> birthYearChoices(DateTime now) => [
  for (var y = now.year - minSignUpAge; y >= 1930; y--) y,
];

/// 출생연도 저장 (DB `users.birth_year`, RPC `set_birth_year`). 한 번만 정할 수 있다.
class BirthYearRepository {
  BirthYearRepository(this._client);

  final SupabaseClient _client;

  Future<int?> fetch() async {
    final row = await _client.from('users').select('birth_year').single();
    return (row['birth_year'] as num?)?.toInt();
  }

  Future<void> save(int year) =>
      _client.rpc<void>('set_birth_year', params: {'p_year': year});
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final birthYearRepositoryProvider = Provider<BirthYearRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return BirthYearRepository(Supabase.instance.client);
});

/// 서버 없이 볼 때의 예시 출생연도 (성인)
const sampleBirthYear = 1994;

/// 서버에 남은 내 출생연도. 서버가 없으면 null (예시 값을 쓴다).
final remoteBirthYearProvider = FutureProvider<int?>((ref) async {
  final repo = ref.watch(birthYearRepositoryProvider);
  return repo?.fetch();
});

/// 내 출생연도. 서버가 있으면 서버 값(불러오기 전·없으면 null), 없으면 예시.
class BirthYearController extends Notifier<int?> {
  @override
  int? build() {
    if (ref.watch(birthYearRepositoryProvider) == null) return sampleBirthYear;
    return ref.watch(remoteBirthYearProvider).value;
  }

  /// 출생연도 정하기. 이미 있으면 그대로. 서버가 이미 정해져 있다고 하면 서버 값을 다시 읽는다.
  Future<void> set(int year) async {
    final repo = ref.read(birthYearRepositoryProvider);
    if (repo == null) {
      state = year;
      return;
    }
    if (state != null) return;
    try {
      await repo.save(year);
      state = year;
    } on PostgrestException catch (e) {
      if (e.message.contains('birth_year_already_set')) {
        ref.invalidate(remoteBirthYearProvider);
        return;
      }
      rethrow;
    }
  }
}

final birthYearProvider = NotifierProvider<BirthYearController, int?>(
  BirthYearController.new,
);

/// 지금 사용자가 청소년일 수 있는지 (금융·성인 미션을 숨긴다)
final maybeMinorProvider = Provider<bool>(
  (ref) => maybeMinor(ref.watch(birthYearProvider), ref.watch(clockProvider)()),
);
