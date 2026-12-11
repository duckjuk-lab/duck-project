import 'package:duck_app/core/korean.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('받침에 따라 조사를 고른다', () {
    expect(josa('먹이', '를', '을'), '먹이를');
    expect(josa('펫', '를', '을'), '펫을');
    expect(josa('Max', '를', '을'), 'Max를');
  });

  test('로/으로는 ㄹ 받침이면 로', () {
    expect(josaRo('먹이'), '먹이로');
    expect(josaRo('레벨'), '레벨로');
    expect(josaRo('펫'), '펫으로');
  });

  test('남은 날을 우리말로', () {
    expect(koreanDays(1), '하루');
    expect(koreanDays(3), '사흘');
    expect(koreanDays(12), '12일');
  });

  test('keepAll 은 띄어쓰기에서만 줄을 바꾸게 한다', () {
    const wj = '\u2060';
    expect(keepAll('먹이가 생겨요'), '먹$wj이$wj가 생$wj겨$wj요');
    expect(keepAll('1개').replaceAll(wj, ''), '1개');
  });

  test('noOrphan 은 짧은 마지막 낱말을 앞 낱말에 붙인다', () {
    expect(noOrphan('아이스 아메리카노 T'), '아이스 아메리카노\u00A0T');
    expect(noOrphan('카페 라떼 Tall'), '카페 라떼 Tall');
    expect(noOrphan('T'), 'T');
  });
}
