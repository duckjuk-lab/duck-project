import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../rewards/application/reward_rules.dart';

export '../../rewards/application/reward_rules.dart';

/// 내가 초대한 친구 1명
class InvitedFriend {
  const InvitedFriend({required this.name, required this.attendedDays});

  final String name;

  /// 가입 뒤 출석한 날. [inviteAttendDays] 일이 되면 보상이 나간다.
  final int attendedDays;

  bool get rewarded => attendedDays >= inviteAttendDays;
}

/// 초대 링크 (딥링크·스토어 연결은 서버·출시 때 정한다)
const inviteLinkBase = 'https://duckbun.app/invite';

class InviteState {
  const InviteState({required this.code, required this.friends});

  final String code;
  final List<InvitedFriend> friends;

  String get link => '$inviteLinkBase/$code';

  /// 공유 시트에 넣을 문구
  String get shareText =>
      '덕분에에서 같이 펫 키워요! 내 초대 코드 $code 로 가입하고 '
      '$inviteAttendDays일 출석하면 먹이 $inviteeFood개를 받아요.\n$link';

  /// 지금까지 초대로 받은 포인트
  int get earnedPoints =>
      friends.where((f) => f.rewarded).length * inviterPoints;
}

/// 시안 예시. 실제 초대 코드·친구 목록·지급은 서버가 한다
/// (친구 3일 출석 확인 → 초대한 사람 300P, 친구 먹이 300개).
final inviteProvider = Provider<InviteState>(
  (ref) => const InviteState(
    code: 'DUCK-7K2Q',
    friends: [
      InvitedFriend(name: '김**', attendedDays: 3),
      InvitedFriend(name: '박**', attendedDays: 1),
    ],
  ),
);
