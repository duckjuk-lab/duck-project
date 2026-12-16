import 'package:duck_app/features/inbox/application/inbox.dart';
import 'package:duck_app/features/inbox/data/inbox_repository.dart';
import 'package:duck_app/features/rewards/application/roulette.dart';
import 'package:duck_app/features/rewards/data/roulette_odds_repository.dart';
import 'package:duck_app/features/settings/data/notices_repository.dart';
import 'package:duck_app/features/settings/presentation/notices_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 17, 12);
  const base = [
    {'points': 1, 'percent': 63},
    {'points': 2, 'percent': 25},
    {'points': 3, 'percent': 8},
    {'points': 5, 'percent': 3},
    {'points': 50, 'percent': 1},
  ];
  const next = [
    {'points': 1, 'percent': 65},
    {'points': 2, 'percent': 24},
    {'points': 3, 'percent': 7},
    {'points': 5, 'percent': 3},
    {'points': 50, 'percent': 1},
  ];

  group('룰렛 확률 예약 표', () {
    test('지난 것 중 가장 최근이 지금 확률, 다가올 것 중 가장 이른 것이 예고', () {
      final s = rouletteOddsFromRows([
        {'effective_from': '2026-12-20T00:00:00+09:00', 'odds': next},
        {'effective_from': '2026-12-01T00:00:00+09:00', 'odds': base},
      ], now);
      expect(s.odds, rouletteOdds);
      expect(
        s.upcoming!.from,
        DateTime.parse('2026-12-20T00:00:00+09:00').toLocal(),
      );
      expect(s.upcoming!.odds.first, (points: 1, percent: 65));
    });

    test('적용일이 지나면 새 확률이 지금 확률이 되고 예고는 없어진다', () {
      final s = rouletteOddsFromRows([
        {'effective_from': '2026-12-01T00:00:00+09:00', 'odds': base},
        {'effective_from': '2026-12-10T00:00:00+09:00', 'odds': next},
      ], now);
      expect(s.odds.first, (points: 1, percent: 65));
      expect(s.upcoming, isNull);
    });

    test('줄이 없으면 앱 기본 확률', () {
      expect(rouletteOddsFromRows(const [], now).odds, rouletteOdds);
    });
  });

  test('서버 공지 한 줄을 공지로 바꾼다', () {
    final n = noticeFromRow({
      'kind': 'odds_change',
      'title': '룰렛 확률이 바뀌어요',
      'body': '12월 20일부터 바뀌어요',
      'published_at': '2026-12-17T09:00:00+09:00',
    });
    expect(n.kind, NoticeKind.oddsChange);
    expect(n.title, '룰렛 확률이 바뀌어요');
    expect(noticeKindOf('모름'), NoticeKind.info);
  });

  test('서버 알림 한 줄을 알림으로 바꾼다', () {
    final item = inboxItemFromRow({
      'kind': 'reward',
      'title': '문의에 답변했어요',
      'body': '확인해서 넣어 드렸어요',
      'route': '/support',
      'created_at': '2026-12-17T09:00:00+09:00',
    });
    expect(item.kind, InboxKind.reward);
    expect(item.route, '/support');
    expect(inboxKindOf('모름'), InboxKind.notice);
  });
}
