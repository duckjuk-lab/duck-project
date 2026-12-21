/**
 * 한국어 도우미. Flutter: app/lib/core/korean.dart
 */

const HANGUL_START = 0xac00;
const HANGUL_END = 0xd7a3;

function batchim(word: string): number | null {
  const code = word.codePointAt(word.length - 1);
  if (code === undefined || code < HANGUL_START || code > HANGUL_END) return null;
  return (code - HANGUL_START) % 28;
}

/** 받침에 따라 조사를 고른다. 예: josa('펫', '를', '을') → '펫을' */
export function josa(word: string, withoutBatchim: string, withBatchim: string): string {
  const b = batchim(word);
  return word + (b === null || b === 0 ? withoutBatchim : withBatchim);
}

/** '로/으로' 는 받침이 ㄹ 이면 '로' */
export function josaRo(word: string): string {
  const b = batchim(word);
  return b === null || b === 0 || b === 8 ? `${word}로` : `${word}으로`;
}

/** 1~10 일을 '하루, 이틀, 사흘…' 로 */
export function koreanDays(n: number): string {
  const words = ['', '하루', '이틀', '사흘', '나흘', '닷새', '엿새', '이레', '여드레', '아흐레', '열흘'];
  return n >= 1 && n < words.length ? (words[n] ?? `${n}일`) : `${n}일`;
}

/** 숫자에 천 단위 쉼표 */
export function formatNumber(n: number): string {
  return Math.trunc(n).toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}

/** 1200 → '1,200P' */
export function formatPoint(n: number): string {
  return `${formatNumber(n)}P`;
}

/**
 * 한국어 줄바꿈을 낱말 단위로. 글자 사이에 줄바꿈 금지 문자(U+2060)를 넣어
 * 낱말 중간에서 끊기지 않고 띄어쓰기에서만 줄을 바꾼다 (RN Android 에는 word-break: keep-all 이 없다).
 * 화면 낭독기에는 원문을 준다.
 */
export function keepAll(text: string): string {
  return text
    .split(' ')
    .map((word) => [...word].join('\u2060'))
    .join(' ');
}
