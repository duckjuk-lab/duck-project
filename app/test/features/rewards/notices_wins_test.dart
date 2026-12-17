import 'package:duck_app/features/rewards/data/roulette_wins_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('룰렛 당첨 한 줄과 시간 표시', () {
    final w = rouletteWinFromRow({
      'won_at': '2026-12-18T01:00:00Z',
      'points': 50,
    });
    expect(w.points, 50);
    final now = w.at.add(const Duration(minutes: 12));
    expect(agoLabel(w.at, now), '12분 전');
    expect(agoLabel(w.at, w.at.add(const Duration(hours: 3))), '3시간 전');
    expect(agoLabel(w.at, w.at.add(const Duration(seconds: 20))), '방금');
  });
}
