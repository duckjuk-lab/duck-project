import { useState } from 'react';
import { View } from 'react-native';
import { adDailyLimit, adFood, canMarkHelpful, canRetryQuiz, offersQuizBonus, quizAnswered, quizFood, quizPoints, quizShowsAnswer, type QuizKind } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { Announce, colors, FlowScaffold, PrimaryCta, radius, space, stroke, SubtleButton, Tap, Text, TitleSub } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { adErrorMessage, adMissMessage, snackAdPlacement, useAdAvailable, useAdUsed, useWatchAd } from '../app/server';
import { loadOf, LoadView } from '../app/load';
import { useQuiz } from '../app/quiz';

const optionHeight = 58;
const markSize = 26;
/** 유익했어요 버튼 높이 (누르는 영역은 hitSlop 으로 48 까지) */
const helpfulHeight = 36;
/** 다시 풀기 광고 자리 */
const retryPlacement = 'quiz_retry';

/**
 * 오늘의 퀴즈. Flutter: quiz/presentation/quiz_screen.dart
 * 맞히면 서버가 1P·먹이 5개를 준다. 틀리면 광고 1번 보고 다시 풀거나 정답을 본다 (하루 2번은 서버가 센다).
 * 맞히면 광고 보너스(먹이, 홈 간식 광고와 같은 하루 횟수)를 한 번 권하고, 정답을 본 뒤 '유익했어요'를 한 번 남길 수 있다.
 * 광고 보너스는 먹이만 준다 (미니앱 광고 포인트 정책 ①: 포인트는 광고사 확인이 있을 때만).
 */
export function QuizScreen({ kind = 'daily' }: { kind?: QuizKind }) {
  const nav = useNavigator();
  const platform = usePlatform();
  const quiz = useQuiz(kind);
  const adsAvailable = useAdAvailable(retryPlacement);
  const bonusAvailable = useAdAvailable(snackAdPlacement);
  const snacksUsed = useAdUsed(snackAdPlacement);
  const watchBonus = useWatchAd(snackAdPlacement);
  const [notice, setNotice] = useState<string | null>(null);
  const { state } = quiz;
  const q = quiz.question.data;
  const title = kind === 'daily' ? '오늘의 퀴즈' : '브랜드 퀴즈';
  const close = () => nav.back();

  const load = loadOf(quiz.question, quiz.day);
  if (load.state !== 'ready') {
    return (
      <FlowScaffold title={title} leading="close" onLeading={close}>
        <LoadView load={load} />
      </FlowScaffold>
    );
  }
  if (!q) {
    return (
      <FlowScaffold title={title} leading="close" onLeading={close} bottom={<PrimaryCta label="닫기" onPress={close} />}>
        <View style={{ padding: space.s20 }}>
          <TitleSub title="오늘은 문제가 없어요" sub="잠시 뒤 다시 열어 주세요" titleSize="subtitle" titleWeight="bold" subSize="label" />
        </View>
      </FlowScaffold>
    );
  }

  const answered = quizAnswered(state);
  const correct = state.rewarded;
  const showAnswer = quizShowsAnswer(state);

  const retry = async () => {
    const shown = await platform.ads.showRewarded(retryPlacement).catch(() => ({ rewarded: false }));
    if (shown.rewarded) await quiz.retry();
  };

  const reveal = () => {
    if (!quiz.reveal.isPending) quiz.reveal.mutate();
  };

  const takeBonus = () =>
    watchBonus.mutate(undefined, {
      onSuccess: (r) => {
        if (r.kind === 'rewarded') {
          setNotice(`먹이 ${r.food}개를 더 받았어요`);
          void quiz.bonusTaken();
        } else setNotice(adMissMessage(r.reason));
      },
      onError: (e) => setNotice(adErrorMessage(e)),
    });
  const showBonus = offersQuizBonus(state) && bonusAvailable && snacksUsed < adDailyLimit;

  const resultTitle = correct ? `정답이에요, ${quizPoints}P와 먹이 ${quizFood}개!` : showAnswer && state.answerIndex !== null ? `정답은 ${state.answerIndex + 1}번 ${q.options[state.answerIndex] ?? ''}` : '아쉽게 틀렸어요';
  const resultSub = showAnswer ? (state.explanation ?? '') : adsAvailable ? '광고를 보면 이 문제를 한 번 더 풀 수 있어요. 맞히면 정답과 똑같이 받아요.' : '정답과 풀이를 볼 수 있어요.';

  const bottom = showBonus ? (
    <View>
      <PrimaryCta label={`광고 보고 먹이 ${adFood}개 더 받기`} testID="quiz-bonus" onPress={watchBonus.isPending ? undefined : takeBonus} />
      <SubtleButton label="닫기" onPress={close} />
    </View>
  ) : state.doneElsewhere || showAnswer ? (
    <PrimaryCta label="확인" testID="quiz-close" onPress={close} />
  ) : answered && canRetryQuiz(state) && adsAvailable ? (
    <View>
      <PrimaryCta label="광고 보고 다시 풀기" testID="quiz-retry" onPress={() => void retry()} />
      <SubtleButton label="정답 볼게요" onPress={reveal} />
    </View>
  ) : answered && canRetryQuiz(state) ? (
    <PrimaryCta label="정답 볼게요" onPress={reveal} />
  ) : undefined;

  return (
    <FlowScaffold title={title} leading="close" onLeading={close} bottom={bottom}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s12 }}>
        <Text size="label" weight="bold" color="sub">
          {kind === 'brand' ? `${q.category} · 광고` : q.category}
        </Text>
        <Text size="headline" weight="bold" leading="tight" style={{ marginTop: space.s8 }} accessibilityRole="header">
          {q.question}
        </Text>
        <View style={{ marginTop: space.s28, gap: space.s10 }}>
          {q.options.map((label, i) => {
            const isAnswer = showAnswer && i === state.answerIndex;
            const wrongPick = answered && i === state.selected && !correct;
            const mark = isAnswer ? 'right' : wrongPick ? 'wrong' : 'none';
            return (
              <QuizOption
                key={label}
                index={i}
                label={label}
                mark={mark}
                onPress={answered || state.doneElsewhere || quiz.answer.isPending ? undefined : () => quiz.answer.mutate(i)}
              />
            );
          })}
        </View>
        {quiz.reveal.isError ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} announce="show">
            정답을 불러오지 못했어요. 잠시 뒤 다시 눌러 주세요
          </Text>
        ) : null}
        {quiz.answer.isError ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} announce="show">
            채점하지 못했어요. 잠시 뒤 다시 골라 주세요
          </Text>
        ) : null}
        {state.doneElsewhere ? (
          <View style={{ marginTop: space.s20, padding: space.s20, borderRadius: radius.card, backgroundColor: colors.bg }}>
            <TitleSub title="오늘 퀴즈는 이미 풀었어요" sub="내일 새 문제가 열려요" titleSize="subtitle" titleWeight="bold" subSize="label" />
          </View>
        ) : answered ? (
          <View style={{ marginTop: space.s20, padding: space.s20, borderRadius: radius.card, backgroundColor: correct ? colors.primaryTint : colors.bg }} accessibilityLiveRegion="polite">
            <Announce text={`${resultTitle}. ${resultSub}`} />
            <TitleSub
              title={resultTitle}
              sub={resultSub}
              titleSize="subtitle"
              titleWeight="bold"
              subSize="label"
              gap={6}
            />
            {showAnswer && q.source ? (
              <Text size="caption" color="sub" style={{ marginTop: space.s10 }}>
                {`출처: ${q.source}`}
              </Text>
            ) : null}
          </View>
        ) : null}
        {canMarkHelpful(state) || state.helpful ? (
          <Tap
            onPress={state.helpful ? undefined : () => void quiz.markHelpful()}
            selected={state.helpful}
            accessibilityLabel="이 퀴즈 유익했어요"
            testID="quiz-helpful"
            hitSlop={12}
            style={{ alignSelf: 'center', marginTop: space.s16, paddingHorizontal: space.s14, minHeight: helpfulHeight, paddingVertical: space.s6, borderRadius: radius.pill, borderWidth: 1, borderColor: state.helpful ? colors.primary : colors.border, flexDirection: 'row', alignItems: 'center' }}
          >
            <Text size="label" weight="bold" color={state.helpful ? 'primary' : 'sub'}>
              {state.helpful ? '유익했다고 남겼어요' : '이 퀴즈 유익했어요'}
            </Text>
          </Tap>
        ) : null}
        {notice ? (
          <Text size="label" weight="semibold" color="sub" align="center" style={{ marginTop: space.s12 }} announce="show">
            {notice}
          </Text>
        ) : null}
      </View>
    </FlowScaffold>
  );
}

function QuizOption({ index, label, mark, onPress }: { index: number; label: string; mark: 'right' | 'wrong' | 'none'; onPress?: () => void }) {
  const border = mark === 'right' ? colors.success : mark === 'wrong' ? colors.wrong : colors.border;
  const bg = mark === 'right' ? colors.rightTint : mark === 'wrong' ? colors.wrongTint : colors.surface;
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={`${index + 1}번 ${label}${mark === 'right' ? ', 정답' : mark === 'wrong' ? ', 고른 답, 틀렸어요' : ''}`}
      testID={`quiz-option-${index}`}
      style={{
        minHeight: optionHeight,
        borderRadius: radius.tile,
        borderWidth: mark === 'none' ? 1 : stroke.selected,
        borderColor: border,
        backgroundColor: bg,
        paddingHorizontal: space.s16,
        paddingVertical: space.s12,
        flexDirection: 'row',
        alignItems: 'center',
      }}
    >
      <View style={{ width: markSize, height: markSize, borderRadius: radius.pill, backgroundColor: mark === 'none' ? colors.bg : border, alignItems: 'center', justifyContent: 'center' }}>
        <Text size="caption" weight="bold" color={mark === 'none' ? 'ink' : 'onFill'} compact>
          {String(index + 1)}
        </Text>
      </View>
      <Text size="subtitle" weight="bold" color={mark === 'right' ? 'rightText' : mark === 'wrong' ? 'wrongText' : 'ink'} style={{ marginLeft: space.s12, flex: 1 }}>
        {label}
      </Text>
    </Tap>
  );
}
