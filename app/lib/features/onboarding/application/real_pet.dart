import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import 'onboarding.dart';

/// 함께 사는 반려동물 (기획서 3-1). 종류는 온보딩 답, 이름은 선택.
class RealPet {
  const RealPet(this.kind, {this.name});

  final Guardian kind;
  final String? name;

  /// 반려동물과 함께 사는지 (맞춤 정렬에 쓴다)
  bool get hasPet => kind != Guardian.none;
}

/// 이름 글자 수 (DB 제약과 같다)
const realPetNameMax = 20;

/// DB 값 ↔ 온보딩 답
String guardianDbValue(Guardian g) => switch (g) {
  Guardian.dog => 'dog',
  Guardian.cat => 'cat',
  Guardian.other => 'other',
  Guardian.none => 'none',
};

Guardian? guardianFromDb(String? v) => switch (v) {
  'dog' => Guardian.dog,
  'cat' => Guardian.cat,
  'other' => Guardian.other,
  'none' => Guardian.none,
  _ => null,
};

/// 함께 사는 반려동물 저장 (DB `users.real_pet_*`, RPC `set_real_pet`)
class RealPetRepository {
  RealPetRepository(this._client);

  final SupabaseClient _client;

  Future<RealPet?> fetch() async {
    final row = await _client
        .from('users')
        .select('real_pet_kind, real_pet_name')
        .single();
    final kind = guardianFromDb(row['real_pet_kind'] as String?);
    if (kind == null) return null;
    return RealPet(kind, name: row['real_pet_name'] as String?);
  }

  Future<void> save(RealPet pet) => _client.rpc<void>(
    'set_real_pet',
    params: {'p_kind': guardianDbValue(pet.kind), 'p_name': pet.name},
  );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final realPetRepositoryProvider = Provider<RealPetRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return RealPetRepository(Supabase.instance.client);
});

/// 서버에 남은 반려동물 정보
final remoteRealPetProvider = FutureProvider<RealPet?>((ref) async {
  final repo = ref.watch(realPetRepositoryProvider);
  return repo?.fetch();
});

/// 서버 없이 볼 때의 예시 (강아지와 함께 산다)
const sampleRealPet = RealPet(Guardian.dog, name: '보리');

/// 함께 사는 반려동물. 모르면 null.
class RealPetController extends Notifier<RealPet?> {
  @override
  RealPet? build() {
    if (ref.watch(realPetRepositoryProvider) == null) return sampleRealPet;
    return ref.watch(remoteRealPetProvider).value;
  }

  Future<void> save(RealPet pet) async {
    state = pet;
    await ref.read(realPetRepositoryProvider)?.save(pet);
  }
}

final realPetProvider = NotifierProvider<RealPetController, RealPet?>(
  RealPetController.new,
);
