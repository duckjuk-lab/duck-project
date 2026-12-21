import { readdirSync, readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { describe, expect, it } from 'vitest';
import * as tokens from '../src/tokens';

/**
 * 디자인 시스템 규칙. Flutter 의 app/test/core/design_tokens_test.dart 를 RN 에 옮긴 것.
 * 1. tokens.ts 는 Flutter tokens.dart 와 이름·값이 같다
 * 2. 화면 코드에 색·크기·간격을 숫자로 적지 않는다.
 *    한 화면에서만 쓰는 값은 파일 위쪽에 이름 있는 상수(`const headerHeight = 100;`)로 두면 통과한다
 * 3. 글자색과 바탕색의 명암비가 WCAG AA 를 넘는다
 */
const root = join(import.meta.dirname, '../../..');

// ── 1. tokens.dart 와 비교 ──────────────────────────────

const dart = readFileSync(join(root, 'app/lib/core/design/tokens.dart'), 'utf8');

function dartClass(name: string): Record<string, number | string> {
  const start = dart.indexOf(`abstract final class ${name} {`);
  if (start < 0) throw new Error(`tokens.dart 에 ${name} 이 없어요`);
  const body = dart.slice(start, dart.indexOf('\n}', start));
  const out: Record<string, number | string> = {};
  for (const [, key, value] of body.matchAll(/static const (\w+)\s*=\s*([^;]+);/g)) {
    const color = /^Color\(0x([0-9A-F]{2})([0-9A-F]{6})\)$/i.exec(value!);
    const ms = /^Duration\(milliseconds: (\d+)\)$/.exec(value!);
    const w = /^FontWeight\.w(\d+)$/.exec(value!);
    if (color) out[key!] = `#${color[2]}${color[1] === 'FF' ? '' : color[1]}`.toUpperCase();
    else if (ms) out[key!] = Number(ms[1]);
    else if (w) out[key!] = w[1]!;
    else if (value! in out) out[key!] = out[value!]!;
    else out[key!] = Number(value);
  }
  return out;
}

describe('tokens.ts 는 Flutter tokens.dart 와 같다', () => {
  // RN 에만 있는 이름: Flutter 는 프레임워크 기본값으로 갖고 있다
  const rnOnly: Record<string, string[]> = { stroke: ['line'], leading: ['base'] };
  const pairs = {
    colors: 'AppColors', radius: 'AppRadius', space: 'AppSpace', size: 'AppSize', iconSize: 'AppIconSize', iconStroke: 'AppIconStroke',
    stroke: 'AppStroke', duration: 'AppDuration', fontSize: 'AppFontSize', leading: 'AppLeading', weight: 'W',
  } as const;
  for (const [name, cls] of Object.entries(pairs)) {
    it(name, () => {
      const entries = Object.entries(tokens[name as keyof typeof pairs]).filter(([k]) => !rnOnly[name]?.includes(k));
      expect(Object.fromEntries(entries.map(([k, v]) => [k, name === 'colors' ? String(v).toUpperCase() : v]))).toEqual(dartClass(cls));
    });
  }

  it('토스 미니앱의 브랜드색도 같다', () => {
    expect(readFileSync(join(root, 'apps/toss/granite.config.ts'), 'utf8')).toContain(`primaryColor: '${tokens.colors.primary}'`);
  });
});

// ── 2. 화면 코드에 숫자를 적지 않는다 ─────────────────────

const N = String.raw`-?(?!0(?:\.0)?\b)\d+(?:\.\d+)?(?![\w.])`;
/** `이름: 12` · `이름={12}` · `이름: 조건 ? 0 : 12` */
const numberFor = (names: string) => new RegExp(String.raw`\b(?:${names})(?::\s*|=\{\s*)(?:[^,;{}\n]*?[?:]\s*)?${N}`, 'g');

const rules: Record<string, RegExp> = {
  '색 값': /#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})\b|\brgba?\(/g,
  '색 이름 글자': /[cC]olor: '(?!transparent')/g,
  '글자 크기': numberFor('fontSize'),
  '여백·간격': numberFor(String.raw`(?:margin|padding)\w*|gap|rowGap|columnGap|hitSlop`),
  '모서리': numberFor(String.raw`border\w*Radius|\w*[rR]adius`),
  '크기': numberFor(String.raw`width|height|size|(?:min|max)(?:Width|Height)|\w+Size|diameter`),
  '위치': numberFor('top|bottom|left|right'),
  '선 굵기': numberFor(String.raw`strokeWidth|border\w*Width`),
  '줄 높이·글자 사이': numberFor('leading|lineHeight|letterSpacing'),
  '애니메이션 시간': numberFor('duration|delay'),
  // 그림 타일 바탕은 그림용 파스텔(tile*)이나 연한 바탕색만
  '그림 타일에 그림용이 아닌 색': /\btile: '(?!(?:tile\w+|primaryTint|primarySoft|mascotTint|bg)')/g,
};

/** 다른 회사 로고(공식 색), 생성된 이모지 그림, 그림 좌표로 된 펫·마스코트 */
const skipped = new Set(['packages/ui/src/tokens.ts', 'packages/ui/src/BrandLogos.tsx', 'packages/ui/src/emojiData.ts']);
/** 이름 있는 상수 줄 */
const namedConstant = /^(?:export )?const \w+(?:: [^=]+)? = /;

function sources(dir: string): string[] {
  return readdirSync(join(root, dir), { recursive: true, encoding: 'utf8' })
    .filter((f) => /\.tsx?$/.test(f) && !/\.test\.|__tests__|testing/.test(f))
    .map((f) => relative(root, join(root, dir, f)))
    .filter((f) => !skipped.has(f));
}

/** 주석을 같은 길이의 빈칸으로 바꾼다 (줄 번호 유지) */
const withoutComments = (s: string) => s.replace(/\/\*[\s\S]*?\*\/|(?<=^|\s)\/\/.*$/gm, (m) => m.replace(/[^\n]/g, ' '));

describe('화면 코드에 값을 직접 적지 않는다', () => {
  const files = ['packages/ui/src', 'packages/features/src', 'apps/toss/src'].flatMap(sources).map((path) => ({ path, lines: withoutComments(readFileSync(join(root, path), 'utf8')).split('\n') }));

  it('검사할 파일을 찾는다', () => expect(files.length).toBeGreaterThan(60));

  for (const [name, rule] of Object.entries(rules)) {
    it(name, () => {
      const found = files.flatMap(({ path, lines }) =>
        lines.flatMap((line, i) => (!namedConstant.test(line) && line.search(rule) >= 0 ? [`${path}:${i + 1}  ${line.trim().slice(0, 160)}`] : [])),
      );
      expect(found, 'packages/ui/src/tokens.ts 의 이름을 쓰세요').toEqual([]);
    });
  }

  it('규칙이 실제로 잡아낸다', () => {
    const hit = (name: string, line: string) => line.search(rules[name]!) >= 0;
    expect(hit('여백·간격', 'style={{ paddingTop: 12 }}')).toBe(true);
    expect(hit('크기', '<Emoji size={64} />')).toBe(true);
    expect(hit('위치', 'bottom: narrow ? 64 : 66')).toBe(true);
    expect(hit('선 굵기', 'borderWidth: done ? 0 : 2')).toBe(true);
    expect(hit('색 값', "color: '#FFFFFF'")).toBe(true);
    expect(hit('여백·간격', 'style={{ paddingTop: space.s12, margin: 0 }}')).toBe(false);
  });
});

// ── 3. 명암비 ──────────────────────────────────────────

describe('글자와 바탕의 명암비 (WCAG AA)', () => {
  type Name = keyof typeof tokens.colors;
  const luminance = (name: Name) => {
    const [r, g, b] = [1, 3, 5].map((i) => {
      const s = parseInt(tokens.colors[name].slice(i, i + 2), 16) / 255;
      return s <= 0.03928 ? s / 12.92 : ((s + 0.055) / 1.055) ** 2.4;
    }) as [number, number, number];
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  };
  const contrast = (a: Name, b: Name) => {
    const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x) as [number, number];
    return (hi + 0.05) / (lo + 0.05);
  };
  const cases: [Name, Name[], number][] = [
    ['ink', ['surface', 'bg', 'primaryTint', 'primarySoft'], 4.5],
    ['sub', ['surface', 'bg', 'primaryTint'], 4.5],
    ['primaryStrong', ['surface', 'primaryTint', 'primarySoft'], 4.5],
    ['onFill', ['inverse', 'inverseRaised', 'ink'], 4.5],
    ['onInverseSub', ['inverse', 'inverseRaised'], 4.5],
    ['rightText', ['rightTint', 'surface'], 4.5],
    ['wrongText', ['wrongTint', 'surface'], 4.5],
    ['successText', ['surface'], 4.5],
    // 브랜드색 위 글자는 큰 글자(18 이상, 14 이상 굵게)로만 쓴다
    ['onPrimary', ['primary'], 3],
    ['onPrimarySub', ['primary'], 3],
  ];
  for (const [text, backgrounds, min] of cases) {
    for (const bg of backgrounds) it(`${text} / ${bg} ≥ ${min}`, () => expect(contrast(text, bg)).toBeGreaterThanOrEqual(min));
  }
});
