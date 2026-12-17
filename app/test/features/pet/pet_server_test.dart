import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/core/storage/day_store.dart';
import 'package:duck_app/core/storage/local_store.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/application/pet_dex.dart';
import 'package:duck_app/features/pet/data/pet_repository.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeWalletRepo implements WalletRepository {
  @override
  Future<WalletSnapshot> load(DateTime now) async => const WalletSnapshot(
    points: 0,
    pointsToday: 0,
    food: 0,
    foodToday: 0,
    history: [],
  );

  @override
  Future<int> claimFood(FoodKind kind) async => 0;

  @override
  Future<int> feedPet(int count, String requestId) async => 0;
}

/// 서버 펫 대신: 들고 있는 펫·도감을 돌려주고 받은 요청을 적어 둔다
class _FakePetRepo implements PetRepository {
  RemotePet? pet;
  List<RemoteDexEntry> entries = [];
  final calls = <String>[];

  @override
  Future<RemotePet?> load() async => pet;

  @override
  Future<List<RemoteDexEntry>> dex() async => entries;

  @override
  Future<void> choose(String species) async => calls.add('choose:$species');

  @override
  Future<void> welcomeFeed() async => calls.add('welcome');

  @override
  Future<void> startNext(String species, String affectionTitle) async =>
      calls.add('next:$species');
}

void main() {
  final now = DateTime(2026, 12, 18, 9);

  ProviderContainer make(_FakePetRepo repo, {LocalStore? local}) {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        walletRepositoryProvider.overrideWithValue(_FakeWalletRepo()),
        petRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(local ?? MemoryLocalStore()),
        dayStoreProvider.overrideWithValue(MemoryDayStore()),
        sessionStoreProvider.overrideWithValue(
          MemorySessionStore(
            const SessionState(loggedIn: true, onboarded: true),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('새 휴대폰에서는 서버에 남은 펫을 이어 키운다', () async {
    final repo = _FakePetRepo()
      ..pet = RemotePet(
        species: 'cat',
        totalFed: 500,
        adoptedAt: now.subtract(const Duration(days: 10)),
        lastFedAt: now.subtract(const Duration(hours: 2)),
      );
    final c = make(repo);
    c.read(petProvider);
    await pumpEventQueue();

    final pet = c.read(petProvider);
    expect(pet.species, PetSpecies.cat);
    expect(pet.name, PetSpecies.cat.petName);
    expect(pet.totalFed, 500);
    expect(pet.daysTogether(now), 11);
    expect(pet.hunger(now), Hunger.full);
  });

  test('같은 펫이면 아직 못 보낸 먹이까지 센 쪽을 남긴다', () async {
    final repo = _FakePetRepo();
    final local = MemoryLocalStore();
    final first = make(repo, local: local);
    first.read(petProvider.notifier).welcomeFeed();
    expect(repo.calls, ['welcome']);

    // 서버는 아직 첫 먹이만 받았다
    repo.pet = RemotePet(species: 'dog', totalFed: 0, adoptedAt: now);
    final again = make(repo, local: local);
    again.read(petProvider);
    await pumpEventQueue();
    expect(again.read(petProvider).totalFed, 1);
  });

  test('온보딩에서 고른 동물을 서버에 남긴다', () {
    final repo = _FakePetRepo();
    make(repo)
        .read(petProvider.notifier)
        .adopt(species: PetSpecies.duck, name: PetSpecies.duck.petName);
    expect(repo.calls, ['choose:duck']);
  });

  test('도감은 서버에서 읽고, 다 키우면 서버에 올린다', () async {
    final repo = _FakePetRepo()
      ..entries = [
        RemoteDexEntry(
          species: 'dog',
          adoptedAt: now.subtract(const Duration(days: 60)),
          graduatedAt: now.subtract(const Duration(days: 5)),
          affectionTitle: '단짝',
        ),
      ]
      ..pet = RemotePet(
        species: 'cat',
        totalFed: petGrowFood,
        adoptedAt: now.subtract(const Duration(days: 4)),
        lastFedAt: now,
      );
    final c = make(repo);
    c.read(petProvider);
    c.read(petDexProvider);
    await pumpEventQueue();
    expect(c.read(petDexProvider).single.species, PetSpecies.dog);
    expect(c.read(petProvider).grown, isTrue);

    expect(c.read(petDexProvider.notifier).startNext(PetSpecies.duck), isTrue);
    expect(repo.calls, ['next:duck']);
    expect(c.read(petDexProvider).first.species, PetSpecies.cat);
    expect(c.read(petProvider).species, PetSpecies.duck);
    expect(c.read(petProvider).totalFed, 0);
  });
}
