import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 색·글자 크기·줄 높이·간격·모서리·크기·위치·선 굵기·애니메이션 시간을 화면 코드에 숫자로 적지 않았는지 본다.
/// 값은 lib/core/design/tokens.dart 에만 두어야 테마를 한 곳에서 바꿀 수 있다.
///
/// 한 화면에서만 쓰는 크기는 파일 아래 이름 있는 상수로 두면 통과한다
/// (예: `const _headerHeight = 100.0;`).
void main() {
  const tokensFile = 'lib/core/design/tokens.dart';

  // 다른 회사 로고는 공식 색을 그대로 쓴다
  const hexAllowed = {'lib/core/design/brand_logos.dart'};

  final rules = <String, RegExp>{
    '색 값 Color(0x…)': RegExp(r'Color\(0x'),
    'Flutter 기본 색 Colors.*': RegExp(r'\bColors\.(?!transparent\b)\w+'),
    '#RRGGBB 색': RegExp(r'#[0-9A-Fa-f]{6}\b'),
    '글자 크기 숫자': RegExp(r'AppText\.of\(\s*\d|fontSize\s*[:=]\s*\d'),
    '여백 숫자 EdgeInsets': RegExp(
      r'EdgeInsets(?:Directional)?\.\w+\([^()]*?(?<![\w.])(?!0(?:\.0)?\b)\d+(?:\.\d+)?(?![\w.])',
    ),
    '간격 숫자 SizedBox': RegExp(
      r'SizedBox\(\s*(?:height|width)\s*:\s*(?!0(?:\.0)?\b)\d+(?:\.\d+)?\s*,?\s*\)',
    ),
    '모서리 숫자': RegExp(r'Radius\.circular\(\s*\d|\bradius\s*:\s*\d'),
    '크기 숫자 width·height·size': RegExp(
      r'\b(?:width|height|size|dimension)\s*:\s*(?!0(?:\.0)?\b)\d+(?:\.\d+)?(?![\w.])',
    ),
    '크기 숫자 Size()': RegExp(r'\bSize(?:\.\w+)?\(\s*\d'),
    '위치 숫자 top·bottom·left·right': RegExp(
      r'\b(?:top|bottom|left|right)\s*:\s*(?!0(?:\.0)?\b)\d+(?:\.\d+)?(?![\w.])',
    ),
    '아이콘 선 굵기 숫자': RegExp(r'\bstrokeWidth\s*:\s*\d'),
    '줄 높이 숫자': RegExp(r'\bleading\s*:\s*\d'),
    // 그림 타일 바탕은 그림용 파스텔(tile*)이나 연한 바탕색만. 글자색(on*)을 쓰면 브랜드를 바꿀 때 흰색이 될 수 있다
    '그림 타일에 그림용이 아닌 색': RegExp(
      r'\btile\s*:\s*AppColors\.(?!(?:tile\w+|primaryTint|primarySoft|mascotTint|bg)\b)\w+',
    ),
    '애니메이션 시간 숫자 Duration': RegExp(
      r'Duration\(\s*(?:milliseconds|seconds)\s*:\s*\d',
    ),
  };

  // 파일 맨 아래의 이름 있는 상수 줄(`const _name = …;`)은 검사하지 않는다
  final namedConstant = RegExp(r'^const _\w+ = ');

  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && f.path != tokensFile)
      .toList();

  for (final rule in rules.entries) {
    test('${rule.key} 를 tokens.dart 밖에서 쓰지 않는다', () {
      final found = <String>[];
      for (final file in files) {
        if (rule.key == '#RRGGBB 색' && hexAllowed.contains(file.path)) {
          continue;
        }
        final lines = file.readAsLinesSync();
        final text = lines.join('\n');
        for (final m in rule.value.allMatches(text)) {
          final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
          if (namedConstant.hasMatch(lines[line - 1])) continue;
          found.add('${file.path}:$line  ${lines[line - 1].trim()}');
        }
      }
      expect(found, isEmpty, reason: 'tokens.dart 의 이름을 쓰세요');
    });
  }
}
