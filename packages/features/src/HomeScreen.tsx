import React, { useState } from 'react';
import { ScrollView, StyleSheet, Text, View } from 'react-native';
import { adDailyLimit, petGrowth } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { Button, colors, radius, space } from '@dukbune/ui';

/**
 * 1주차 뼈대 확인용 홈. 공통 패키지(core·platform·ui)가 앱 안에서 이어지는지만 본다.
 * 실제 홈(펫 카드, 밥 시간, 오늘 할 일 4칸 …)은 4~6주차에 옮긴다.
 */
export function HomeScreen() {
  const { channel, capabilities, ads } = usePlatform();
  const [fed, setFed] = useState(500);
  const [message, setMessage] = useState<string | null>(null);
  const growth = petGrowth(fed);

  const watchAd = async () => {
    const result = await ads.showRewarded('home_mission');
    // 실제 지급은 서버(claim_ad_reward)가 한다. 지금은 화면 확인용으로 먹이만 늘린다
    if (result.rewarded) {
      setFed((n) => n + 10);
      setMessage('광고 보상: 먹이 10개');
    } else {
      setMessage('광고를 끝까지 보면 받을 수 있어요');
    }
  };

  return (
    <ScrollView style={styles.screen} contentContainerStyle={styles.content}>
      <Text style={styles.title}>덕분에</Text>
      <Text style={styles.sub}>채널: {channel}</Text>

      <View style={styles.card}>
        <Text style={styles.cardTitle}>
          {growth.stage}단계 · {growth.stageName}
        </Text>
        <View style={styles.track}>
          <View style={[styles.bar, { width: `${Math.round(growth.stageProgress * 100)}%` }]} />
        </View>
        <Text style={styles.sub}>다음 단계까지 먹이 {growth.foodToNextStage}개</Text>
      </View>

      <Button label={`광고 보고 먹이 10개 받기 (하루 ${adDailyLimit}번)`} onPress={watchAd} />
      {message ? <Text style={styles.sub}>{message}</Text> : null}

      <View style={styles.card}>
        <Text style={styles.cardTitle}>이 채널에서 켜진 기능</Text>
        <Text style={styles.sub}>포인트 충전소(오퍼월): {capabilities.offerwall ? '있음' : '숨김'}</Text>
        <Text style={styles.sub}>만보기: {capabilities.steps ? '있음' : '숨김'}</Text>
        <Text style={styles.sub}>로그인: {capabilities.signInMethods.join(', ')}</Text>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.bg },
  content: { padding: space.s20, gap: space.s16 },
  title: { fontSize: 26, fontWeight: '800', color: colors.ink },
  sub: { fontSize: 15, color: colors.sub },
  card: { backgroundColor: colors.surface, borderRadius: radius.card, padding: space.cardPad, gap: space.s8 },
  cardTitle: { fontSize: 17, fontWeight: '700', color: colors.ink },
  track: { height: 8, borderRadius: radius.pill, backgroundColor: colors.primarySoft, overflow: 'hidden' },
  bar: { height: 8, backgroundColor: colors.primary },
});
