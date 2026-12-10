/// 받침에 따라 조사를 고른다. 예: josa('초코', '를', '을') → '초코를'
String josa(String word, String withoutBatchim, String withBatchim) {
  if (word.isEmpty) return word + withoutBatchim;
  final code = word.runes.last;
  const base = 0xAC00;
  const end = 0xD7A3;
  if (code < base || code > end) return word + withoutBatchim;
  final batchim = (code - base) % 28;
  if (batchim == 0) return word + withoutBatchim;
  return word + withBatchim;
}

/// '로/으로' 는 받침이 ㄹ 이면 '로'
String josaRo(String word) {
  if (word.isEmpty) return '$word로';
  final code = word.runes.last;
  if (code < 0xAC00 || code > 0xD7A3) return '$word로';
  final batchim = (code - 0xAC00) % 28;
  return batchim == 0 || batchim == 8 ? '$word로' : '$word으로';
}

/// 1~10 일을 '하루, 이틀, 사흘…' 로
String koreanDays(int n) {
  const words = [
    '',
    '하루',
    '이틀',
    '사흘',
    '나흘',
    '닷새',
    '엿새',
    '이레',
    '여드레',
    '아흐레',
    '열흘',
  ];
  return n >= 1 && n < words.length ? words[n] : '$n일';
}

/// 한국어 줄바꿈을 낱말 단위로. 글자 사이에 줄바꿈 금지 문자(U+2060)를 넣어
/// "생겨/요"처럼 낱말 중간에서 끊기지 않고 띄어쓰기에서만 줄을 바꾼다.
/// 화면 낭독기에는 원래 문장을 주도록 Text 의 semanticsLabel 에 원문을 함께 넘긴다.
String keepAll(String text) =>
    text.split(' ').map((word) => word.split('').join('\u2060')).join(' ');
