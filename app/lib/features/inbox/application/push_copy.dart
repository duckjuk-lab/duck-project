/// 푸시 11종 제목·본문 (기획서 2-4, 확정안 부록 "푸시 문구 초안").
///
/// 더기는 안내하고, 펫은 감정을 말한다 (#2). 같은 문구가 알림함에도 그대로 남는다.
/// 서버가 보낼 때도 이 문구를 쓴다. 초안이라 확정되면 여기만 바꾼다.
library;

import '../../../core/design/widgets.dart' show formatPoint;
import '../../../core/korean.dart';
import '../../rewards/application/reward_rules.dart';

typedef PushText = ({String title, String body});

/// 1. 기프티콘 도착 (더기, 끌 수 없음)
PushText giftArrivedPush(String product) =>
    (title: '기프티콘이 도착했어요', body: '${josa(product, '를', '을')} 기프티콘함에 넣어 뒀어요');

/// 2. 기프티콘 만료 D-1 (더기, 끌 수 없음)
PushText giftExpiryTomorrowPush(String product) =>
    (title: '내일이면 기프티콘이 끝나요', body: '$product, 오늘 쓰면 딱 좋아요');

/// 3. 목표 상품 교환 가능 (더기)
PushText goalReadyPush(String product) =>
    (title: '목표를 달성했어요', body: '지금 ${josaRo(product)} 바꿀 수 있어요');

/// 4. 밥 시간 (펫). [meal] 은 `아침`·`점심`·`저녁`
PushText mealTimePush(String pet, String meal) =>
    (title: '${josa(pet, '가', '이')} $meal밥을 기다려요', body: '배고파요, 같이 먹어요!');

/// 5. 기프티콘 만료 D-7 (더기, 끌 수 없음)
PushText giftExpiryWeekPush(String product) => (
  title: '기프티콘 유효기간이 7일 남았어요',
  body: '잊기 전에 ${josa(product, '를', '을')} 써 보세요',
);

/// 6. 출석 잊지 않게 (더기)
PushText attendancePush() =>
    (title: '오늘 출석이 아직이에요', body: '한 번 누르면 먹이 $attendanceFood개를 받아요');

/// 7. 스트릭 지키기 (더기). [streak] 는 끊기기 전 연속 일수
PushText streakPush(int streak) =>
    (title: '$streak일 연속 출석, 아직 지킬 수 있어요', body: '어제는 쉬었지만 오늘 이어 볼까요?');

/// 8. 포인트 소멸 예정 (더기, 끌 수 없음). 30일·7일 전
PushText pointExpiryPush(int points, {required int daysLeft}) => (
  title: '${formatPoint(points)}가 $daysLeft일 뒤 사라져요',
  body: '사라지기 전에 기프티콘으로 바꿔 보세요',
);

/// 9. 펫 배고픔 (펫)
PushText petHungryPush(String pet) =>
    (title: '${josa(pet, '가', '이')} 배고파해요', body: '꼬르륵… 먹이 한 개만 주세요');

/// 10. 광고 다시 보기 (더기). "되면 알려주세요"를 누른 경우만
PushText adReadyPush() =>
    (title: '다음 광고를 볼 수 있어요', body: '알려 달라고 하셨죠. 지금 더 받을 수 있어요');

/// 11. 혜택 소식 (더기). 광고성이라 따로 동의한 사람만, 제목 앞에 `(광고)`
PushText benefitPush(String mission, int points) =>
    (title: '(광고) 새 혜택이 생겼어요', body: '$mission 하면 ${formatPoint(points)}를 받아요');
