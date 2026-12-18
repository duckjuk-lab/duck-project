import { useState } from 'react';
import { View } from 'react-native';
import { adFood, boxName, todayBoxFood, type BoxSource } from '@dukbune/core';
import { colors, Emoji, Icon, MissionRow, PrimaryCta, ProgressBar, radius, Sheet, SmallPrimaryButton, space, SubtleButton, Tap, Text } from '@dukbune/ui';
import { adMissMessage } from '../app/server';
import type { useToday } from '../app/today';

type Today = ReturnType<typeof useToday>;
type OpenBox = (b: BoxSource, after?: () => void) => void;

const arrivedArtSize = 64;

/**
 * 오늘 할 일 카드 (기획서 3-5, 홈 순서: 펫·포인트 → 오늘 할 일 → 간식 받기). Flutter: today/presentation/today_tasks_view.dart
 * "오늘 할 일 2/4" + 진행 막대 + 칸 4개, 옆에 "열지 않은 상자 n" 배지(누르면 상자 목록).
 * 4칸을 다 하면 오늘 상자에서 먹이 5개. 미션을 하면 "상자가 도착했어요" 시트로 바로 묻는다.
 */
export function TodayCard({ today, onNotice }: { today: Today; onNotice: (message: string) => void }) {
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
      onError: () => onNotice('지금은 상자를 열 수 없어요. 잠시 뒤 다시 해 주세요'),
    });
  };

  const openToday = () =>
    today.openTodayBox.mutate(undefined, {
      onSuccess: () => onNotice(`먹이 ${todayBoxFood}개를 받았어요. 내일 또 만나요!`),
      onError: () => onNotice('지금은 상자를 열 수 없어요. 잠시 뒤 다시 해 주세요'),
    });

  return (
    <View style={{ marginTop: space.s12, backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.s20 }} testID="today-card">
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <Text size="title4" weight="heavy" style={{ flex: 1 }} accessibilityRole="header">
          {`오늘 할 일 ${today.done}/${total}`}
        </Text>
        {today.boxesAvailable && unopened > 0 ? (
          <Tap
            onPress={() => setListOpen(true)}
            testID="today-unopened"
            accessibilityLabel={`열지 않은 상자 ${unopened}개, 상자 목록 보기`}
            style={{ height: 30, paddingHorizontal: space.s10, borderRadius: radius.pill, backgroundColor: colors.primaryTint, flexDirection: 'row', alignItems: 'center' }}
          >
            <Text size="label" weight="bold" color="primaryStrong">{`열지 않은 상자 ${unopened}`}</Text>
          </Tap>
        ) : null}
      </View>
      <View style={{ marginTop: space.s12 }}>
        <ProgressBar value={total ? today.done / total : 0} />
      </View>
      <Text size="label" color="sub" style={{ marginTop: space.s8 }}>
        {today.todayBoxOpened ? '오늘 상자를 열었어요. 내일 또 만나요!' : today.canOpenTodayBox ? '다 했어요! 오늘 상자를 열어 보세요' : `다 하면 오늘 상자에서 먹이 ${todayBoxFood}개`}
      </Text>

      <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: space.s8, marginTop: space.s14 }}>
        {today.tasks.map((t) => {
          const label = t.goal ? `${t.title} ${t.current ?? 0}/${t.goal}` : t.title;
          return (
            <View
              key={t.id}
              accessible
              accessibilityLabel={`${label}, ${t.done ? '완료' : '아직'}`}
              testID={`today-task-${t.id}`}
              style={{
                flexDirection: 'row',
                alignItems: 'center',
                paddingHorizontal: space.s10,
                paddingVertical: space.s6,
                borderRadius: radius.chip,
                backgroundColor: t.done ? colors.primaryTint : colors.bg,
              }}
            >
              <Icon name="check" size="sm" color={t.done ? 'primary' : 'line'} />
              <Text size="caption" weight="bold" color={t.done ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s4 }}>
                {label}
              </Text>
            </View>
          );
        })}
      </View>

      {today.canOpenTodayBox ? (
        <View style={{ marginTop: space.s14, alignItems: 'flex-start' }}>
          <SmallPrimaryButton label={today.openTodayBox.isPending ? '여는 중…' : '오늘 상자 열기'} onPress={today.openTodayBox.isPending ? () => {} : openToday} />
        </View>
      ) : null}

      <BoxListSheet visible={listOpen && !today.arrival} onClose={() => setListOpen(false)} today={today} openBox={openBox} />
      <BoxArrivedSheet
        source={today.arrival}
        onOpen={(b) => {
          void today.markAnnounced();
          openBox(b);
        }}
        onLater={() => void today.markAnnounced()}
      />
    </View>
  );
}

/** 오늘 받은 미션 상자 목록. 상자마다 광고 1번을 보면 열린다 */
function BoxListSheet({ visible, onClose, today, openBox }: { visible: boolean; onClose: () => void; today: Today; openBox: OpenBox }) {
  return (
    <Sheet visible={visible} onClose={onClose}>
      <Text size="title3" weight="heavy" accessibilityRole="header">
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
              emoji="wrapped-gift"
              tile={opened ? 'bg' : 'primaryTint'}
              title={boxName(b)}
              sub={opened ? '열었어요' : `광고 보면 먹이 ${adFood}개`}
              showDivider={i < today.earned.length - 1}
              testID={`box-${b}`}
              trailing={opened ? undefined : <SmallPrimaryButton label="광고 보고 열기" onPress={() => openBox(b, onClose)} />}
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

/** 미션을 하면 바로 묻는다: "출석 상자가 도착했어요" + 광고 보고 열기 / 나중에 열기 (기획서 3-5) */
function BoxArrivedSheet({ source, onOpen, onLater }: { source: BoxSource | null; onOpen: (b: BoxSource) => void; onLater: () => void }) {
  return (
    <Sheet visible={source !== null} onClose={onLater}>
      {source ? (
        <View testID="box-arrived">
          <View style={{ alignItems: 'center' }}>
            <Emoji name="wrapped-gift" size={arrivedArtSize} />
          </View>
          <Text size="title3" weight="heavy" align="center" style={{ marginTop: space.s12 }} accessibilityRole="header">
            {`${boxName(source)}가 도착했어요`}
          </Text>
          <Text color="sub" align="center" keepAll style={{ marginTop: space.s8 }}>
            {`광고를 보면 먹이 ${adFood}개가 들어 있어요. 안 연 상자는 오늘 자정까지 보관해요`}
          </Text>
          <View style={{ marginTop: space.s20 }}>
            <PrimaryCta label="광고 보고 열기" onPress={() => onOpen(source)} testID="box-arrived-open" />
            <SubtleButton label="나중에 열기" onPress={onLater} />
          </View>
        </View>
      ) : null}
    </Sheet>
  );
}
