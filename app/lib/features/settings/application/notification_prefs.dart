import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../onboarding/application/onboarding.dart';

/// 알림은 종류와 상관없이 하루 최대 3번
const dailyPushLimit = 3;

enum PushKind {
  petHungry('펫이 배고플 때', '배고파요가 되면 한 번 알려드려요'),
  adReady('광고를 다시 볼 수 있을 때', "'되면 알려주세요'를 누른 경우에만 보내요"),
  attendance('출석 잊지 않게', '저녁까지 출석하지 않았을 때 알려드려요'),
  benefit('혜택 소식', '새 미션, 제휴 상품 소식 (광고성 정보)');

  const PushKind(this.title, this.description);
  final String title;
  final String description;
}

/// 알림 설정 (기기 로컬 상태. 서버 연동 시 프로필에 저장)
class NotificationPrefs extends Notifier<Set<PushKind>> {
  @override
  Set<PushKind> build() {
    final agreedBenefit = ref
        .read(onboardingProvider)
        .agreed
        .contains(TermsItem.benefitPush);
    return {
      PushKind.petHungry,
      PushKind.adReady,
      PushKind.attendance,
      if (agreedBenefit) PushKind.benefit,
    };
  }

  void toggle(PushKind kind) {
    final next = {...state};
    next.contains(kind) ? next.remove(kind) : next.add(kind);
    state = next;
  }
}

final notificationPrefsProvider =
    NotifierProvider<NotificationPrefs, Set<PushKind>>(NotificationPrefs.new);

/// 알림 설정 줄 오른쪽 요약 (MY·설정 공통)
String notificationSummary(int on) => on == 0 ? '모두 꺼짐' : '$on개 켜짐';
