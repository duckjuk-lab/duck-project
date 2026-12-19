import { useState } from 'react';
import { View } from 'react-native';
import { adFood, attendanceFood, attendancePoints, boxName, quizFood, quizPoints, todayBoxFood, type BoxSource, type TodayTask } from '@dukbune/core';
import { Art, Card, colors, MissionRow, ProgressBar, radius, Sheet, SmallPrimaryButton, space, SubtleButton, TaskRow, Text, TitleSub } from '@dukbune/ui';
import { adErrorMessage, adMissMessage } from '../app/server';
import type { useToday } from '../app/today';

type Today = ReturnType<typeof useToday>;
type OpenBox = (b: BoxSource, after?: () => void) => void;

const boxArtSize = 40;
const progressHeight = 6;

/**
 * 오늘 할 일 카드 (기획서 3-5). Flutter: today/presentation/today_tasks_view.dart
 * 줄을 누르면 바로 하러 간다. 다 하면 맨 아래 오늘 상자에서 먹이 5개.
 * 미션 상자는 카드 안에서 알린다: 토스 검수는 화면에 들어오자마자 뜨는 시트를 금지한다.
 * onAttend: 출석 기록을 받기 전이면 없음 (줄이 눌리지 않는다)
 */
export function TodayCard({ today, onNotice, onAttend, attending, onMeal, onQuiz }: { today: Today; onNotice: (message: string) => void; onAttend?: () => void; attending: boolean; onMeal: () => void; onQuiz: () => void }) {
  const [listOpen, setListOpen] = useState(false);
  const total = today.tasks.length;
  const unopened = today.unopened.length;

  const openBox: OpenBox = (b, after) => {
    if (today.openBox.isPending) return;
    today.openBox.mutate(b, {
      onSuccess: (r) => {
        after?.();
        onNotice(r.kind === 'rewarded' ? `${boxName(b)}에서 먹이 ${r.food}개가 나왔어요` : adMissMessage(r.reason));
      },
      onError: (e) => onNotice(adErrorMessage(e)),
    });
  };

  const openToday = () =>
    today.openTodayBox.mutate(undefined, {
      onSuccess: () => onNotice(`먹이 ${todayBoxFood}개를 받았어요. 내일 또 만나요!`),
      onError: () => onNotice('지금은 상자를 열 수 없어요. 잠시 뒤 다시 해 주세요'),
    });

  const openList = () => (today.earned.length > 0 ? setListOpen(true) : onNotice('출석·밥 시간·퀴즈를 하면 상자가 와요'));
  const actions = { attend: onAttend, meal: onMeal, quiz: onQuiz, boxes: openList };
  const rewards: Partial<Record<TodayTask['id'], string>> = {
    attend: `${attendancePoints}P · 먹이 ${attendanceFood}개`,
    quiz: `${quizPoints}P · 먹이 ${quizFood}개`,
  };
  // 방금 한 미션의 상자 (여러 개면 나머지는 상자 목록에서 연다)
  const arrived = today.boxesAvailable ? today.unopened[unopened - 1] : undefined;

  return (
    <Card testID="today-card">
      <View accessible accessibilityRole="header" accessibilityLabel={`오늘 할 일 ${today.done}/${total}`} style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <Text size="subtitle" weight="bold">
          오늘 할 일
        </Text>
        <Text size="label" weight="semibold" color="sub">
          {`${today.done}/${total}`}
        </Text>
      </View>
      <View style={{ marginTop: space.s12 }}>
        <ProgressBar value={total ? today.done / total : 0} height={progressHeight} />
      </View>

      {arrived ? (
        <View testID="box-arrived" style={{ marginTop: space.s16, padding: space.s12, borderRadius: radius.tile, backgroundColor: colors.primaryTint, flexDirection: 'row', alignItems: 'center' }}>
          <Art name="gift" size={boxArtSize} />
          <View style={{ marginHorizontal: space.s10, flex: 1 }}>
            <TitleSub title={`${boxName(arrived)}가 도착했어요`} sub={`광고 보면 먹이 ${adFood}개`} titleSize="label" />
          </View>
          <SmallPrimaryButton label="열기" accessibilityLabel={`${boxName(arrived)} 광고 보고 열기`} onPress={() => openBox(arrived)} testID="box-arrived-open" />
        </View>
      ) : null}

      <View style={{ marginTop: space.s8 }}>
        {today.tasks.map((t) => {
          const label = t.goal ? `${t.title} ${t.current ?? 0}/${t.goal}` : t.title;
          const waiting = t.id === 'boxes' && unopened > 0;
          return (
            <TaskRow
              key={t.id}
              title={t.title}
              done={t.done}
              accessibilityLabel={`${label}, ${t.done ? '완료' : t.id === 'attend' && attending ? '출석하는 중' : rewards[t.id] ? `하면 ${rewards[t.id]?.replace(' · ', ', ')}` : '아직'}${waiting ? `, 열지 않은 상자 ${unopened}개` : ''}`}
              testID={`today-task-${t.id}`}
              // 끝낸 일은 누를 게 없다. 상자는 남은 게 있으면 다 연 뒤에도 목록을 연다
              onPress={t.done && !waiting ? undefined : actions[t.id]}
              trailing={
                <View style={{ flexDirection: 'row', alignItems: 'center', gap: space.s8 }}>
                  <Text size="label" color="sub">
                    {t.done ? '완료' : t.id === 'attend' && attending ? '출석하는 중…' : t.goal ? `${t.current ?? 0}/${t.goal}` : rewards[t.id]}
                  </Text>
                  {waiting ? (
                    <View testID="today-unopened" style={{ paddingHorizontal: space.s8, paddingVertical: space.s4, borderRadius: radius.pill, backgroundColor: colors.primaryTint }}>
                      <Text size="caption" weight="bold" color="primaryStrong">{`상자 ${unopened}개`}</Text>
                    </View>
                  ) : null}
                </View>
              }
            />
          );
        })}
      </View>

      {/* 다 하면 받는 오늘 상자 */}
      <View style={{ marginTop: space.s8, paddingTop: space.s16, borderTopWidth: 1, borderTopColor: colors.line, flexDirection: 'row', alignItems: 'center' }}>
        <Art name="gift" size={boxArtSize} />
        <View style={{ marginHorizontal: space.s10, flex: 1 }}>
          <TitleSub
            title="오늘 상자"
            sub={today.todayBoxOpened ? '오늘 상자를 열었어요. 내일 또 만나요!' : today.canOpenTodayBox ? '다 했어요! 열어 보세요' : `다 하면 먹이 ${todayBoxFood}개`}
          />
        </View>
        {today.canOpenTodayBox ? (
          <SmallPrimaryButton label={today.openTodayBox.isPending ? '여는 중…' : '열기'} accessibilityLabel="오늘 상자 열기" onPress={today.openTodayBox.isPending ? () => {} : openToday} />
        ) : null}
      </View>

      <BoxListSheet visible={listOpen} onClose={() => setListOpen(false)} today={today} openBox={openBox} />
    </Card>
  );
}

/** 오늘 받은 미션 상자 목록. 상자마다 광고 1번을 보면 열린다 */
function BoxListSheet({ visible, onClose, today, openBox }: { visible: boolean; onClose: () => void; today: Today; openBox: OpenBox }) {
  return (
    <Sheet visible={visible} onClose={onClose}>
      <Text size="title" weight="bold" accessibilityRole="header">
        오늘 받은 미션 상자
      </Text>
      <Text size="label" color="sub" style={{ marginTop: space.s6 }} keepAll>
        출석·밥 시간·퀴즈를 하면 상자가 와요. 안 연 상자는 오늘 자정까지 보관해요
      </Text>
      <View style={{ marginTop: space.s12 }}>
        {today.earned.map((b, i) => {
          const opened = today.opened.has(b);
          return (
            <MissionRow
              key={b}
              art="gift"
              tile={opened ? 'bg' : 'primaryTint'}
              title={boxName(b)}
              sub={opened ? '열었어요' : `광고 보면 먹이 ${adFood}개`}
              showDivider={i < today.earned.length - 1}
              testID={`box-${b}`}
              trailing={opened ? undefined : <SmallPrimaryButton label="열기" accessibilityLabel={`${boxName(b)} 광고 보고 열기`} onPress={() => openBox(b, onClose)} />}
            />
          );
        })}
      </View>
      <View style={{ marginTop: space.s8 }}>
        <SubtleButton label="닫기" onPress={onClose} />
      </View>
    </Sheet>
  );
}
