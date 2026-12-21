import { useState } from 'react';
import { View } from 'react-native';
import { speciesInfo, type PetSpecies } from '@dukbune/core';
import { PrimaryCta, ProgressBar, Sheet, Text, colors, space, stroke } from '@dukbune/ui';
import { useApi } from '../app/api';
import { usePet, useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { useFeedPet } from '../pet/useFeedPet';
import { useSampleStore } from '../sample/store';

const oddsLabelWidth = 52;
const oddsPercentWidth = 40;

/** 보상 화면 공통 버튼: 먹이 주고 펫 탭으로. Flutter: rewards/presentation/feed_now.dart */
export function FeedNowCta() {
  const pet = usePet();
  const wallet = useWallet();
  const goTab = useGoTab();
  const { feed, sheet } = useFeedPet();
  const name = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies).petName;
  return (
    <>
      <PrimaryCta label={`먹이 1개 ${name}에게 바로 주기`} testID="feed-now" onPress={pet.data && wallet.data ? () => void (feed() && goTab('pet')) : null} />
      {sheet}
    </>
  );
}

/** 보상 확률표 (광고 보너스·룰렛이 함께 쓴다). Flutter: rewards/presentation/odds_table.dart */
export function OddsTable({ rows }: { rows: readonly { label: string; percent: number }[] }) {
  return (
    <View style={{ alignSelf: 'stretch' }}>
      {rows.map((o) => (
        <View key={o.label} accessible accessibilityLabel={`${o.label} ${o.percent}퍼센트`} style={{ flexDirection: 'row', alignItems: 'center', gap: space.s10, paddingVertical: space.s10, borderBottomWidth: stroke.line, borderBottomColor: colors.line }}>
          <Text weight="bold" style={{ minWidth: oddsLabelWidth }}>
            {o.label}
          </Text>
          <View style={{ flex: 1 }}>
            <ProgressBar value={o.percent / 100} />
          </View>
          <Text weight="bold" align="right" style={{ minWidth: oddsPercentWidth }}>{`${o.percent}%`}</Text>
        </View>
      ))}
    </View>
  );
}

/**
 * 좋은 순간이 끝날 때 스토어 리뷰 창 (기획서 3-13). Flutter: review/presentation/ask_review.dart
 * 스토어 연동 전이라 둘러보기(가짜 API)에서만 자리 시트를 보여 주고, 진짜 앱은 바로 다음으로 간다.
 */
export function useAskReview() {
  const api = useApi();
  const store = useSampleStore();
  const [after, setAfter] = useState<(() => void) | null>(null);
  const ask = (then: () => void) => {
    if (!api.samples || store.getState().reviewAsked) return then();
    store.setState({ reviewAsked: true });
    setAfter(() => then);
  };
  const close = () => {
    const then = after;
    setAfter(null);
    then?.();
  };
  const sheet = (
    <Sheet visible={after !== null} onClose={close}>
      <Text size="title3" weight="heavy" accessibilityRole="header">
        스토어 리뷰 창 자리
      </Text>
      <Text color="sub" keepAll style={{ marginTop: space.s8, marginBottom: space.s20 }}>
        {'실제 앱에서는 여기서 구글 플레이·앱스토어의 별점 창이 바로 떠요. 덕분에가 먼저 "별점 주실래요?" 를 묻지 않아요.'}
      </Text>
      <PrimaryCta label="확인" testID="review-ok" onPress={close} />
    </Sheet>
  );
  return { ask, sheet };
}

