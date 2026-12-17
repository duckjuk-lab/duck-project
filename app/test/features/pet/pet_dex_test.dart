import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/pet/application/affection.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/application/pet_dex.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 17, 10);

class _GrownPet extends PetController {
  @override
  PetState build() => PetState(
    name: PetSpecies.dog.petName,
    species: PetSpecies.dog,
    totalFed: petGrowFood,
    lastFedAt: _now,
    fedToday: 5,
    adoptedAt: DateTime(2026, 11, 1),
  );
}

void main() {
  ProviderContainer make({bool grown = true}) {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => _now),
        if (grown) petProvider.overrideWith(_GrownPet.new),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('다 키운 펫은 도감에 졸업하고, 새 친구는 처음부터 키운다', () {
    final c = make();
    final titleBefore = c.read(affectionProvider).title;

    expect(c.read(petDexProvider.notifier).startNext(PetSpecies.cat), isTrue);

    final g = c.read(petDexProvider).single;
    expect(g.name, '콩떡');
    expect(g.days, 47);
    expect(g.affectionTitle, titleBefore);
    final pet = c.read(petProvider);
    expect(pet.species, PetSpecies.cat);
    expect(pet.name, '인절미');
    expect(pet.totalFed, 0);
    expect(pet.stage, 1);
    expect(c.read(affectionProvider).points, 0);
  });

  test('아직 다 안 자랐으면 다음 친구를 데려올 수 없다', () {
    final c = make(grown: false);
    expect(c.read(petDexProvider.notifier).startNext(PetSpecies.duck), isFalse);
    expect(c.read(petDexProvider), isEmpty);
    expect(c.read(petProvider).species, PetSpecies.dog);
  });
}
