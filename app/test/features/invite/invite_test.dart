import 'package:duck_app/features/invite/application/invite.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('공유 문구에 초대 코드·링크·친구 보상이 들어간다', () {
    const invite = InviteState(code: 'DUCK-TEST', friends: []);
    expect(invite.link, '$inviteLinkBase/DUCK-TEST');
    expect(invite.shareText, contains('DUCK-TEST'));
    expect(invite.shareText, contains(invite.link));
    expect(invite.shareText, contains('먹이 $inviteeFood개'));
  });

  test('3일 출석한 친구만 초대 포인트로 센다', () {
    const invite = InviteState(
      code: 'C',
      friends: [
        InvitedFriend(name: 'a', attendedDays: 3),
        InvitedFriend(name: 'b', attendedDays: 2),
      ],
    );
    expect(invite.earnedPoints, inviterPoints);
  });
}
