import 'package:duck_app/features/inbox/application/push_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('펫 이름 뒤 조사는 이름에 맞춘다 (콩떡이, 인절미가, 두부가)', () {
    expect(petHungryPush('콩떡').title, '콩떡이 배고파해요');
    expect(petHungryPush('인절미').title, '인절미가 배고파해요');
    expect(petHungryPush('초코').title, '초코가 배고파해요');
    expect(petHungryPush('콩').title, '콩이 배고파해요');
    expect(mealTimePush('두부', '아침').title, '두부가 아침밥을 기다려요');
  });

  test('상품 이름 뒤 조사도 받침에 맞춘다', () {
    expect(giftArrivedPush('아이스 아메리카노').body, '아이스 아메리카노를 기프티콘함에 넣어 뒀어요');
    expect(giftExpiryWeekPush('편의점 3천원권').body, '잊기 전에 편의점 3천원권을 써 보세요');
    expect(goalReadyPush('편의점 3천원권').body, '지금 편의점 3천원권으로 바꿀 수 있어요');
    expect(goalReadyPush('아이스 아메리카노').body, '지금 아이스 아메리카노로 바꿀 수 있어요');
  });

  test('숫자가 들어가는 문구', () {
    expect(pointExpiryPush(320, daysLeft: 30).title, '320P가 30일 뒤 사라져요');
    expect(pointExpiryPush(1200, daysLeft: 7).title, '1,200P가 7일 뒤 사라져요');
    expect(streakPush(12).title, '12일 연속 출석, 아직 지킬 수 있어요');
    expect(attendancePush().body, '한 번 누르면 먹이 5개를 받아요');
  });

  test('혜택 소식은 광고성이라 제목 앞에 (광고)를 붙인다', () {
    final text = benefitPush('펫보험 견적', 300);
    expect(text.title, startsWith('(광고) '));
    expect(text.body, '펫보험 견적 하면 300P를 받아요');
  });
}
