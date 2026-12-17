import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/quiz_series_repository.dart';
import '../../../core/design/emoji.dart';

/// 퀴즈 시리즈 (기획서 3-9): 주제별 10문제 연재, 하루 1문제, 연속 정답 기록.
///
/// 개발 제안 (논의 필요):
/// - 포인트·먹이를 주지 않는다. 보상은 진행도와 연속 정답 기록 (돈 안 드는 보상, 기획서 원칙 2).
/// - 하루 1문제씩 열린다 (내일 또 올 이유). 오늘의 퀴즈와 따로 센다.
/// - 건강·의학 문제는 넣지 않는다 (출처 규칙). 행동·품종·몸 구조 상식만.
class SeriesQuestion {
  const SeriesQuestion(
    this.question,
    this.options,
    this.answerIndex,
    this.explanation,
  );

  final String question;
  final List<String> options;
  final int answerIndex;

  /// 60자 안의 해설
  final String explanation;
}

class QuizSeries {
  const QuizSeries({
    required this.id,
    required this.title,
    required this.emoji,
    required this.questions,
  });

  final String id;
  final String title;

  /// 혜택 탭 입구 그림
  final EmojiAsset emoji;
  final List<SeriesQuestion> questions;
}

/// 첫 시리즈: 강아지 상식 10문제 (문구 초안, 검토 필요)
const dogBasicsSeries = QuizSeries(
  id: 'dog-basics',
  title: '강아지 상식',
  emoji: EmojiAsset.dogFace,
  questions: [
    SeriesQuestion(
      '강아지 코의 주름 무늬는\n사람의 무엇처럼 개마다 다를까요?',
      ['지문', '목소리', '머리카락'],
      0,
      '코 주름 무늬(비문)는 개마다 달라서 지문처럼 쓸 수 있어요.',
    ),
    SeriesQuestion(
      '강아지가 꼬리를 흔드는 건\n어떤 뜻일까요?',
      ['언제나 기쁘다는 뜻', '기분에 따라 뜻이 달라요', '추울 때만 흔들어요'],
      1,
      '꼬리 높이와 흔드는 모양에 따라 반가움·긴장 등 뜻이 달라요.',
    ),
    SeriesQuestion(
      '강아지 땀샘이 가장 많은 곳은\n어디일까요?',
      ['등', '귀', '발바닥'],
      2,
      '땀은 주로 발바닥으로 나고, 더위는 헥헥거리며 식혀요.',
    ),
    SeriesQuestion(
      '강아지가 사람보다\n훨씬 잘 듣는 소리는?',
      ['아주 높은 소리', '아주 낮은 소리', '사람과 똑같아요'],
      0,
      '강아지는 사람이 못 듣는 높은 소리까지 들을 수 있어요.',
    ),
    SeriesQuestion(
      '갓 태어난 강아지는\n언제쯤 눈을 뜰까요?',
      ['태어나자마자', '2주쯤 뒤', '두 달쯤 뒤'],
      1,
      '눈을 감고 태어나서 보통 열흘에서 2주쯤 지나 눈을 떠요.',
    ),
    SeriesQuestion(
      '진돗개는 어느 나라에서\n온 개일까요?',
      ['일본', '중국', '한국'],
      2,
      '진돗개는 전남 진도에서 온 한국 토종개예요.',
    ),
    SeriesQuestion(
      '앞다리를 낮추고 엉덩이를 드는\n"플레이 바우" 자세의 뜻은?',
      ['놀자는 신호', '졸리다는 신호', '배고프다는 신호'],
      0,
      '같이 놀자고 할 때 하는 대표적인 자세예요.',
    ),
    SeriesQuestion(
      '다 자란 강아지의 이빨은\n보통 몇 개일까요?',
      ['28개', '32개', '42개'],
      2,
      '어른 강아지는 보통 이빨이 42개로 사람(32개)보다 많아요.',
    ),
    SeriesQuestion(
      '강아지 코에 있는 냄새 세포는\n사람과 비교하면?',
      ['비슷해요', '수십 배 많아요', '더 적어요'],
      1,
      '냄새 세포가 사람보다 수십 배 많아 냄새를 아주 잘 맡아요.',
    ),
    SeriesQuestion(
      '시베리안 허스키가\n원래 하던 일은?',
      ['썰매 끌기', '양 몰기', '집 지키기'],
      0,
      '추운 시베리아에서 썰매를 끌던 개예요.',
    ),
  ],
);

/// 두 번째 시리즈: 고양이 상식 10문제 (문구 초안, 검토 필요). 행동·몸 구조·품종만, 건강 문제는 없다.
const catBasicsSeries = QuizSeries(
  id: 'cat-basics',
  title: '고양이 상식',
  emoji: EmojiAsset.catFace,
  questions: [
    SeriesQuestion(
      '고양이 수염은\n무엇을 도와줄까요?',
      ['소리 듣기', '주변을 느끼기', '냄새 맡기'],
      1,
      '수염으로 바람과 물건을 느껴 좁은 곳을 지날 수 있는지 알아요.',
    ),
    SeriesQuestion(
      '고양이가 꼬리를 곧게 세우고\n다가오면 어떤 뜻일까요?',
      ['반갑다는 뜻', '화났다는 뜻', '무섭다는 뜻'],
      0,
      '꼬리를 곧게 세우고 오면 반갑게 인사하는 거예요.',
    ),
    SeriesQuestion(
      '고양이 발톱은\n평소에 어떻게 있을까요?',
      ['늘 밖에 나와 있어요', '숨겨 두었다가 꺼내요', '발톱이 없어요'],
      1,
      '평소엔 발톱을 숨겼다가 필요할 때만 꺼내요.',
    ),
    SeriesQuestion(
      '다 자란 고양이가 하루에\n자는 시간은 보통 얼마일까요?',
      ['4~6시간', '8시간쯤', '12~16시간'],
      2,
      '하루 12~16시간쯤 자면서 사냥할 힘을 아껴요.',
    ),
    SeriesQuestion(
      '떨어질 때 몸을 돌려\n발부터 내려앉는 능력은?',
      ['정위 반사', '꾹꾹이', '그루밍'],
      0,
      '몸을 비틀어 발부터 내려앉는 걸 정위 반사라고 해요.',
    ),
    SeriesQuestion(
      '앞발로 번갈아 누르는 행동을\n뭐라고 부를까요?',
      ['하악질', '골골송', '꾹꾹이'],
      2,
      '아기 때 젖 먹던 행동으로, 편안할 때 많이 해요.',
    ),
    SeriesQuestion(
      '고양이 혀가 까끌까끌한\n까닭은?',
      ['혀에 털이 나서', '작은 돌기가 많아서', '이빨이 있어서'],
      1,
      '혀에 작은 돌기가 많아서 털을 빗듯이 다듬을 수 있어요.',
    ),
    SeriesQuestion(
      '다 자란 고양이의 이빨은\n보통 몇 개일까요?',
      ['30개', '42개', '20개'],
      0,
      '어른 고양이는 보통 이빨이 30개로 강아지(42개)보다 적어요.',
    ),
    SeriesQuestion(
      '고양이가 나를 보며 눈을\n천천히 감았다 뜨면?',
      ['화났다는 표시', '졸리다는 표시', '편하고 믿는다는 표시'],
      2,
      '천천히 눈을 깜빡이는 건 마음을 놓았다는 인사예요.',
    ),
    SeriesQuestion(
      '"코숏"이라고 부르는\n고양이는?',
      ['털이 긴 일본 고양이', '우리나라에 흔한 짧은 털 고양이', '코가 짧은 고양이'],
      1,
      '코리안 숏헤어, 우리 동네에서 흔히 보는 짧은 털 고양이예요.',
    ),
  ],
);

/// 지금 있는 시리즈 (혜택 탭에 이 순서로)
const quizSeriesList = [dogBasicsSeries, catBasicsSeries];

QuizSeries seriesById(String id) =>
    quizSeriesList.firstWhere((s) => s.id == id, orElse: () => dogBasicsSeries);

class SeriesProgress {
  const SeriesProgress({
    this.results = const [],
    this.lastAnsweredOn,
    this.selected,
  });

  /// 푼 문제마다 맞혔는지 (순서대로)
  final List<bool> results;

  /// 마지막으로 푼 날
  final DateTime? lastAnsweredOn;

  /// 오늘 푼 문제에서 고른 보기 (결과 화면용)
  final int? selected;

  int get solved => results.length;

  /// 지금 이어지는 연속 정답
  int get streak {
    var n = 0;
    for (final r in results.reversed) {
      if (!r) break;
      n++;
    }
    return n;
  }

  /// 가장 길었던 연속 정답
  int get bestStreak {
    var best = 0;
    var n = 0;
    for (final r in results) {
      n = r ? n + 1 : 0;
      if (n > best) best = n;
    }
    return best;
  }

  bool solvedOn(DateTime now) {
    final d = lastAnsweredOn;
    return d != null &&
        d.year == now.year &&
        d.month == now.month &&
        d.day == now.day;
  }
}

class SeriesController extends Notifier<SeriesProgress> {
  SeriesController(this.id);

  final String id;

  QuizSeries get series => seriesById(id);

  /// 서버에 남은 진행. 서버 없이 볼 때는 예시(어제까지 2문제를 맞혔다).
  @override
  SeriesProgress build() {
    if (ref.watch(quizSeriesRepositoryProvider) == null) {
      final now = ref.read(clockProvider)();
      return SeriesProgress(
        results: const [true, true],
        lastAnsweredOn: now.subtract(const Duration(days: 1)),
      );
    }
    return ref.watch(remoteSeriesProgressProvider(id)).value ??
        const SeriesProgress();
  }

  /// 오늘 문제를 풀 수 있는지 (하루 1문제, 다 풀면 끝)
  bool canSolve(DateTime now) =>
      state.solved < series.questions.length && !state.solvedOn(now);

  /// 오늘 문제 답하기. 맞혔으면 true.
  bool answer(int index) {
    final now = ref.read(clockProvider)();
    if (!canSolve(now)) return false;
    final q = series.questions[state.solved];
    final correct = index == q.answerIndex;
    state = SeriesProgress(
      results: [...state.results, correct],
      lastAnsweredOn: now,
      selected: index,
    );
    final repo = ref.read(quizSeriesRepositoryProvider);
    if (repo != null) {
      unawaited(
        repo.answer(id, correct: correct).catchError((Object e) {
          // 서버가 거절하면(이미 풀었음 등) 서버 값으로 다시 맞춘다
          debugPrint('[quiz-series] 서버 저장 실패: $e');
          ref.invalidate(remoteSeriesProgressProvider(id));
        }),
      );
    }
    return correct;
  }
}

final quizSeriesProvider =
    NotifierProvider.family<SeriesController, SeriesProgress, String>(
      SeriesController.new,
    );
