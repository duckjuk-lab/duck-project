import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../onboarding/application/onboarding.dart';

/// 알림은 종류와 상관없이 하루 최대 3번
const dailyPushLimit = 3;

/// 알림 종류 (기획서 2-4). 문구는 inbox/application/push_copy.dart.
enum PushKind {
  // 끌 수 없는 알림 (확정안 3-12): 받은 기프티콘·포인트를 잃지 않게
  giftArrived('기프티콘 도착', '교환한 기프티콘이 오면 알려드려요', locked: true),
  giftExpiry('기프티콘 만료', '쓰지 않은 기프티콘이 끝나기 7일·1일 전', locked: true),
  pointExpiry('포인트 소멸', '포인트가 사라지기 30일·7일 전', locked: true),

  goalReady('목표 상품 교환 가능', '목표 상품을 바꿀 수 있게 되면 한 번'),
  streak('연속 출석 지키기', '어제 쉬어서 연속이 끊길 것 같을 때'),
  attendance('출석 잊지 않게', '저녁 8시까지 출석하지 않았으면 알려드려요'),
  petHungry('펫이 배고플 때', '배고파요가 되면 한 번 알려드려요'),
  adReady('광고를 다시 볼 수 있을 때', "'되면 알려주세요'를 누른 경우에만 보내요"),
  benefit('혜택 소식', '새 미션, 제휴 상품 소식 (광고성 정보)'),

  // 밥 시간 알림 (기획서 3-5, #17): 끼니마다 따로 켜고 끈다
  mealBreakfast('아침밥', '아침 8시, 아직 안 먹었으면 알려드려요', meal: true),
  mealLunch('점심밥', '점심 11시, 아직 안 먹었으면 알려드려요', meal: true),
  mealDinner('저녁밥', '저녁 6시, 아직 안 먹었으면 알려드려요', meal: true);

  const PushKind(
    this.title,
    this.description, {
    this.meal = false,
    this.locked = false,
  });
  final String title;
  final String description;

  /// 밥 시간 알림인지 (설정 화면에서 따로 묶는다)
  final bool meal;

  /// 설정에서 끌 수 없는 알림인지 (항상 켜짐)
  final bool locked;
}

/// 알림 설정을 남기는 곳 (이 휴대폰). 저장한 적 없으면 null.
abstract class NotificationPrefsStore {
  Set<PushKind>? load();
  Future<void> save(Set<PushKind> kinds);
}

class MemoryNotificationPrefsStore implements NotificationPrefsStore {
  Set<PushKind>? _kinds;

  @override
  Set<PushKind>? load() => _kinds;

  @override
  Future<void> save(Set<PushKind> kinds) async => _kinds = kinds;
}

class PrefsNotificationPrefsStore implements NotificationPrefsStore {
  PrefsNotificationPrefsStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'notification_prefs.on';

  @override
  Set<PushKind>? load() {
    final names = _prefs.getStringList(_key);
    if (names == null) return null;
    return {
      for (final k in PushKind.values)
        if (names.contains(k.name)) k,
    };
  }

  @override
  Future<void> save(Set<PushKind> kinds) =>
      _prefs.setStringList(_key, [for (final k in kinds) k.name]);
}

/// 앱 시작 때 기기 저장소로 바꾼다. 테스트·둘러보기는 메모리.
final notificationPrefsStoreProvider = Provider<NotificationPrefsStore>(
  (ref) => MemoryNotificationPrefsStore(),
);

/// 알림 설정 (이 휴대폰에 남긴다. 서버 푸시가 붙으면 프로필에도 저장)
class NotificationPrefs extends Notifier<Set<PushKind>> {
  @override
  Set<PushKind> build() {
    final saved = ref.read(notificationPrefsStoreProvider).load();
    if (saved != null) {
      return {
        ...saved,
        for (final k in PushKind.values)
          if (k.locked) k,
      };
    }
    final agreedBenefit = ref
        .read(onboardingProvider)
        .agreed
        .contains(TermsItem.benefitPush);
    return {
      for (final k in PushKind.values)
        if (k.locked) k,
      PushKind.goalReady,
      PushKind.streak,
      PushKind.petHungry,
      PushKind.adReady,
      PushKind.attendance,
      if (agreedBenefit) PushKind.benefit,
      // 밥 시간 기본: 아침·저녁 켬, 점심 끔 (#17)
      PushKind.mealBreakfast,
      PushKind.mealDinner,
    };
  }

  void toggle(PushKind kind) {
    if (kind.locked) return;
    final next = {...state};
    next.contains(kind) ? next.remove(kind) : next.add(kind);
    state = next;
    ref.read(notificationPrefsStoreProvider).save(next);
  }
}

final notificationPrefsProvider =
    NotifierProvider<NotificationPrefs, Set<PushKind>>(NotificationPrefs.new);

/// 알림 설정 줄 오른쪽 요약 (MY·설정 공통)
String notificationSummary(int on) => on == 0 ? '모두 꺼짐' : '$on개 켜짐';
