import 'package:duck_app/core/korean.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('받침에 따라 조사를 고른다', () {
    expect(josa('초코', '를', '을'), '초코를');
    expect(josa('밤톨', '를', '을'), '밤톨을');
    expect(josa('Max', '를', '을'), 'Max를');
  });

  test('로/으로는 ㄹ 받침이면 로', () {
    expect(josaRo('초코'), '초코로');
    expect(josaRo('밤톨'), '밤톨로');
    expect(josaRo('콩'), '콩으로');
  });

  test('남은 날을 우리말로', () {
    expect(koreanDays(1), '하루');
    expect(koreanDays(3), '사흘');
    expect(koreanDays(12), '12일');
  });
}
