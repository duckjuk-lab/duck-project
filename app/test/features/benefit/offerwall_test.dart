import 'package:duck_app/features/benefit/application/offerwall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('오퍼월 포인트는 광고주 단가 × 우리 몫 60% × 유저 70%', () {
    // 운영 기획 예시: 설치 200원 → 84P
    expect(offerUserPoints(200), 84);
    expect(offerUserPoints(1000), 420);
    expect(offerUserPoints(10000), 4200);
  });

  final now = DateTime(2026, 12, 9, 10);
  final bank = sampleOffers.firstWhere((o) => o.id == 'mobile-bank-account');
  final insurance = sampleOffers.firstWhere(
    (o) => o.id == 'pet-insurance-quote',
  );

  test('포인트 높은 순이 기본이고, 참여한 미션은 아래로, 받은 미션은 빠진다', () {
    final state = OfferwallState(
      participations: [
        OfferParticipation(offer: bank, status: OfferStatus.pending, at: now),
        OfferParticipation(
          offer: insurance,
          status: OfferStatus.granted,
          at: now,
        ),
      ],
    );
    final list = visibleOffers(sampleOffers, state);
    expect(list.contains(insurance), isFalse);
    expect(list.last, bank);
    for (var i = 0; i < list.length - 2; i++) {
      expect(list[i].points >= list[i + 1].points, isTrue);
    }
  });

  test('종류로 거르고, 빨리 끝나는 순으로 정렬한다', () {
    final installs = visibleOffers(
      sampleOffers,
      const OfferwallState(),
      kind: OfferKind.install,
    );
    expect(installs.every((o) => o.kind == OfferKind.install), isTrue);

    final easy = visibleOffers(
      sampleOffers,
      const OfferwallState(),
      sort: OfferSort.easy,
    );
    for (var i = 0; i < easy.length - 1; i++) {
      expect(easy[i].minutes <= easy[i + 1].minutes, isTrue);
    }
  });

  test('모을 수 있는 포인트는 참여하지 않은 미션 합계', () {
    final all = sampleOffers.fold(0, (a, o) => a + o.points);
    final state = OfferwallState(
      participations: [
        OfferParticipation(offer: bank, status: OfferStatus.pending, at: now),
      ],
    );
    expect(collectablePoints(sampleOffers, state), all - bank.points);
  });

  test('지급 안 됨은 바로, 확인 중은 하루 지나면 확인 요청할 수 있다', () {
    final rejected = OfferParticipation(
      offer: bank,
      status: OfferStatus.rejected,
      at: now,
    );
    expect(rejected.canInquire(now), isTrue);
    expect(rejected.copyWith(inquired: true).canInquire(now), isFalse);

    final pending = OfferParticipation(
      offer: bank,
      status: OfferStatus.pending,
      at: now,
    );
    expect(pending.canInquire(now.add(const Duration(hours: 1))), isFalse);
    expect(pending.canInquire(now.add(const Duration(hours: 24))), isTrue);
  });

  test('모자란 포인트를 채우는 미션 중 가장 빨리 끝나는 것을 고른다', () {
    const empty = OfferwallState();
    // 3,700P: 펫보험 4,200P(3분)·사료 첫 주문 아님·은행 12,600P(10분) → 펫보험
    expect(offerToCover(sampleOffers, empty, 3700), insurance);
    // 9,000P: 은행 계좌만 채운다
    expect(offerToCover(sampleOffers, empty, 9000), bank);
    // 참여한 미션은 빼고, 채울 미션이 없으면 null
    final joined = OfferwallState(
      participations: [
        OfferParticipation(offer: bank, status: OfferStatus.pending, at: now),
      ],
    );
    expect(offerToCover(sampleOffers, joined, 9000), isNull);
    expect(topOfferPoints(sampleOffers, empty), bank.points);
    expect(topOfferPoints(sampleOffers, joined), insurance.points);
  });

  test('찜한 미션만 보기, 찜은 다시 누르면 빠진다', () {
    final state = const OfferwallState().copyWith(saved: {insurance.id});
    expect(
      visibleOffers(sampleOffers, state, savedOnly: true).map((o) => o.id),
      [insurance.id],
    );
    expect(
      visibleOffers(sampleOffers, const OfferwallState(), savedOnly: true),
      isEmpty,
    );
  });
}
