import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../pet/application/pet.dart';
import '../data/inbox_repository.dart';
import 'push_copy.dart';

/// 알림함 종류 탭 (기획서 3-11). 푸시를 못 받은 사람도 보도록 모두 남긴다.
enum InboxKind {
  all('전체'),
  pet('펫'),
  reward('보상'),
  exchange('교환'),
  notice('공지');

  const InboxKind(this.label);
  final String label;
}

class InboxItem {
  const InboxItem({
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.route,
  });

  final InboxKind kind;
  final String title;
  final String body;
  final DateTime at;

  /// 누르면 갈 화면
  final String? route;
}

/// 알림함 보관 기간 (확정안 3-12)
const inboxKeepDays = 90;

/// 알림함. 서버가 있으면 서버 알림(불러오는 중·실패면 빈 목록), 없으면 시안 예시.
final inboxProvider = Provider.autoDispose<List<InboxItem>>((ref) {
  if (ref.watch(inboxRepositoryProvider) == null) {
    return ref.watch(sampleInboxProvider);
  }
  return ref.watch(remoteInboxProvider).value ?? const [];
});

/// 서버 없이 볼 때의 예시 알림. 문구는 푸시와 같다 ([push_copy.dart]).
final sampleInboxProvider = Provider<List<InboxItem>>((ref) {
  final now = ref.watch(clockProvider)();
  final pet = ref.watch(petProvider.select((p) => p.name));
  InboxItem push(
    InboxKind kind,
    PushText text,
    Duration ago, {
    String? route,
  }) => InboxItem(
    kind: kind,
    title: text.title,
    body: text.body,
    at: now.subtract(ago),
    route: route,
  );
  return [
    push(
      InboxKind.pet,
      petHungryPush(pet),
      const Duration(hours: 2),
      route: AppRoutes.pet,
    ),
    InboxItem(
      kind: InboxKind.exchange,
      title: '편의점 3천원권, 확인이 더 필요해요',
      body: '쓴 포인트는 돌려드렸어요. 고객센터에 문의해 주세요',
      at: now.subtract(const Duration(days: 1, hours: 3)),
      route: AppRoutes.coupons,
    ),
    push(
      InboxKind.reward,
      pointExpiryPush(320, daysLeft: 30),
      const Duration(days: 2),
      route: AppRoutes.points,
    ),
    push(
      InboxKind.exchange,
      giftArrivedPush('아이스 아메리카노'),
      const Duration(days: 4),
      route: AppRoutes.coupons,
    ),
    InboxItem(
      kind: InboxKind.notice,
      title: '광고 보너스 확률표를 공개해요',
      body: '광고 보너스 화면에서 언제든 볼 수 있어요',
      at: now.subtract(const Duration(days: 6)),
      route: AppRoutes.notices,
    ),
  ];
});

/// 보관 기간([inboxKeepDays]일) 안의 알림만, 최근 것부터
final keptInboxProvider = Provider.autoDispose<List<InboxItem>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref
      .watch(inboxProvider)
      .where((i) => now.difference(i.at).inDays < inboxKeepDays)
      .toList()
    ..sort((a, b) => b.at.compareTo(a.at));
});
