import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pet/application/pet.dart';
import '../data/consent_repository.dart';

enum Guardian {
  dog('강아지랑 살아요'),
  cat('고양이랑 살아요'),
  other('다른 동물이랑 살아요'),
  none('아직 없어요');

  const Guardian(this.label);
  final String label;
}

enum TermsItem {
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
  const OnboardingState({this.agreed = const {}, this.guardian, this.species});

  final Set<TermsItem> agreed;
  final Guardian? guardian;
  final PetSpecies? species;

  bool get requiredAgreed =>
      TermsItem.values.where((t) => t.required).every(agreed.contains);

  OnboardingState copyWith({
    Set<TermsItem>? agreed,
    Guardian? guardian,
    PetSpecies? species,
  }) {
    return OnboardingState(
      agreed: agreed ?? this.agreed,
      guardian: guardian ?? this.guardian,
      species: species ?? this.species,
    );
  }
}

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void toggle(TermsItem item) {
    final next = {...state.agreed};
    next.contains(item) ? next.remove(item) : next.add(item);
    state = state.copyWith(agreed: next);
  }

  /// 필수 항목 모두 동의 / 해제
  void toggleAllRequired() {
    final required = TermsItem.values.where((t) => t.required);
    final next = {...state.agreed};
    if (state.requiredAgreed) {
      next.removeAll(required);
    } else {
      next.addAll(required);
    }
    state = state.copyWith(agreed: next);
  }

  void selectGuardian(Guardian g) => state = state.copyWith(guardian: g);

  void selectSpecies(PetSpecies s) => state = state.copyWith(species: s);

  /// 약관 동의를 서버에 남긴다. 서버가 없으면 아무것도 하지 않는다.
  Future<void> saveConsents() async =>
      ref.read(consentRepositoryProvider)?.save(state.agreed);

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
