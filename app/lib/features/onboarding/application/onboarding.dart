import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pet/application/pet.dart';
import '../data/consent_repository.dart';
import '../../../core/clock.dart';
import 'age.dart';
import 'real_pet.dart';

enum Guardian {
  dog('강아지랑 살아요'),
  cat('고양이랑 살아요'),
  other('다른 동물이랑 살아요'),
  none('아직 없어요');

  const Guardian(this.label);
  final String label;
}

enum TermsItem {
  /// 출생연도를 고르면 채워진다 (만 14세 이상일 때만)
  age('만 14세 이상이에요', required: true, hasDetail: false),
  service('서비스 이용약관', required: true),
  privacy('개인정보 수집과 이용', required: true),
  adPersonalization('맞춤형 광고를 위한 정보 이용', required: false),
  benefitPush('혜택 알림 받기', required: false);

  const TermsItem(this.label, {required this.required, this.hasDetail = true});
  final String label;
  final bool required;
  final bool hasDetail;
}

class OnboardingState {
  const OnboardingState({
    this.agreed = const {},
    this.guardian,
    this.species,
    this.birthYear,
    this.realPetName,
  });

  final Set<TermsItem> agreed;
  final Guardian? guardian;
  final PetSpecies? species;

  /// 고른 출생연도 (확정안 #11 청소년 보호)
  final int? birthYear;

  /// 함께 사는 반려동물 이름 (선택)
  final String? realPetName;

  bool get requiredAgreed =>
      TermsItem.values.where((t) => t.required).every(agreed.contains);

  OnboardingState copyWith({
    Set<TermsItem>? agreed,
    Guardian? guardian,
    PetSpecies? species,
    int? birthYear,
    String? realPetName,
  }) {
    return OnboardingState(
      agreed: agreed ?? this.agreed,
      guardian: guardian ?? this.guardian,
      species: species ?? this.species,
      birthYear: birthYear ?? this.birthYear,
      realPetName: realPetName ?? this.realPetName,
    );
  }
}

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void toggle(TermsItem item) {
    // 만 14세 확인은 출생연도로만 한다
    if (item == TermsItem.age) return;
    final next = {...state.agreed};
    next.contains(item) ? next.remove(item) : next.add(item);
    state = state.copyWith(agreed: next);
  }

  /// 출생연도 고르기. 만 14세 미만일 수 있으면 만 14세 확인을 채우지 않는다.
  void setBirthYear(int year) {
    final now = ref.read(clockProvider)();
    final next = {...state.agreed};
    tooYoungToJoin(year, now)
        ? next.remove(TermsItem.age)
        : next.add(TermsItem.age);
    state = state.copyWith(birthYear: year, agreed: next);
  }

  /// 필수 항목 모두 동의 / 해제 (만 14세 확인은 출생연도로 따로)
  void toggleAllRequired() {
    final required = TermsItem.values.where(
      (t) => t.required && t != TermsItem.age,
    );
    final next = {...state.agreed};
    if (required.every(state.agreed.contains)) {
      next.removeAll(required);
    } else {
      next.addAll(required);
    }
    state = state.copyWith(agreed: next);
  }

  void selectGuardian(Guardian g) => state = state.copyWith(guardian: g);

  void setRealPetName(String name) =>
      state = state.copyWith(realPetName: name.trim());

  void selectSpecies(PetSpecies s) => state = state.copyWith(species: s);

  /// 출생연도와 약관 동의를 서버에 남긴다. 서버가 없으면 출생연도만 앱에 둔다.
  Future<void> saveConsents() async {
    final year = state.birthYear;
    if (year != null) await ref.read(birthYearProvider.notifier).set(year);
    final guardian = state.guardian;
    if (guardian != null) {
      final name = state.realPetName;
      await ref
          .read(realPetProvider.notifier)
          .save(
            RealPet(
              guardian,
              name: guardian == Guardian.none || name == null || name.isEmpty
                  ? null
                  : name,
            ),
          );
    }
    await ref.read(consentRepositoryProvider)?.save(state.agreed);
  }

  /// 마지막 단계: 고른 펫을 키우기 시작
  void finish() {
    final species = state.species ?? PetSpecies.dog;
    ref
        .read(petProvider.notifier)
        .adopt(species: species, name: species.petName);
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );
