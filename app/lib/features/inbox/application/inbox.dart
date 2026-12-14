import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../pet/application/pet.dart';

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

/// 시안 예시 알림. 서버 연동 때 알림 테이블에서 읽는다.
final inboxProvider = Provider<List<InboxItem>>((ref) {
  final now = ref.watch(clockProvider)();
  final pet = ref.watch(petProvider.select((p) => p.name));
  return [
    InboxItem(
      kind: InboxKind.pet,
      title: petHungryPush(pet),
      body: '먹이를 주면 다시 기운을 차려요',
      at: now.subtract(const Duration(hours: 2)),
      route: AppRoutes.pet,
    ),
    InboxItem(
      kind: InboxKind.exchange,
      title: '편의점 3천원권, 확인이 더 필요해요',
      body: '쓴 포인트는 돌려드렸어요. 고객센터에 문의해 주세요',
      at: now.subtract(const Duration(days: 1, hours: 3)),
      route: AppRoutes.coupons,
    ),
    InboxItem(
      kind: InboxKind.reward,
      title: '포인트가 곧 사라져요',
      body: '320P가 1월 31일에 사라져요. 사라지기 전에 바꿔 보세요',
      at: now.subtract(const Duration(days: 2)),
      route: AppRoutes.points,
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
